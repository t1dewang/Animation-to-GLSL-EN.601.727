"""Offline checks for the shared turn budget and ordered tool execution."""
import io
import json
import tempfile
import unittest
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import Mock, patch

from PIL import Image

import run_agent
from frameworks import baseline, modular_reconstruction
from shader_tools import image_item, text_item


class ToolBatchTests(unittest.TestCase):
    def setUp(self):
        root = tempfile.TemporaryDirectory()
        self.addCleanup(root.cleanup)
        self.run_dir = Path(root.name)
        self.bench = SimpleNamespace(call=Mock(return_value=[text_item("ok")]), submitted=False,
                                     sampling_description="12 fps", timeline_description="open")
        self.config = dict(model="offline", reasoning_effort="medium", max_calls=16)
        self.state = dict(status="running", input_tokens=0, output_tokens=0)
        self.trace = io.StringIO()
        self.session = run_agent.Session(self.config, self.bench, self.run_dir, self.state, self.trace)
        self.api = self.enterContext(patch.object(run_agent, "api_call"))
        self.enterContext(patch.object(run_agent, "say"))

    def reply(self, *names):
        items = []
        for i, name in enumerate(names):
            args = {
                "view_reference": {"frame_ids": [i]},
                "render_shader": {"frame_ids": [i], "view": "side_by_side"},
                "write_shader": {"source": "draft"},
                "edit_shader": {"old_text": "draft", "new_text": "edited"},
            }.get(name, {})
            items.append(dict(type="function_call", name=name, call_id=f"{self.session.turn}-{i}",
                              arguments=json.dumps(args)))
        if not items:
            items = [dict(type="message", role="assistant", content=[dict(type="output_text", text="{}")])]
        return dict(status="completed", output=items, usage=dict(input_tokens=5, output_tokens=2))

    def turn(self, *names, tools=None):
        self.api.return_value = self.reply(*names)
        _, calls = self.session.ask([], "offline", tools=tools)
        results = self.session.call_tools(calls)
        self.assertEqual([r["call_id"] for r in results], [c["call_id"] for c in calls])
        self.session.flush()
        event = json.loads(self.trace.getvalue().splitlines()[-1])
        return [c["status"] for c in event["tool_calls"]]

    def test_last_turn_and_accounting(self):
        for _ in range(15):
            self.assertEqual(self.turn("read_shader", "edit_shader", "render_shader"), ["ok"] * 3)
        self.assertTrue(self.api.call_args.args[0]["parallel_tool_calls"])
        self.turn("submit_shader", tools=["submit_shader"])
        self.assertEqual(self.state["tool_calls_executed"], 46)
        self.assertEqual(self.state["requests_attempted"], 16)
        self.assertEqual((self.state["input_tokens"], self.state["output_tokens"]), (80, 32))
        self.assertEqual(len(self.trace.getvalue().splitlines()), 16)
        with self.assertRaises(RuntimeError):
            self.session.ask([], "over budget")
        self.assertEqual(self.api.call_count, 16)

    def test_reject_before_any_side_effect(self):
        self.assertEqual(self.turn(*["write_shader"] * 4), ["rejected"] * 4)
        self.assertEqual(self.turn("edit_shader", "submit_shader"), ["rejected"] * 2)
        self.assertEqual(self.turn("read_shader", "write_shader", tools=["read_shader"]), ["rejected"] * 2)
        self.bench.call.assert_not_called()
        self.assertEqual(self.turn("read_shader"), ["ok"])
        self.assertEqual(self.session.turn, 4)

    def test_failed_edit_blocks_stale_render(self):
        for view in ([text_item("ok")], ValueError("invalid frame")):
            self.bench.call.side_effect = [ValueError("edit failed"), view]
            statuses = self.turn("edit_shader", "view_reference", "render_shader")
            self.assertEqual(statuses, ["error", "error" if isinstance(view, Exception) else "ok", "skipped"])
        self.assertEqual(self.state["tool_calls_executed"], 4)

    def test_frameworks_preserve_batches(self):
        def fake_tool(name, args):
            if name == "write_shader":
                self.bench.source = args["source"]
            if name == "edit_shader":
                self.assertEqual(self.bench.source, args["old_text"])
                self.bench.source = args["new_text"]
            if name == "submit_shader":
                self.assertEqual(self.bench.source, "edited")
                self.bench.submitted = True
            if name in ("view_reference", "render_shader"):
                if name == "render_shader":
                    self.assertEqual(self.bench.source, "edited" if "edit_shader" in observed else "draft")
                i = args["frame_ids"][0]
                view = "reference" if name == "view_reference" else "side_by_side"
                width = 640 if view == "reference" else 1280
                return [text_item(f"frame {i} | t={i}/12 s | {view}"),
                        image_item(Image.new("RGB", (width, 360)))]
            return [text_item("ok")]

        self.bench.call.side_effect = fake_tool
        for framework in (baseline, modular_reconstruction):
            with self.subTest(framework=framework.__name__):
                self.bench.submitted = False
                self.bench.source = ""
                self.session = run_agent.Session(self.config, self.bench, self.run_dir, self.state, self.trace)
                observed = []

                def respond(body):
                    history = body["input"]
                    ids = [x["call_id"] for x in history if x.get("type") == "function_call"]
                    replies = [x["call_id"] for x in history if x.get("type") == "function_call_output"]
                    self.assertEqual(ids, replies)
                    names = {tool["name"] for tool in body.get("tools", [])}
                    if not names:
                        self.assertNotIn("parallel_tool_calls", body)
                        return self.reply()
                    if not observed:
                        batch = ["view_reference"] * 3
                    elif "write_shader" not in observed:
                        batch = ["write_shader", "render_shader", "render_shader"]
                    elif "edit_shader" in names and "edit_shader" not in observed:
                        batch = ["edit_shader", "render_shader"]
                    elif "submit_shader" in names:
                        batch = ["submit_shader"]
                    else:
                        batch = ["render_shader", "render_shader"]
                    self.assertTrue(set(batch) <= names)
                    observed.extend(batch)
                    return self.reply(*batch)

                self.api.side_effect = respond
                framework.run(self.session)
                self.assertTrue(self.bench.submitted)
                self.assertIn("edit_shader", observed)
                self.assertLessEqual(self.session.turn, 16)
                if framework is modular_reconstruction:
                    steps = self.state["stage_history"]
                    self.assertIn("plan", [s["stage"] for s in steps])
                    draft = next(s for s in steps if s["stage"] == "draft")
                    self.assertEqual([m["call"] for m in draft["measurements"]], [2, 3])
                    self.assertEqual(draft["measurements"][1]["regions"][0]["motion"][0]["frames"], [1, 2])
