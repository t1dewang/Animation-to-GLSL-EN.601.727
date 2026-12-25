"""Test the batch Session with synthetic inputs and no model or evaluator calls."""
from fractions import Fraction
import json
from pathlib import Path
import re
import sys
import tempfile
import unittest
from unittest.mock import patch

from PIL import Image

BENCHMARK = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(BENCHMARK / "tools"))
sys.path.insert(0, str(BENCHMARK))
import run_agent
from shader_tools import image_item, text_item
from frameworks._motion_batch import MotionBatch, GUIDE, _shrink_history
from frameworks._motion_checkpoints import Checkpoints, digest
from frameworks._motion_sampling import anchors
from frameworks.baseline import PROMPT
from motion_batch_offline import (DRAFT, config, edit, make_clip, mock_snapshot, render,
                                  replay, response, view, write)
from audit_motion_batch import audit


def packet(ids, value, ref_value=0):
    output = []
    for i in ids:
        frame = Image.new('RGB', (1280, 360), (ref_value,)*3)
        v = value(i) if callable(value) else value
        frame.paste((v,)*3, (640, 0, 1280, 360))
        output.extend([text_item(f"frame {i} | t={Fraction(i,12)} s | side_by_side"),
                       image_item(frame)])
    return output


class EvidenceTests(unittest.TestCase):
    def setUp(self):
        self.stats = {}
        self.b = Checkpoints(144, self.stats)
        self.panel = self.b.panel

    def add(self, name, ids, value):
        self.assertTrue(self.b.observe(digest(name), dict(frame_ids=ids),
                                      packet(ids, value), 'side_by_side'))

    def test_corrupted_image_or_label_rejects_whole_batch(self):
        valid = packet([0, 1], 10)
        for idx, patch_item in ((2, dict(text="frame 1 | t=1/60 s | side_by_side")),
                                (1, dict(image_url="external")),
                                (0, dict(type="other")), (2, dict(text="frame 1 | t=1/0 s | side_by_side")),
                                (1, image_item(Image.new('RGB', (640, 360))))):
            bad = valid.copy()
            bad[idx] = dict(bad[idx], **patch_item)
            self.assertFalse(self.b.observe('a', dict(frame_ids=[0, 1]), bad, 'side_by_side'))
            self.assertFalse(self.b.references)
        self.add("a", [0, 1], 10)
        self.assertFalse(self.b.observe('b', dict(frame_ids=[1, 2]), packet([1, 2], 20, 2), 'side_by_side'))
        self.assertEqual(set(self.b.references), {0, 1})

    def test_no_cross_version_splicing_and_no_pixel_credit_for_comments(self):
        ids = self.panel
        self.add("A", ids[:2], 2)
        self.add("B", ids[2:], 2)
        self.assertIsNone(self.b.check(1, "A"))
        self.assertIsNone(self.b.check(2, "B"))
        self.add("A", ids[2:], 2)
        self.assertEqual(self.b.check(3, "A")["decision"], "initial")
        self.add("B", ids[:2], 2)
        rec = self.b.check(4, "B")
        self.assertFalse(rec['new_pixels'])
        self.assertEqual(rec['decision'], 'kept_previous')
        self.assertIsNone(self.b.check(5, "B"))
        self.assertEqual(self.stats['distinct_displays'], 1)

    def test_hold_incumbent_on_fresh_motion_regression(self):
        self.add("A", self.panel, 20)
        self.b.check(1, "A")
        for i, pair in enumerate(([5, 6], [7, 8]), 2):
            name = f'T{i}'
            self.b.begin_turn(pair)
            if i == 2:
                self.add("A", pair, 0)
            self.add(name, sorted(self.panel + pair), lambda n: 255 if n == pair[1] else 0)
            item = self.b.check(i, name)
            self.assertEqual(item['decision'], 'kept_previous')
            self.assertEqual(item['challenge']['compared'], i == 2)
            self.assertEqual(item['evidence']['ssim'], 1.)
        self.assertEqual(self.b.best, digest('A'))

    def test_history_preserves_output_pairs_and_new_images(self):
        items = [dict(type="function_call_output", call_id=str(i),
                      output=[text_item(str(i)), dict(type='input_image')]) for i in range(10)]
        _shrink_history(items)
        _shrink_history(items)
        self.assertEqual([x["output"][0]["text"] for x in items], list(map(str, range(10))))
        self.assertEqual([x["call_id"] for x in items if x["output"][1]["type"] == 'input_image'],
                         ["6", "7", "8", "9"])

    def test_legacy_runner_refused(self):
        with self.assertRaisesRegex(ValueError, "batch protocol"):
            MotionBatch(object(), False)


@unittest.skipUnless(hasattr(run_agent.Session, "call_tools"), "Requires a batch Session as in 373b77e")
class SessionTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.tmp = Path(tmp.name)
        self.enterContext(patch.object(run_agent.requests, "post", side_effect=AssertionError("Model requests are disabled.")))
        self.enterContext(patch.object(run_agent, "say"))

    def test_upstream_loads_configs(self):
        for framework in ("motion_batch", "baseline_motion_batch"):
            for i in range(1, 9):
                series = "motion" if framework == "motion_batch" else "baseline_motion"
                path = BENCHMARK / f"configs/{series}/shader_{i:03d}.json"
                cfg = run_agent.read_config(path)
                self.assertEqual((cfg['model'], cfg['reasoning_effort'], cfg['max_calls']),
                                 ('gpt-6.2-sol', 'medium', 16))

    def test_sessions_and_exact_handover(self):
        for hybrid in (False, True):
            root = self.tmp / str(hybrid)
            row, script = replay(root, hybrid, native=False)
            self.assertEqual(row["scripted_turns"], 16)
            self.assertEqual(row['new_version_render_turns'], 5 if hybrid else 13)
            self.assertEqual(row['regressions'], 1)
            self.assertEqual(row['shift_improvements'], 1)
            self.assertEqual(row['rate_effect'], dict(pairs=2, before_px=1., after_px=0.))
            self.assertEqual(row['restored'], [dict(turn=15, matched=True)])
            self.assertLess(row['after_rate_edit']['delta_mae'], row['initial_panel']['delta_mae'])
            self.assertGreater(row['submitted_panel']['ssim'], row['rejected_last_panel']['ssim'])
            self.assertTrue(all("synthetic_translation" not in p and "private/" not in p
                                for p in script.instructions))
            if hybrid:
                first = PROMPT.format(sampling='24 public frames over a 2-second clip, sampled at t=frame_id/12 seconds',
                                      timeline='The animation continues after the clip, and later times are also scored.')
                for i in range(8):
                    self.assertEqual(script.instructions[i],
                                     f"{first}\nTurn {i+1} of 16.\n{run_agent.TOOL_RULES}")
                self.assertIn(GUIDE, script.instructions[8])
                stats = json.loads((root / "synthetic/run.json").read_text())["motion_review"]
                self.assertEqual(stats['handover']['source_sha256'], digest(DRAFT))
                self.assertEqual(stats['checkpoints'][0]['source_sha256'], digest(DRAFT))

    def scripted(self, batches, snapshot=mock_snapshot, hybrid=False, count=24):
        make_clip(self.tmp / "public", count, "loop")
        self.prompts = []
        def reply(body):
            turn = len(self.prompts)+1
            self.prompts.append(body['instructions'])
            if turn > len(batches):
                return dict(status="incomplete", output=[], usage={})
            item = batches[turn-1]
            return response(turn, item(body) if callable(item) else item)
        with (patch.object(run_agent, 'api_call', side_effect=reply),
              patch.object(run_agent.BenchTools, 'snapshot', snapshot)):
            state = run_agent.run_agent(config('baseline_motion_batch' if hybrid else 'motion_batch'),
                                        self.tmp / 'public', self.tmp / 'synthetic')
        self.log = audit(self.tmp / 'synthetic')
        self.assertEqual(self.log['turns'], state['requests_attempted'])
        return state['motion_review']

    def test_loop_long_survey_in_one_turn(self):
        def survey(body):
            self.assertIn('every 37 seconds', body['instructions'])
            return [view(json.loads(x)) for x in re.findall(r"frame_ids=(\[[0-9, ]+\])", body['instructions'])]
        stats = self.scripted([survey], count=444)
        self.assertEqual(len(stats['reference_ids']), 111)
        self.assertEqual(self.log['tool_calls_executed'], 2)
        self.assertEqual(self.log['status'], 'incomplete_response')
        self.assertTrue(stats['unsubmitted'])

    def test_missing_prefix_is_not_a_fresh_motion_run(self):
        stats = self.scripted([[view([0])]]*8, hybrid=True)
        self.assertEqual(stats['failure'], 'no_draft_at_handover')
        self.assertEqual(self.log['turns'], 8)
        self.assertEqual(self.log['status'], 'stopped_without_submission')

    def test_rejected_and_failed_edits_do_not_create_new_checkpoints(self):
        a = anchors(24)
        stats = self.scripted([[view(a)], [write(DRAFT), render(a)],
                               [edit('wrong', 'no'), render(a)],
                               [write('wrong'), ('submit_shader', {})],
                               [write(DRAFT)]])
        self.assertEqual(len(stats['checkpoints']), 1)
        self.assertEqual(stats['turns'][4]['stage'], 'edit_required')
        self.assertEqual(stats['unchanged_writes'], 1)
        self.assertEqual(self.log['tool_calls']['rejected'], 2)
        self.assertEqual(self.log['tool_calls']['skipped'], 1)
        self.assertEqual(stats['same_turn_tested'], 1)
        self.assertEqual(stats['stalled_turns'], 0)

    def test_timeout_split_then_compile_repair(self):
        def snapshot(bench, ids):
            if len(ids) > 2:
                raise ValueError("Render timed out after 45 seconds.")
            if bench.candidate.read_text() == 'oops':
                raise ValueError("Compilation/render failed")
            return mock_snapshot(bench, ids)
        a = anchors(24)
        stats = self.scripted([[view(a)], [write(DRAFT), render(a)],
                               [render(a[:2])], [render(a[2:])],
                               [write("oops"), render(a[:2]), render(a[2:])],
                               [write(DRAFT), render(a[:2]), render(a[2:])]], snapshot)
        self.assertEqual(stats["timeouts"], 1)
        self.assertEqual(stats["turns"][5]["stage"], 'repair')
        self.assertEqual(stats["turns"][3]["stage"], 'verify')
        self.assertEqual(len(stats["checkpoints"]), 1)
        self.assertEqual(self.log["tool_calls"]["skipped"], 1)
        self.assertEqual(stats["rendered_frames"], 8)
        self.assertEqual(stats['stalled_turns'], 0)

    def test_handover_reuses_exact_side_by_side_and_supplements(self):
        a = anchors(144)
        stats = self.scripted([[view([i])] for i in range(7)] + [[write(DRAFT), render(a)]],
                              count=144, hybrid=True)
        self.assertEqual(stats['checkpoints'][0]['turn'], 8)
        self.assertNotIn('Check the exact current version', self.prompts[8])
        self.assertIn('view_reference frame_ids=', self.prompts[8])

    def test_model_ignoring_render_request_is_not_counted(self):
        a = anchors(24)
        stats = self.scripted([[view(a)], [write(DRAFT)], [render(a)], [write(DRAFT), render(a)]])
        self.assertEqual(stats['turns'][2]['stage'], 'verify')
        self.assertEqual(stats['same_turn_tested'], 0)
        self.assertEqual(stats['distinct_changes'], 1)
        self.assertEqual(len(stats['checkpoints']), 1)
        self.assertEqual(stats['unchanged_writes'], 1)
        self.assertEqual(stats['stalled_turns'], 0)

    def test_two_idle_renders_require_an_edit_and_wrong_ids_are_not_compile_errors(self):
        a = anchors(24)
        stats = self.scripted([[view(a)], [write(DRAFT), render(a)],
                               [render(a)], [render(a)], [edit('0.30', '0.40')],
                               [render([24])], [render(a)]])
        self.assertEqual(stats['turns'][4]['stage'], 'edit_required')
        self.assertEqual(set(stats['turns'][4]['offered']), {'write_shader', 'edit_shader'})
        self.assertEqual(stats['turns'][6]['stage'], 'verify')
        self.assertEqual(stats['idle_revision_turns'], 2)
        self.assertEqual(stats['distinct_displays'], 2)
        self.assertEqual(stats['shift_improvements'], 0)
        # The speed remains wrong. Turn seven confirms a higher public error after the brightness edit.
        self.assertEqual([t['stalls'] for t in stats['turns']], [0]*6 + [1])
        self.assertEqual(stats['stalled_turns'], 1)

    def test_delayed_verification_counts_each_rejection_once_then_restores(self):
        a = anchors(24)

        def restore(body):
            previous, last = body['input'][-2:]
            self.assertEqual(previous['type'], 'function_call_output')
            self.assertEqual(last['role'], 'user')
            feedback, source = last['content'].split('Verified candidate to restore:\n')
            self.assertIn('Better verified draft retained.', feedback)
            self.assertEqual(source, DRAFT)
            return [write(source)]

        stats = self.scripted([[view(a)], [write(DRAFT)], [render(a)],
                               [edit('0.30', '0.20')], [render(a[:2])], [render(a[2:])],
                               [render(a)], [view([5])],
                               [edit('0.20', '0.10')], [render(a)], restore,
                               [edit('0.30', '0.20'), render(a)]])
        turns = stats['turns']
        self.assertEqual([r['turn'] for r in stats['checkpoints']], [3, 6, 10])
        self.assertEqual([r['stalls'] for r in turns], [0]*5 + [1]*4 + [2, 0, 0])
        self.assertEqual(turns[8]['stage'], 'edit_required')
        self.assertEqual(stats['idle_revision_turns'], 2)
        self.assertEqual(stats['stalled_turns'], 2)
        self.assertEqual(stats['restores'], [dict(turn=11, matched=True)])
        self.assertEqual(turns[-1]['regressions'], 0)

    def test_tied_checkpoint_is_not_a_second_regression(self):
        a = anchors(24)
        stats = self.scripted([[view(a)], [write(DRAFT), render(a)],
                               [edit('0.30', '0.20'), render(a)],
                               [write(DRAFT + '// comment\n'), render(a)],
                               [edit('0.30', '0.10'), render(a)],
                               [write(DRAFT.replace('12.0', '24.0')), render(a)]])
        self.assertEqual([t['regressions'] for t in stats['turns']], [0, 0, 1, 0, 1, 0])
        self.assertEqual([t['stalls'] for t in stats['turns']], [0, 0, 1, 2, 3, 0])
        self.assertEqual(stats['restores'], [])
        self.assertEqual(stats['promotions'], 1)

    def test_failed_rollback_does_not_claim_success(self):
        a = anchors(24)
        # The model ignores a restore after two regressions. Record the early stop as well.
        stats = self.scripted([[view(a)], [write(DRAFT), render(a)],
                               [edit('0.30', '0.20'), render(a)],
                               [edit('0.20', '0.10'), render(a)], [write('wrong')]])
        self.assertEqual(stats['restores'], [dict(turn=5, matched=False)])
        self.assertEqual(stats['turns'][-1]['stalls'], 2)
        self.assertEqual(stats['turns'][-1]['regressions'], 2)
        self.assertTrue(stats['unsubmitted'])
        self.assertEqual(stats['best_sha256'], digest(DRAFT))
