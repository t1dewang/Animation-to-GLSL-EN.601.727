"""Single-agent reconstruction with measurements from the public tool images only."""
import base64
import io
import json
from collections import deque
from fractions import Fraction
from itertools import groupby
from time import perf_counter

import numpy as np
from PIL import Image
from scipy.ndimage import maximum_filter
from skimage.feature import match_template

from .baseline import PROMPT


VIEW, READ = "view_reference", "read_shader"
WRITE, EDIT = "write_shader", "edit_shader"
RENDER, SUBMIT = "render_shader", "submit_shader"

WORKFLOW = """\
Survey the shot, select regions to measure, then build and correct one editable shader.
Use local functions for major objects and separate time transforms from geometry and color.
Use continuous time for smooth motion, preserve intentional cuts and holds, respect loops
and extrapolate continuing motion. Always render side_by_side at matched timestamps.
Choose your own render frames when useful. After a write or edit without a render,
the framework adds a side_by_side check if a tool slot remains.

Pixel reports use image coordinates (origin top left, +x right, +y DOWN). Convert to GLSL.
edge_center and edge_box describe visible contrast, not segmented object boundaries.
Motion is local translation between consecutive frames. dx,dy are pixels, px_s is [vx,vy],
delta_px_s is candidate minus reference. null means unmeasurable. aliases are alternative
shifts in pixels on the named axis. Repeated patterns admit multiple speeds, so check
the shortest plausible shift against nearby pairs and stationary landmarks. A high RGB
error (0-255) can also reflect a phase offset. Low contrast, occlusion, deformation, cuts or
multiple objects can invalidate a match. Never treat a missing measurement as zero.
Prioritize motion direction, speed, phase and event timing, then shape, color and detail.
Correct the largest supported mismatch and recheck the same region plus a fresh time."""

PLAN = """\
This is the one text-only planning turn. Return JSON only, no tool call. Give a brief
timeline and up to four regions for immediate pixel measurement on the frames already seen.
Use integer [left,top,right,bottom] pixel boxes in 640x360, exclusive right and bottom,
minimum 12x12. Include motion for each moving feature and periodicity for repeats.
Use a tight interior box spanning several repeats for a moving pattern. For translating
objects include distinctive features near the center and room to move. Separate foreground,
background and internal motion. Include a short hypothesis per region. Example format:
{"timeline":"...","regions":[{"name":"feature","bbox":[80,60,180,140],
"hypothesis":"...","measure":["position","geometry","color","motion","periodicity"]}]}"""

MEASURES = ("position", "geometry", "color", "motion", "periodicity")


# Region selection and pixel measurements

def regions_from(text, fallback):
    """Keep only bounded screen regions. A malformed plan never costs a second turn."""
    try:
        plan, _ = json.JSONDecoder().raw_decode(text[text.index("{"):])
    except ValueError:
        plan = {}
    rows = plan.get("regions") if isinstance(plan, dict) else None
    regions = []
    for row in rows if isinstance(rows, list) else []:
        box = row.get("bbox") if isinstance(row, dict) else None
        if not (isinstance(box, list) and len(box) == 4 and all(type(i) is int for i in box)):
            continue
        x, y, right, bottom = box
        if not (0 <= x <= right - 12 and right <= 640 and 0 <= y <= bottom - 12 and bottom <= 360):
            continue
        requested = row.get("measure")
        measures = [m for m in MEASURES if isinstance(requested, list) and m in requested]
        regions.append({"name": str(row.get("name", "region"))[:40], "bbox": box,
                        "measure": measures or list(MEASURES)})
        if len(regions) == 4:
            break
    return regions or [{"name": "automatic", "bbox": fallback, "measure": list(MEASURES)}]


def images(output, references):
    """Decode one tool's timestamped PNGs in order."""
    candidates = {}
    ids = set()
    for label, item in zip(output[::2], output[1::2]):
        frame, time, view = label["text"].split(" | ")
        index = int(frame.split()[1])
        seconds = Fraction(time[2:-2])
        data = base64.b64decode(item["image_url"].split(",", 1)[1])
        with Image.open(io.BytesIO(data)) as png:
            pixels = np.asarray(png.convert("RGB"))
        if view == "side_by_side":
            pixels, candidates[index] = np.hsplit(pixels, 2)
        if view == "candidate":
            candidates[index] = pixels
        else:
            references[index] = (seconds, pixels)
        ids.add(index)
    return ids, candidates


def gray(rgb):
    return rgb.astype(np.float32) @ np.array([0.299, 0.587, 0.114], dtype=np.float32)


def peak_offset(line, index):
    """Parabolic subpixel refinement around a sampled maximum."""
    if index == 0 or index == len(line) - 1:
        return 0.0
    left, center, right = map(float, line[index - 1:index + 2])
    curvature = 2 * center - left - right
    if curvature <= 1e-5 or center < max(left, right):
        return 0.0
    return (right - left) / (2 * curvature)


def periodicity(image):
    """Find the first strong repeat along a coherent row or column profile."""
    contrast = image.std()
    for axis in sorted((0, 1), key=lambda i: -image.mean(axis=i).std()):
        signal = image.mean(axis=axis).astype(float)
        signal -= signal.mean()
        if signal.std() < max(2, 0.3 * contrast):
            continue
        n = len(signal)
        energy = np.r_[0, np.cumsum(signal ** 2)]
        lag = np.arange(n // 2 + 1)
        norm = np.sqrt(energy[n - lag] * np.maximum(energy[n] - energy[lag], 0))
        corr = np.correlate(signal, signal, "full")[n - 1 + lag] / np.maximum(norm, 1e-8)
        for k in range(3, len(corr) - 1):
            if corr[k] > 0.72 and corr[k - 1] < corr[k] >= corr[k + 1]:
                return {"axis": "xy"[axis], "period_px": round(k + peak_offset(corr, k), 2)}
    return {}


def displacement(a, b):
    """Track the central block of a in b. Flags are heuristics, not probabilities."""
    first, second = gray(a), gray(b)
    h, w = first.shape
    my, mx = min(h // 4, 32), min(w // 4, 32)
    block = first[my:h - my, mx:w - mx]
    if min(block.std(), second.std()) < 2:
        return None
    scores = match_template(second.astype(float), block.astype(float))
    best = float(scores.max())
    if best < 0.45:
        return None
    # Nearly equal correlation peaks are common for stripes. Avoid argmax's edge bias.
    peaks = (scores >= maximum_filter(scores, size=3) - 1e-8) & (scores >= best - 0.045)
    ys, xs = np.nonzero(peaks)
    nearest = np.argmin((ys - my) ** 2 + (xs - mx) ** 2)
    y, x = int(ys[nearest]), int(xs[nearest])
    dx = x - mx + peak_offset(scores[y], x)
    dy = y - my + peak_offset(scores[:, x], y)
    if np.array_equal(a, b):
        dx = dy = 0.0
    repeat = periodicity(first)
    confidence = "high"
    if repeat or len(xs) > 1 or best < 0.85:
        confidence = "medium"
    if abs(x - mx) == mx or abs(y - my) == my or best < 0.65:
        confidence = "low"
    result = dict(dx=round(dx, 3), dy=round(dy, 3), confidence=confidence, **repeat)
    # A one-dimensional pattern cannot reveal movement parallel to its stripes.
    for axis, key in enumerate(("dy", "dx")):
        if block.std(axis=axis).mean() < 0.75:
            result[key] = None
            result["confidence"] = "low"
    if repeat and result["d" + repeat["axis"]] is not None:
        # A far repeat can align with integer pixels more closely than the nearest peak.
        key, period = "d" + repeat["axis"], repeat["period_px"]
        value = result[key]
        shortest = round(value - round(value / period) * period, 3)
        result[key] = shortest
        result["aliases"] = [round(shortest + sign * period, 3) for sign in (-1, 1)]
        if value != shortest and value not in result["aliases"]:
            result["aliases"].append(value)
    elif len(xs) > 1 and result["dx"] is not None and result["dy"] is not None:
        other = np.hypot(xs - x, ys - y) >= 3
        if other.any():
            i = np.argmax(np.where(other, scores[ys, xs], -np.inf))
            result["alternative_xy"] = [int(xs[i] - mx), int(ys[i] - my)]
    return result


def appearance(rgb, box, measures):
    stats = {}
    if "color" in measures:
        stats["rgb_mean"] = rgb.mean((0, 1)).round(1).tolist()
        stats["rgb_std"] = rgb.std((0, 1)).round(1).tolist()
    image = gray(rgb)
    if "periodicity" in measures:
        stats.update(periodicity(image))
    if "geometry" in measures or "position" in measures:
        edges = np.hypot(*np.gradient(image))
        y, x = np.nonzero(edges >= max(3, np.percentile(edges, 90)))
        if len(x):
            x, y = x + box[0], y + box[1]
            if "position" in measures:
                stats["edge_center"] = [round(float(x.mean()), 1), round(float(y.mean()), 1)]
            if "geometry" in measures:
                stats["edge_box"] = [int(x.min()), int(y.min()), int(x.max()) + 1, int(y.max()) + 1]
    return stats


def difference(a, b):
    return np.abs(a.astype(np.float32) - b).mean(axis=2)


def hotspot(a, b):
    """Locate a large change on an 8 by 6 grid, including outside the selected boxes."""
    tiles = difference(a, b).reshape(6, 60, 8, 80).mean((1, 3))
    y, x = map(int, np.unravel_index(tiles.argmax(), tiles.shape))
    return float(tiles[y, x]), [80 * x, 60 * y, 80 * (x + 1), 60 * (y + 1)]


def motion(a, b, dt):
    shift = displacement(a, b)
    if shift is None:
        return None
    shift["px_s"] = [round(shift[k] / dt, 2) if shift[k] is not None else None for k in ("dx", "dy")]
    if "aliases" in shift:
        speed = shift["px_s"]["xy".index(shift["axis"])]
        shift["cycles_s"] = round(speed / shift["period_px"], 3)
    return shift


def measure(regions, references, ids, candidates=None):
    """Compare only matched public timestamps. Never infer velocity from sparse views."""
    ids = sorted(ids & references.keys())
    if not ids:
        return {"warning": "No matched reference. Render side_by_side."}
    pairs = [(i, i + 1) for i in ids if i + 1 in ids]
    anchor = pairs[0][0] if pairs else ids[0]
    report = {"appearance_frame": anchor, "regions": []}
    if not pairs:
        report["warning"] = "No consecutive pair. Include consecutive IDs for motion."
    if candidates:
        (error, tile), frame = max((hotspot(references[i][1], candidates[i]), i) for i in ids)
        if error > 1:
            report.update(largest_error_tile=tile, error_frame=frame, tile_rgb_mae=round(error, 2))
    for region in regions:
        box, methods = region["bbox"], region["measure"]
        x, y, right, bottom = box
        ref = {i: references[i][1][y:bottom, x:right] for i in ids}
        row = {"name": region["name"], "bbox": box, "ref": appearance(ref[anchor], box, methods)}
        if candidates:
            cand = {i: candidates[i][y:bottom, x:right] for i in ids}
            row["candidate"] = appearance(cand[anchor], box, methods)
            errors = {i: round(float(difference(ref[i], cand[i]).mean()), 2) for i in ids}
            row["rgb_mae_by_frame"] = errors
        if "motion" in methods or "periodicity" in methods:
            row["motion"] = []
            for i, j in pairs:
                dt = float(references[j][0] - references[i][0])
                if dt <= 0:
                    continue
                match = {"frames": [i, j], "ref": motion(ref[i], ref[j], dt)}
                if candidates:
                    match["candidate"] = motion(cand[i], cand[j], dt)
                    if match["ref"] and match["candidate"]:
                        match["delta_px_s"] = [round(c - r, 2) if None not in (c, r) else None for c, r in
                                               zip(match["candidate"]["px_s"], match["ref"]["px_s"])]
                row["motion"].append(match)
        report["regions"].append(row)
    return report


def survey(references, ids):
    report = {"rgb_mean_by_frame": {
        i: references[i][1].mean((0, 1)).round(1).tolist() for i in sorted(ids)
    }}
    for i in sorted(ids):
        if i + 1 in ids:
            change, tile = hotspot(references[i][1], references[i + 1][1])
            if change > 1:
                report.update(pair=[i, i + 1], change_tile=tile)
            break
    return report


# Compact model inputs and automatic rendering

def compact_report(report):
    """Keep actual samples, including peak errors. The full report stays in run.json."""
    summary = report.copy()
    if "rgb_mean_by_frame" in report:
        colors = report["rgb_mean_by_frame"]
        ids = sorted(colors)
        summary["rgb_mean_by_frame"] = {i: colors[i] for i in (ids[0], ids[len(ids) // 2], ids[-1])}
    if "regions" not in report:
        return summary
    summary["regions"] = []
    for row in report["regions"]:
        region = row.copy()
        errors = row.get("rgb_mae_by_frame", {})
        if errors:
            worst = max(errors, key=errors.get)
            region["rgb_mae_by_frame"] = {i: errors[i] for i in sorted({min(errors), worst, max(errors)})}
        motion = row.get("motion", [])
        if len(motion) > 3:
            # Keep both ends and the largest measured discrepancy, or a middle reference pair.
            def priority(i):
                pair = motion[i]
                delta = max((abs(v) for v in pair.get("delta_px_s", []) if v is not None), default=-1)
                return delta, pair["ref"] is not None, -abs(i - len(motion) // 2)

            middle = max(range(1, len(motion) - 1), key=priority)
            region["motion"] = [motion[0], motion[middle], motion[-1]]
        summary["regions"].append(region)
    return summary


def frame_ranges(ids):
    """Lossless, inclusive ranges for sampling cues, even with long frame batches."""
    ranges = []
    for _, group in groupby(enumerate(sorted(set(ids))), key=lambda p: p[1] - p[0]):
        values = [i for _, i in group]
        ranges.append(str(values[0]) if len(values) == 1 else f"{values[0]}-{values[-1]}")
    return ", ".join(ranges) or "none"


def text(value):
    return {"type": "input_text", "text": value}


def comments(source):
    return "\n".join(line.strip() for line in source.splitlines() if line.lstrip().startswith("//"))


def check_frames(sampling, seen, preferred_pairs=()):
    """Revisit a known pair, sample a new interval and include a distant time."""
    count, label, _ = sampling.partition(" public frames")
    known = sorted(seen)
    if not label or not count.isdigit():
        return known[:5]  # Without a public count, use only confirmed IDs.
    n = int(count)
    if n <= 5:
        return list(range(n))
    pairs = preferred_pairs or [i for i in known if i + 1 in seen]
    anchor = pairs[len(pairs) // 2] if pairs else min(known[0] if known else 0, n - 2)
    used = sorted(set(known) | {anchor, anchor + 1})
    left, right = max(zip([-1] + used, used + [n]), key=lambda gap: gap[1] - gap[0])
    fresh = (left + right - 1) // 2 if right - left >= 3 else (0 if anchor >= n // 2 else n - 2)
    ids = {anchor, anchor + 1, fresh, fresh + 1}
    ids.add(max(range(n), key=lambda i: min(abs(i - j) for j in ids)))
    return sorted(ids)


def needs_render(calls, tools, limit):
    """Append only for an unrendered final revision in an otherwise valid batch."""
    names = [call["name"] for call in calls]
    if (len(names) >= limit or "submit_shader" in names or "render_shader" not in tools
            or not set(names).issubset(tools)):
        return False
    for name in reversed(names):
        if name in ("write_shader", "edit_shader", "render_shader"):
            return name != "render_shader"
    return False


class CompactContext:
    """Rebuild each request from public tool outputs, without replaying the transcript."""

    def __init__(self):
        self.source = ""
        self.plan = ""
        self.notes = deque(maxlen=5)
        self.errors = []
        self.references = []
        self.renders = []
        self.reference_stats = ""
        self.comparison_stats = ""
        self.auto_rendered = False

    def ask(self, session, step, tools, *, seen=None, preferred_pairs=()):
        """One Session request per stage. Only decision turns need the visual evidence."""
        directive = step["directive"]
        if tools == ["submit_shader"]:
            mode = "submit"
            parts = [text("Submit the current shader now.")]
            instructions = "Call submit_shader once with no arguments."
        elif tools == ["render_shader"]:
            mode = "render"
            instructions = (f"Choose public frames and render side_by_side. {session.sampling_description}. "
                            f"{session.timeline_description}\n{directive}")
            # Preserve the model's timing cues for adaptive sampling, without resending GLSL.
            cues = comments(self.source)
            parts = [text(self.plan[:600] or "Check the current shader.")]
            if cues and cues != self.plan:
                parts.append(text(cues[:600]))
            parts.extend(text(error) for error in self.errors)
        else:
            mode = "decision"
            instructions = session.state["instructions"] + "\n" + directive
            parts = [text("Reconstruct the clip and submit your GLSL.")]
            if self.plan:
                parts.append(text("Initial plan and hypotheses:\n" + self.plan))
            if self.source:
                parts.append(text("Current complete GLSL (match exactly for edits):\n" + self.source))
            if self.notes:
                parts.append(text("Recent actions:\n" + "\n".join(self.notes)))
            parts.extend(text(error) for error in self.errors)
            parts.extend(self.references)
            parts.extend(self.renders)
            parts.extend(text(note) for note in (self.reference_stats, self.comparison_stats) if note)
        step.update(tools=tools, context_mode=mode, input_images=sum(p["type"] == "input_image" for p in parts))
        before = session.state.get("input_tokens", 0)
        items, calls = session.ask([{"role": "user", "content": parts}], instructions, tools=tools)
        step["input_tokens"] = session.state.get("input_tokens", 0) - before
        if calls is None:
            return items, None, []
        # Keep the model response intact. One ordinary tool batch preserves budget,
        # execution order and the runner's skip-on-failure behavior.
        self.auto_rendered = False
        if seen is not None and needs_render(calls, tools, session.state["max_tool_calls_per_turn"]):
            ids = check_frames(session.sampling_description, seen, preferred_pairs)
            if ids:
                call_id = f"framework_auto_render_{session.turn}"
                while any(c["call_id"] == call_id for c in calls):
                    call_id += "_"
                step["auto_render"] = {"call_id": call_id, "frame_ids": ids}
                calls = [*calls, {"type": "function_call", "name": "render_shader", "call_id": call_id,
                                  "arguments": json.dumps({"frame_ids": ids, "view": "side_by_side"})}]
        results = session.call_tools(calls)
        if "auto_render" in step:
            self.auto_rendered = any(item["type"] == "input_image" for item in results[-1]["output"])
            step["auto_render"]["returned_images"] = self.auto_rendered
        # Keep the initial survey through planning and drafting. Consume later images
        # on a decision, except when the whole attempt failed and needs another look.
        if mode == "decision" and self.source and any(
                not r["output"][0]["text"].startswith("Tool error:") for r in results):
            self.references.clear()
            self.renders.clear()
        self.record(session.turn, session.text(items), calls, results)
        return items, calls, results

    def record(self, turn, message, calls, results):
        """Mirror only successful operations in execution order, including partial batches."""
        self.errors.clear()
        if not calls:
            self.plan = message
            return
        views = []
        actions = []
        for call, result in zip(calls, results, strict=True):
            name, output = call["name"], result["output"]
            first = output[0]["text"]
            if first.startswith("Tool error:"):
                self.errors.append(f"{name}: {first}")
                if name == "edit_shader" and first.startswith("Tool error: Expected exactly one"):
                    self.errors.append("Unapplied edit (excerpt): " + call["arguments"][:600])
                actions.append(name + " failed")
                continue
            args = json.loads(call["arguments"])
            actions.append(name)
            if name in ("write_shader", "edit_shader"):
                if name == "write_shader":
                    self.source = args["source"]
                    if not self.plan:
                        self.plan = comments(self.source)[:800]
                else:
                    self.source = self.source.replace(args["old_text"], args["new_text"], 1)
                # Match the universal newlines returned by the tool's read_text().
                self.source = self.source.replace("\r\n", "\n").replace("\r", "\n")
                self.references.clear()
                self.renders.clear()
                self.comparison_stats = ""
            elif name == "read_shader":
                self.source = first
            elif name in ("view_reference", "render_shader"):
                actions[-1] += " " + frame_ranges(args["frame_ids"])
                (views if name == "view_reference" else self.renders).extend(output)
        self.references.extend(views)
        note = f"T{turn}: " + ", ".join(actions)
        self.notes.append(note + (" — " + message[:240] if message else ""))


# Reconstruction workflow

def run(session):
    task = PROMPT.format(sampling=session.sampling_description, timeline=session.timeline_description)
    prompt = task + "\n" + WORKFLOW
    context = CompactContext()
    references, regions, steps = {}, [], []
    planned_pairs = []
    session.state.update(instructions=prompt, stage_history=steps, measurement_seconds=0.0,
                         context_policy="compact")
    views = version = checks = 0
    compared = set()
    repair = paired = verified = False

    while not session.done:
        left = session.max_calls - session.turn
        adjacent = [i for i in sorted(references) if i + 1 in references]
        if left == 1:
            stage, tools, goal = "submit", [SUBMIT], "Submit now."
        elif repair:
            stage, tools, goal = "repair", [EDIT, WRITE, RENDER], "Repair the error first, then render the fix."
        elif not version and not regions and left >= 3 and not references:
            stage, tools, goal = "survey", [VIEW], "Sample the whole timeline. Adapt the frame count to shot complexity."
        elif not version and not regions and left >= 5 and (views < 2 or (not adjacent and session.turn < 3)):
            stage, tools = "sequence", [VIEW]
            goal = ("Select consecutive IDs around visible motion. Include at least three in a row "
                    "and a second adjacent pair elsewhere. Avoid sampling only at whole seconds.")
        elif not version and not regions and left >= 4:
            stage, tools, goal = "plan", [], PLAN
        elif not version:
            stage, tools = "draft", [WRITE, RENDER]
            goal = ("Write a moving draft using the measurements and timeline, then render a measured "
                    "adjacent pair, a fresh pair and a distant time.")
        elif left == 2 and context.auto_rendered:
            stage, tools = "verify", [SUBMIT, EDIT, RENDER]
            goal = "Review the new measurements. Submit if ready or make one final edit and render it now."
        elif not paired or (left == 2 and not verified):
            stage, tools = ("verify" if left <= 3 else "compare"), [RENDER]
            goal = ("Render side_by_side. Repeat a measured adjacent pair, add a fresh pair and a "
                    "distant time. Check both the last change and any regression.")
        elif left == 2:
            stage, tools, goal = "submit", [SUBMIT], "Submit the checked shader."
        elif left == 3:
            stage, tools = "verify", [RENDER, EDIT]
            goal = ("Check a fresh adjacent pair and a familiar time, or make one small targeted "
                    "edit and recheck it. Submit alone if available and satisfied.")
            if verified:
                tools.append(SUBMIT)
        else:
            stage, tools = "correct", [EDIT, WRITE, RENDER, VIEW, READ]
            goal = ("Compare reference and candidate. Fix the most important error now, or inspect "
                    "a specific uncertainty. Preserve good features. Recheck edits with a render.")
            if verified and checks >= 2:
                tools.append(SUBMIT)
                goal += " Submit if satisfied."

        # The plan replaces one ordinary tool turn, with the same Session.ask accounting.
        directive = (f"Turn {session.turn + 1}/{session.max_calls}. {left} turns including submission. "
                     f"Seen reference IDs: {frame_ranges(references)}. "
                     f"Compared this version: {frame_ranges(compared)}.\n{goal}")
        if tools == [RENDER] and planned_pairs:
            directive += f"\nReference pairs from the plan (start IDs, each paired with +1): {frame_ranges(planned_pairs)}."
        step = {"turn": session.turn + 1, "stage": stage, "version": version, "directive": directive}
        steps.append(step)
        items, calls, results = context.ask(session, step, tools, seen=references.keys(),
                                            preferred_pairs=planned_pairs)
        if calls is None:
            return
        step["tool_calls"] = [call["name"] for call in calls]

        reports = []
        start = perf_counter()
        if stage == "plan":
            planned_pairs = adjacent
            change, tile = max((hotspot(references[i][1], references[i + 1][1]) for i in adjacent),
                               default=(0, None))
            regions = regions_from(session.text(items), tile if change > 1 else [0, 0, 640, 360])
            session.state["regions"] = regions
            reports.append(measure(regions, references, set(references)))

        # Combine split renders only within the same turn and shader version.
        rendered = {}
        known = set(references)
        for index, (call, result) in enumerate(zip(calls, results, strict=True), 1):
            name = call["name"]
            output = result["output"]
            message = output[0]["text"]
            if message.startswith("Tool error:"):
                if name in (RENDER, SUBMIT) and message.startswith((
                        "Tool error: Compilation/render failed:", "Tool error: Render timed out",
                        "Tool error: Shadertoy (WebGL2", "Tool error: The candidate is still empty.")):
                    repair = True
                continue
            if name in (EDIT, WRITE):
                version += 1
                compared.clear()
                rendered.clear()
                repair = paired = verified = False
            if name not in (VIEW, RENDER):
                continue

            ids, candidates = images(output, references)
            neighbors = {j for i in ids for j in (i - 1, i + 1)}
            if name == VIEW:
                views += 1
                ids.update(neighbors & references.keys())
                report = measure(regions, references, ids) if regions else survey(references, ids)
            else:
                ids.update(neighbors & rendered.keys())
                rendered.update(candidates)
                report = measure(regions, references, ids, rendered)
                matched = ids & references.keys()
                compared.update(matched)
                automatic = call["call_id"] == step.get("auto_render", {}).get("call_id")
                if version and any(i + 1 in matched for i in matched):
                    paired = True
                    if not automatic:
                        checks += 1
                batch = rendered.keys() & references.keys()
                if not automatic and paired and batch - known and batch & known and max(batch) - min(batch) > 2:
                    verified = True
            reports.append({"call": index, "version": version, **report})
        if not reports:
            continue
        elapsed = perf_counter() - start
        session.state["measurement_seconds"] += elapsed
        step.update(measurements=reports, measurement_seconds=round(elapsed, 5))
        step["measurement_chars"] = len(json.dumps(reports, separators=(",", ":"), allow_nan=False))
        # A render followed by an edit in the same batch describes an obsolete version.
        current = [compact_report(r) for r in reports if r.get("version", version) == version]
        if current:
            feedback = json.dumps(current, separators=(",", ":"), allow_nan=False)
            note = f"Selected pixel measurements at turn {session.turn}: {feedback}"
            if stage == "plan":
                context.reference_stats = note
                context.comparison_stats = ""
            else:
                context.comparison_stats = note
