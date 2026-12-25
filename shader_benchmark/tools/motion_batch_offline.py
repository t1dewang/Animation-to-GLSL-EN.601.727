"""Test the batch Session, editing, rendering and rollback with synthetic data and no formal scoring."""
import argparse
import json
from pathlib import Path
import re
import sys
import tempfile
from unittest.mock import patch

from PIL import Image, ImageDraw

BENCHMARK = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(BENCHMARK))
import run_agent
from audit_motion_batch import audit
from frameworks._motion_checkpoints import digest

DRAFT = """float boxDist(vec2 q) { return max(abs(q.x), abs(q.y)); }
void mainImage(out vec4 c, in vec2 p) {
    float t=iTime, dx=t*12.0;
    p.x-=dx;
    float d=min(boxDist(p-vec2(56.,300.)),boxDist(p-vec2(319.,180.)));
    d=min(d, boxDist(p-vec2(479.,60.)));
    float light=0.30;
    c=vec4(vec3(d<7. ? light : 0.),1.);
}
"""


def picture(shift, light):
    frame = Image.new("RGB", (640, 360))
    draw = ImageDraw.Draw(frame)
    for x, y in ((56, 60), (319, 180), (479, 300)):
        x += shift
        draw.rectangle((x-7, y-7, x+6, y+6), fill=(round(255*light),)*3)
    return frame


def make_clip(public, count=24, timeline='open'):
    frames = public / "frames"
    frames.mkdir(parents=True)
    (public / "clip.json").write_text(json.dumps(dict(duration_seconds=f"{count}/12", timeline=timeline)))
    with (public / "timestamps.csv").open("w") as out:
        print("frame_index,filename,time_fraction_seconds", file=out)
        for i in range(count):
            picture(2*i, 1).save(frames / f"{i}.png")
            print(f"{i},{i}.png,{i}/12", file=out)


def config(name):
    # Use an offline placeholder to distinguish this replay from a formal run.
    return dict(case="synthetic_translation", framework=name, model="offline-script",
                reasoning_effort="medium", max_calls=16)


def view(ids):
    return "view_reference", dict(frame_ids=ids)


def render(ids):
    return "render_shader", dict(frame_ids=ids, view="side_by_side")


def write(source):
    return "write_shader", dict(source=source)


def edit(a, b):
    return "edit_shader", dict(old_text=a, new_text=b)


def response(turn, calls):
    return dict(status="completed", model="offline-script", usage={}, output=[
        dict(type="function_call", name=name, call_id=f"f{turn}_{i}", arguments=json.dumps(args))
        for i, (name, args) in enumerate(calls)])


def mock_snapshot(bench, ids):
    """Stand in for the renderer in unit tests. Native replays use the real renderer."""
    code = bench.candidate.read_text()
    speed = float(re.search(r"dx=t\*\(?([0-9.e+-]+)", code)[1])
    light = float(re.search(r"light=([0-9.]+)", code)[1])
    return [picture(round(speed*i/12), light) for i in ids]


class Script:
    """Use only the public prompt and current draft to simulate a slow start, local edits and a final regression."""
    def __init__(self, hybrid):
        self.hybrid = hybrid
        self.source = ""
        self.ratios = []
        self.instructions = []

    def __call__(self, body):
        history = body["input"]
        def ids(kind):
            return [m['call_id'] for m in history if m.get('type') == kind]
        if ids('function_call') != ids('function_call_output'):
            raise AssertionError("Tool calls and responses do not match in the history.")
        prompt = body["instructions"]
        self.instructions.append(prompt)
        turn = len(self.instructions)
        allowed = {tool['name'] for tool in body['tools']}
        lists = [json.loads(s) for s in re.findall(r"frame_ids=(\[[0-9, ]+\])", prompt)]
        if self.hybrid and turn <= 8:
            # The unguided prefix hands over a draft without observing both fixed frame pairs.
            calls = [[view([4, 5])], [write(DRAFT.replace("0.30", "0.10"))],
                     [render([4, 5])], [view([0, 1])], [edit("0.10", "0.20")],
                     [render([0, 1])], [view([11, 12])], [edit("0.20", "0.30")]][turn-1]
        elif allowed == {"submit_shader"}:
            calls = [("submit_shader", {})]
        elif allowed == {"write_shader"}:
            restored = history[-1]["content"].split("Verified candidate to restore:\n")[1]
            calls = [write(restored)]
        elif allowed == {"view_reference"}:
            calls = list(map(view, lists))
        elif "write_shader" not in allowed:
            calls = [render(lists[0])] + [view(x) for x in lists[1:]]
        elif not self.source:
            calls = [write(DRAFT), render(lists[0])]
        else:
            note = history[-1]["content"]
            if "editing. [" in note and not self.ratios:
                hypothesis = json.JSONDecoder().raw_decode(note.split("editing. ", 1)[1])[0][0]
                self.ratios.append(hypothesis["image_rate_ratio"])
                change = edit(hypothesis["old_text"], hypothesis["new_text"])
            else:
                # This fixed brightness change is independent of speed, reference code and evaluation scores.
                previous = re.search(r"light=([0-9.]+)", self.source)[1]
                value = .05 if turn == 14 else float(previous) + .06
                change = edit("light="+previous, f"light={value:.2f}")
            if "Three calls in order" in prompt:
                calls = [render(lists[0]), change, render(lists[1])]
            else:
                calls = [change, render(lists[0])] + [view(x) for x in lists[1:]]
        if not 1 <= len(calls) <= 3 or not all(k in allowed for k, _ in calls):
            raise AssertionError("The script used a tool or batch size outside the current turn limits.")
        for tool, args in calls:
            if tool == 'write_shader':
                self.source = args['source']
            elif tool == 'edit_shader':
                self.source = self.source.replace(args['old_text'], args['new_text'], 1)
        return response(turn, calls)


def replay(folder, hybrid, native):
    public = folder / "public"
    make_clip(public)
    name = "baseline_motion_batch" if hybrid else "motion_batch"
    run = folder / "synthetic"
    script = Script(hybrid)
    with (patch.object(run_agent, "api_call", side_effect=script),
          patch.object(run_agent.requests, "post", side_effect=AssertionError("Network requests are disabled.")),
          patch.object(run_agent, "say")):
        if native:
            result = run_agent.run_agent(config(name), public, run)
        else:
            with patch.object(run_agent.BenchTools, "snapshot", mock_snapshot):
                result = run_agent.run_agent(config(name), public, run)

    log = audit(run)
    stats = result["motion_review"]
    if (result["status"] != "submitted" or not stats.get("submitted_incumbent")
            or digest((run/"submitted.glsl").read_text()) != stats['best_sha256']
            or script.ratios != [2.0] or not stats["restores"][-1]["matched"]):
        raise AssertionError(f"The {name} replay failed to estimate speed, restore a draft or submit as expected.")
    records = stats['checkpoints']
    def metrics(entry):
        return {k: round(entry["evidence"][k], 9) for k in ("ssim", "rgb_mae", "delta_mae")}
    return dict(framework=name, scripted_turns=log['turns'], stages=[s['stage'] for s in stats['turns']],
                tools_executed=log['tool_calls_executed'], returned_render_frames=log['render_frames'],
                submit_frames=log['submit_frames'], references=log['distinct_references'],
                new_version_render_turns=stats['same_turn_tested'], verified_versions=len(records),
                distinct_displays=stats['distinct_displays'], promotions=stats['promotions'],
                measurable_shift_comparisons=stats['measurable_shift_comparisons'],
                shift_improvements=stats['shift_improvements'], rate_effect=records[1]['shift_change'],
                idle_revision_turns=stats['idle_revision_turns'], regressions=log['motion_review']['regressions'],
                challenges=sum(bool(x.get('challenge', {}).get('compared')) for x in records),
                restored=stats['restores'], suggested_speed_ratios=script.ratios,
                initial_panel=metrics(records[0]), after_rate_edit=metrics(records[1]),
                submitted_panel=metrics(next(r for r in records if r['source_sha256'] == stats['best_sha256'])),
                rejected_last_panel=metrics(records[-1])), script


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--native", action="store_true", help="Run the local wgpu renderer and Chrome WebGL2 checks.")
    options = parser.parse_args()
    rows = []
    for use_prefix in [False, True]:
        with tempfile.TemporaryDirectory() as work:
            row, _ = replay(Path(work), use_prefix, options.native)
            rows.append(row)
    print(json.dumps(dict(renderer="wgpu+Chrome WebGL2" if options.native else "mock",
                          model_api_calls=0, billed_tokens=0, cost_usd=0, results=rows),
                     ensure_ascii=False, indent=2))
