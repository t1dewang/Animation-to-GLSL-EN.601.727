"""Test compact context with synthetic public frames and scripted replies."""
import io
import json
import tempfile
import unittest
from pathlib import Path
from unittest.mock import Mock, patch

from PIL import Image

import run_agent
from frameworks import baseline, modular_reconstruction
from frameworks.modular_reconstruction import check_frames, needs_render
from shader_tools import BenchTools, MAX_FRAMES_PER_CALL


class CompactContextTests(unittest.TestCase):
    def test_modular_reconstruction(self):
        root = Path(self.enterContext(tempfile.TemporaryDirectory()))
        (root / "frames").mkdir()
        frame = Image.new("RGB", (640, 360))
        frame.paste("white", (12, 12, 20, 20))
        frame.save(root / "frames" / "sample.png")
        (root / "timestamps.csv").write_text(
            "frame_index,time_fraction_seconds,filename\n" +
            "".join(f"{i},{i}/12,sample.png\n" for i in range(240)))
        (root / "clip.json").write_text('{"timeline":"open","duration_seconds":20}')
        bench = BenchTools(root, root)
        config = dict(model="offline", reasoning_effort="medium", max_calls=16)
        state = dict(status="running", input_tokens=0, output_tokens=0)
        trace = io.StringIO()
        session = run_agent.Session(config, bench, root, state, trace)
        plan = dict(timeline="marker-holds", regions=[
            dict(name="marker", bbox=[0, 0, 32, 32], measure=["motion"])])
        draft = "const float speed = 7.;"
        revised = "const float speed = 8.;"
        inputs = {}

        def snapshot(ids):
            if session.turn == 8:
                raise ValueError("Render timed out after 45 seconds.")
            return [frame] * len(ids)

        self.enterContext(patch.object(bench, "snapshot", side_effect=snapshot))

        def render(*ids):
            return "render_shader", dict(frame_ids=ids, view="side_by_side")

        def respond(body):
            t = session.turn
            # Freeze the request before the framework handles this turn's results.
            inputs[t] = json.dumps(body["input"])
            offered = {tool["name"] for tool in body.get("tools", [])}
            if not offered:
                content = [dict(type="output_text", text=json.dumps(plan))]
                return dict(status="completed", output=[dict(type="message", role="assistant", content=content)])
            if t == 1:
                calls = [("view_reference", dict(frame_ids=list(range(0, 200, 2))))]
            elif t == 2:
                calls = [("view_reference", dict(frame_ids=[1, 3]))]
            elif t == 4:
                calls = [("write_shader", dict(source=draft))]
            elif t == 6:
                calls = [("edit_shader", dict(old_text="absent", new_text="bad")),
                         ("write_shader", dict(source="must-not-be-saved")), render(5)]
            elif t == 7:
                calls = [("edit_shader", dict(old_text="7.", new_text="8.")), render(12), render(13)]
            elif t == 8:
                calls = [("edit_shader", dict(old_text="8.;", new_text="8.; // saved before timeout"))]
            elif t == 9:
                calls = [("edit_shader", dict(old_text="absent", new_text="bad"))]
            elif t == 10:
                calls = [render(60, 61), ("edit_shader", dict(old_text="speed", new_text="rate")),
                         render(62, 63)]
            elif t == 11:
                calls = [("read_shader", {}), ("read_shader", {}),
                         ("edit_shader", dict(old_text=" // saved before timeout", new_text=""))]
            elif t == 12:
                self.assertIn("0-3", body["instructions"])
                calls = [render(*range(100))]
            elif t == 14:
                calls = [("edit_shader", dict(old_text="8.", new_text="9."))]
            elif t == 16:
                calls = [("submit_shader", {})]
            else:
                calls = [render(2 * t, 2 * t + 1)]
            self.assertTrue({name for name, _ in calls} <= offered, (t, offered))
            return dict(status="completed", output=[
                dict(type="function_call", call_id=f"{t}-{i}", name=name, arguments=json.dumps(args))
                for i, (name, args) in enumerate(calls)])

        with patch.object(run_agent, "api_call", side_effect=respond), patch.object(run_agent, "say"):
            modular_reconstruction.run(session)
        self.assertTrue(session.submitted)
        self.assertEqual(state["requests_attempted"], 16)
        self.assertEqual(state["max_tool_calls_per_turn"], 3)
        self.assertEqual(MAX_FRAMES_PER_CALL, 100)
        rows = [json.loads(line) for line in trace.getvalue().splitlines()]
        self.assertEqual(len(rows), 16)
        self.assertTrue(all(len(row["tool_calls"]) <= 3 for row in rows))
        for turn, change in [(4, "write_shader"), (14, "edit_shader")]:
            saved, rendered = rows[turn - 1]["tool_calls"]
            self.assertEqual(saved["name"], change)
            self.assertEqual(rendered["name"], "render_shader")
            self.assertEqual(rendered["status"], "ok")
            auto = state["stage_history"][turn - 1]["auto_render"]
            self.assertTrue(auto["returned_images"])
            self.assertEqual(rendered["call_id"], auto["call_id"])
            self.assertNotEqual(saved["call_id"], rendered["call_id"])
            args = json.loads(rendered["arguments"])
            self.assertEqual(args["view"], "side_by_side")
            ids = args["frame_ids"]
            self.assertEqual(ids, sorted(set(ids)))
            self.assertTrue(any(i + 1 in ids for i in ids))
            self.assertEqual(inputs[turn + 1].count("input_image"), len(ids))
            self.assertIn("edit_shader", state["stage_history"][turn]["tools"])
        self.assertEqual([s["turn"] for s in state["stage_history"] if "auto_render" in s],
                         [4, 8, 9, 14])
        self.assertEqual([c["status"] for c in rows[7]["tool_calls"]], ["ok", "error"])
        self.assertIn("saved before timeout", inputs[9])
        self.assertIn("Render timed out", inputs[9])
        self.assertEqual(state["stage_history"][8]["stage"], "repair")
        self.assertEqual([c["status"] for c in rows[8]["tool_calls"]], ["error", "skipped"])
        for step in state["stage_history"][7:9]:
            self.assertFalse(step["auto_render"]["returned_images"])
        self.assertEqual([c["status"] for c in rows[10]["tool_calls"]], ["ok"] * 3)
        self.assertEqual([c["name"] for c in rows[15]["tool_calls"]], ["submit_shader"])
        failed = rows[5]
        self.assertEqual([c["status"] for c in failed["tool_calls"]], ["error", "skipped", "skipped"])
        # The planning turn needs both survey batches.
        self.assertEqual(inputs[3].count("input_image"), 102)
        # Editing this version requires the most recent split render, not the survey.
        self.assertEqual(inputs[8].count("input_image"), 2)
        for i in (12, 13):
            self.assertIn(f"frame {i} |", inputs[8])
        self.assertIn("marker-holds", inputs[4])
        self.assertIn("px_s", inputs[4])
        self.assertIn("marker-holds", inputs[8])
        self.assertIn("delta_px_s", inputs[5])
        self.assertIn(draft, inputs[7])
        self.assertIn(failed["tool_calls"][0]["tool_text"][0], inputs[7])
        self.assertIn("absent", inputs[7])
        self.assertIn("frame 10 |", inputs[7])
        self.assertNotIn("must-not-be-saved", inputs[7])
        self.assertIn(revised, inputs[8])
        self.assertNotIn(draft, inputs[8])
        self.assertNotIn("absent", inputs[8])
        self.assertIn("const float rate = 8.;", inputs[11])
        self.assertNotIn("frame 60 |", inputs[11])
        self.assertIn("frame 62 |", inputs[11])
        texts = [part.get("text", "") for part in json.loads(inputs[11])[0]["content"]]
        self.assertNotIn('"appearance_frame":60', "".join(texts))
        self.assertIn('"appearance_frame":62', "".join(texts))
        self.assertEqual(inputs[13].count("input_image"), 100)
        for t in (12, 16):
            self.assertNotIn("input_image", inputs[t])
            self.assertNotIn("const float", inputs[t])
            self.assertNotIn("function_call", inputs[t])
        self.assertLess(len(inputs[16]), 500)
        self.assertEqual(state["context_policy"], "compact")
        self.assertEqual([s["input_images"] for s in state["stage_history"]],
                         [body.count("input_image") for body in inputs.values()])

    def test_only_unrendered_changes_with_a_free_slot(self):
        tools = ["read_shader", "edit_shader", "render_shader", "submit_shader"]

        def append(*names):
            return needs_render([{"name": name} for name in names], tools, 3)

        self.assertTrue(append("render_shader", "edit_shader"))
        self.assertTrue(append("edit_shader", "edit_shader"))
        self.assertFalse(append("edit_shader", "render_shader"))
        self.assertFalse(append("edit_shader", "submit_shader"))
        self.assertFalse(append("unknown", "edit_shader"))
        self.assertFalse(append("read_shader", "read_shader", "edit_shader"))
        self.assertFalse(append("read_shader"))
        self.assertFalse(needs_render([{"name": "edit_shader"}], ["edit_shader"], 3))

    def test_automatic_frames(self):
        self.assertEqual(check_frames("3 public frames", {0}), [0, 1, 2])
        self.assertEqual(check_frames("12 fps", {2, 5}), [2, 5])
        ids = check_frames("100 public frames", {0, 1, 20, 21, 98, 99}, [20])
        self.assertEqual(len(ids), 5)
        self.assertTrue({20, 21}.issubset(ids))
        self.assertTrue(any(21 < i < 97 and i + 1 in ids for i in ids))
        self.assertTrue(all(0 <= i < 100 for i in ids))

    def test_baseline_write_stays_a_single_call(self):
        with tempfile.TemporaryDirectory() as tmp:
            bench = Mock(submitted=False, sampling_description="12 public frames", timeline_description="open")
            bench.call.return_value = [{"type": "input_text", "text": "Candidate saved."}]
            config = dict(model="offline", reasoning_effort="medium", max_calls=1)
            state = dict(status="running", input_tokens=0, output_tokens=0)
            session = run_agent.Session(config, bench, Path(tmp), state, io.StringIO())
            write = dict(type="function_call", name="write_shader", call_id="write",
                         arguments=json.dumps({"source": "draft"}))
            response = dict(status="completed", output=[write])
            with patch.object(run_agent, "api_call", return_value=response) as api, patch.object(run_agent, "say"):
                baseline.run(session)
            self.assertEqual(len(api.call_args.args[0]["tools"]), 6)
            bench.call.assert_called_once_with("write_shader", {"source": "draft"})

    def test_measurement_summary_keeps_peaks_without_changing_log(self):
        pairs = [dict(frames=[i, i + 1], ref={"px_s": [2, 0]},
                      delta_px_s=[None, -20 if i == 78 else 1]) for i in range(99)]
        errors = {i: 100 if i == 40 else 0 for i in range(100)}
        report = {"regions": [dict(motion=pairs, rgb_mae_by_frame=errors)]}
        summary = modular_reconstruction.compact_report(report)["regions"][0]
        self.assertEqual([m["frames"] for m in summary["motion"]], [[0, 1], [78, 79], [98, 99]])
        self.assertEqual(summary["rgb_mae_by_frame"], {0: 0, 40: 100, 99: 0})
        self.assertEqual(len(report["regions"][0]["motion"]), 99)
        self.assertEqual(len(report["regions"][0]["rgb_mae_by_frame"]), 100)
