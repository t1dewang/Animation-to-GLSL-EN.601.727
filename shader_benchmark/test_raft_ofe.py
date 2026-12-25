"""Local scoring checks. No GPU, checkpoint download or API call is required."""
import hashlib
import io
import json
import tempfile
import unittest
from contextlib import redirect_stdout
from fractions import Fraction
from pathlib import Path
from unittest.mock import Mock, patch

import numpy as np
from PIL import Image

import evaluate
import run_agent
import summarize
from raft_ofe import endpoint_error


class RaftTests(unittest.TestCase):
    def test_average_euclidean_error_includes_static_pixels(self):
        ref = np.zeros((2, 1, 2))
        gen = ref.copy()
        gen[:, 0, 0] = [3, -4]
        self.assertEqual(endpoint_error(ref, ref), 0)
        self.assertEqual(endpoint_error(ref, gen), 2.5)
        self.assertEqual(endpoint_error(gen, -gen), 5)
        with self.assertRaises(ValueError):
            endpoint_error(ref, np.full_like(ref, np.nan))

    def test_frame_times_and_mean(self):
        times = [Fraction(1, 2), Fraction(3, 2)]
        ref = {float(t): Image.new("RGB", (8, 8)) for t in times}
        ofe = Mock(side_effect=[1., 3.])
        frames, score, error = evaluate.frame_scores(ref, ref, times, ofe)
        self.assertEqual([f["raft_ofe"] for f in frames], [1., 3.])
        self.assertEqual((score, error), (1., 2.))
        for t, call in zip(times, ofe.call_args_list, strict=True):
            self.assertEqual(call.args[2:], (float(t), float(t + Fraction(1, 60))))

    def test_unsubmitted_has_no_ofe_even_if_draft_scores(self):
        with tempfile.TemporaryDirectory() as root:
            folder = Path(root)
            (folder / "private").mkdir()
            (folder / "private/evaluation.json").write_text('{"rgb_ssim":{"after_clip_seconds":[5]}}')
            (folder / "candidate.glsl").write_text("draft")
            state = {"status": "budget_exhausted"}
            with patch.object(run_agent, "grade", return_value={"mean_raft_ofe": 0.2}), patch.object(run_agent, "say"):
                run_agent.score_run(state, folder, folder)
            self.assertEqual(state["score"], {"mean_ssim": 0., "after_clip_mean_ssim": 0.})
            self.assertEqual(state["candidate_score"], {"mean_raft_ofe": 0.2})

    def test_archive_export_and_report_means_without_runs(self):
        root = Path(self.enterContext(tempfile.TemporaryDirectory()))
        scores = root / "results/series"
        self.enterContext(patch.object(summarize, "METHODS", ("series",)))
        self.enterContext(patch.object(summarize, "CASES", ("a", "b")))
        frame = Image.new("RGB", (8, 8))
        self.enterContext(patch.object(evaluate, "render", side_effect=lambda source, times: [frame] * len(times)))
        self.enterContext(patch.object(evaluate, "save_comparison"))
        for case, timeline, error in [("a", "open", 1.), ("b", "loop", 3.)]:
            private = root / "cases" / case / "private"
            private.mkdir(parents=True)
            (private / "reference.glsl").write_text("ref")
            rules = {"timeline": timeline, "duration_seconds": "12", "duration_source": "default"}
            (private / "evaluation.json").write_text(json.dumps(rules))
            run = root / "runs" / case / "archive"
            run.mkdir(parents=True)
            shader = run / "submitted.glsl"
            shader.write_text("gen")
            times = [Fraction(i) for i in range(5)]
            after = [t + 12 for t in times] if timeline == "open" else []
            with patch.object(evaluate, "validated_times", return_value=(times, after)):
                result = evaluate.evaluate(private, shader, root / "out", ofe=Mock(return_value=error))
                draft = run / "candidate.glsl"
                draft.write_text("draft")
                draft_score = evaluate.evaluate(private, draft, root / "draft", ofe=Mock(return_value=0.))
            self.assertNotIn("run_dir", draft_score)
            self.assertEqual(result["run_dir"], f"runs/{case}/archive")
            self.assertEqual(result["submitted_sha256"], hashlib.sha256(b"gen").hexdigest())
            self.assertEqual(result["reference_sha256"], hashlib.sha256(b"ref").hexdigest())
            folder = scores / case
            folder.mkdir(parents=True)
            result.update(case=case, method="series", status="submitted")
            (folder / "submitted.glsl").write_bytes(shader.read_bytes())
            (folder / "scores.json").write_text(json.dumps(result))
            (folder / "tokens.json").write_text(json.dumps(
                {"input_tokens": 12, "output_tokens": 3, "total_tokens": 15}))

        (root / "runs").rename(root / "unpublished")
        with redirect_stdout(io.StringIO()) as output:
            summarize.report_means(root)
        text = " ".join(output.getvalue().split())
        self.assertIn("RAFT-OFE (px) ↓ 2.0000 (n=2)", text)
        self.assertIn("after-clip RAFT-OFE (px) ↓ 1.0000 (n=1)", text)
        result["frames"][0]["raft_ofe"] += 1
        self.assertIn("30 tokens", text)
        (scores / "b/scores.json").write_text(json.dumps(result))
        with self.assertRaisesRegex(ValueError, "Frame scores disagree"):
            summarize.report_means(root)

    def test_timeout_counts_tokens_and_zero_ssim_only(self):
        root = Path(self.enterContext(tempfile.TemporaryDirectory()))
        case, method = "shader_008", "baseline_motion"
        private = root / "cases" / case / "private"
        private.mkdir(parents=True)
        (private / "reference.glsl").write_bytes(b"ref")
        folder = root / "results" / method / case
        folder.mkdir(parents=True)
        data = dict(case=case, method=method, status="budget_exhausted", mean_ssim=0.,
                    mean_raft_ofe=None, submitted_sha256=None,
                    reference_sha256=hashlib.sha256(b"ref").hexdigest())
        (folder / "scores.json").write_text(json.dumps(data))
        (folder / "tokens.json").write_text(json.dumps(
            {"input_tokens": 21, "output_tokens": 3, "total_tokens": 24}))
        self.assertEqual(summarize.case_result(root, method, case), ({"mean_ssim": 0.}, 24))
        (folder / "submitted.glsl").write_text("unsubmitted draft")
        with self.assertRaisesRegex(ValueError, "Invalid missing submission"):
            summarize.case_result(root, method, case)

    def test_new_and_rescored_submissions_count_once(self):
        with tempfile.TemporaryDirectory() as root:
            project = Path(root)
            runs = project / "runs"
            case = project / "cases/a/private"
            case.mkdir(parents=True)
            (case / "reference.glsl").write_text("ref")
            for name, status, score in [
                ("archive", "submitted", {"mean_ssim": 1.}),
                ("current", "submitted", {"mean_ssim": 1., "mean_raft_ofe": 2.}),
                ("missing", "budget_exhausted", {"mean_ssim": 0.}),
            ]:
                run = runs / "a" / name
                run.mkdir(parents=True)
                (run / "run.json").write_text(json.dumps({"case": "a", "status": status, "score": score}))
            shader = runs / "a/archive/submitted.glsl"
            shader.write_text("gen")
            result = project / "reports/series/scores/a.json"
            result.parent.mkdir(parents=True)
            result.write_text(json.dumps({"run_dir": "runs/a/archive", "mean_ssim": 1., "mean_raft_ofe": 4.,
                                          "reference_sha256": hashlib.sha256(b"ref").hexdigest(),
                                          "submitted_sha256": hashlib.sha256(b"gen").hexdigest()}))
            with redirect_stdout(io.StringIO()) as output:
                summarize.main(runs)
            text = " ".join(output.getvalue().split())
            self.assertIn("submitted 2/3", text)
            self.assertIn("RAFT-OFE (px) ↓ 3.0000", text)
            # The same reports can be present without their local run archives.
            (result.parent / "unavailable.json").write_text(json.dumps({"run_dir": "runs/a/absent"}))
            with redirect_stdout(io.StringIO()) as output:
                summarize.main(runs)
            self.assertIn("submitted 2/3", output.getvalue())
            shader.write_text("changed")
            with self.assertRaisesRegex(ValueError, "Stale scores"):
                summarize.main(runs)


if __name__ == "__main__":
    unittest.main()
