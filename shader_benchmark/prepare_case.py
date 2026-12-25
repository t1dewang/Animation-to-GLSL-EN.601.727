"""Build a new benchmark case from a single-pass GLSL reference."""
import argparse
import csv
import json
import re
import tempfile
from fractions import Fraction
from pathlib import Path

import numpy as np

from rendering import iter_render
from sampling import DEFAULT_CONFIG, after_clip_times, default_duration, hidden_times, public_times


GLSL_NUMBER = r"(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?[fF]?"
GLSL_NAME = r"[A-Za-z_]\w*"


def glsl_duration(source):
    """Recognize an explicit repeating scene clock in mainImage, conservatively.

    Returns (seconds, clock statement), or None.
    """
    code = re.sub(r"//[^\n]*|/\*.*?\*/", " ", source, flags=re.S)
    if len(re.findall(r"\biTime\b", code)) != 1 or re.search(r"\b(?:iFrame|iDate|iChannelTime)\b", code):
        return None

    # A clock or constant in an optional preprocessor branch is insufficient evidence.
    lines = []
    depth = 0
    for line in code.splitlines():
        if re.match(r"\s*#\s*if(?:def|ndef)?\b", line):
            depth += 1
        elif re.match(r"\s*#\s*endif\b", line):
            depth -= 1
        elif depth == 0:
            lines.append(line)
    unconditional = "\n".join(lines)
    entry = re.search(r"\bvoid\s+mainImage\s*\([^()]*\)\s*\{", unconditional)
    if not entry:
        return None
    body = unconditional[entry.end():]
    depth = 1
    for brace in re.finditer(r"[{}]", body):
        depth += 1 if brace[0] == "{" else -1
        if depth == 0:
            body = body[:brace.start()]
            break

    # A clock capped by min or clamp holds its last value.
    bound_arg = rf"\s*({GLSL_NUMBER}|{GLSL_NAME})\s*"
    calls = (
        rf"mod\s*\(\s*iTime\s*,{bound_arg}\)",
        rf"fract\s*\(\s*iTime\s*/{bound_arg}\)",
    )
    for call in calls:
        clock = re.search(rf"\b({GLSL_NAME})\s*=\s*{call}\s*;", body)
        if clock:
            break
    else:
        return None
    if not re.search(rf"\b{clock[1]}\b", body[clock.end():]):
        return None
    bound = clock[2]
    if not re.fullmatch(GLSL_NUMBER, bound):
        # Support numeric object-like macros and scalar constants, not expressions.
        macro = rf"^[ \t]*#[ \t]*define[ \t]+{bound}[ \t]+\(?[ \t]*({GLSL_NUMBER})[ \t]*\)?[ \t]*$"
        const = rf"\bconst\s+float\s+{bound}\s*=\s*\(?\s*({GLSL_NUMBER})\s*\)?\s*;"
        values = re.findall(macro, unconditional, flags=re.M) + re.findall(const, unconditional)
        if len(values) != 1 or re.search(rf"^\s*#\s*undef\s+{bound}\b", code, flags=re.M):
            return None
        if len(re.findall(rf"\bfloat\s+{bound}\b", code)) > 1:
            return None  # A local declaration could shadow the resolved constant.
        bound = values[0]
    seconds = Fraction(bound.rstrip("fF"))
    return (seconds, " ".join(clock[0].split()).rstrip(";")) if seconds > 0 else None


def positive_seconds(value):
    try:
        seconds = Fraction(value)
    except (ValueError, ZeroDivisionError):
        raise argparse.ArgumentTypeError("Expected seconds as a number or fraction.") from None
    if seconds <= 0:
        raise argparse.ArgumentTypeError("Seconds must be positive.")
    return seconds


def resolve_timeline(reference, source, duration, timeline, config_path):
    """Choose 'loop' (restarts every period) or 'open' and the clip length.

    Command-line values win, then explicit values of a re-exported case, then the GLSL clock.
    """
    previous_rules = reference.with_name("evaluation.json")
    attribution = {}
    if reference.name == "reference.glsl" and previous_rules.is_file():
        previous = json.loads(previous_rules.read_text())
        if "source" in previous:
            attribution["source"] = previous["source"]
        if (duration is None and "duration_seconds" in previous
                and previous.get("duration_source") in ("declared_loop", "declared_duration")):
            duration = Fraction(str(previous["duration_seconds"]))
        if timeline is None and previous.get("timeline_source") == "declared":
            timeline = previous["timeline"]

    clock = glsl_duration(source)
    timeline_source = "declared" if timeline else "glsl"
    timeline = timeline or ("loop" if clock else "open")
    if duration is not None:
        duration_source = "declared_duration"
    elif timeline == "loop":
        if not clock:
            raise ValueError("No repeating clock detected in the GLSL. Pass --duration-seconds with --timeline loop.")
        duration, duration_source = clock[0], "glsl"
    else:
        settings = json.loads(config_path.read_text())
        if (isinstance(settings, dict) and "default_duration_seconds" not in settings
                and config_path.resolve() != DEFAULT_CONFIG):
            settings = json.loads(DEFAULT_CONFIG.read_text())
        duration, duration_source = default_duration(settings), "default"

    if timeline_source == "declared":
        reason = "declared"
    else:
        reason = f"detected from: {clock[1]}" if clock else "no repeating clock detected"
    print(f"Timeline: {timeline}, {float(duration):g} s clip ({reason}; duration from {duration_source})")
    rules = {"timeline": timeline, "timeline_source": timeline_source,
             "duration_seconds": str(duration), "duration_source": duration_source}
    return duration, attribution, rules


def check_loop(source, duration):
    """Check the reference at the start and at three points across successive cycles."""
    offsets = [float(duration) * f for f in (0, 0.13, 0.37, 0.71)]
    times = offsets + [float(duration) + t for t in offsets]
    images = [np.asarray(image, dtype=np.int16) for image in iter_render(source, times)]
    for i, t in enumerate(offsets):
        if np.abs(images[i] - images[i + len(offsets)]).mean() >= 1.0:
            raise ValueError(f"Loop check failed at {t:g}s and {float(duration) + t:g}s. "
                             "Check --duration-seconds or use --timeline open.")
    print("Loop check: the sampled reference frames repeat after one cycle.")


def prepare_case(reference, destination, duration=None, config_path=DEFAULT_CONFIG, timeline=None):
    if destination.exists():
        raise ValueError(f"Case already exists: {destination}")
    source = reference.read_text()
    duration, attribution, timeline_rules = resolve_timeline(
        reference, source, duration, timeline, config_path)
    if timeline_rules["timeline"] == "loop":
        check_loop(source, duration)
    times = public_times(duration)
    scoring = {"hidden_seconds": [str(t) for t in hidden_times(duration)]}
    if timeline_rules["timeline"] == "open":
        scoring["after_clip_seconds"] = [str(t) for t in after_clip_times(duration)]
    rules = {**attribution, **timeline_rules, "rgb_ssim": scoring}

    destination.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=destination.parent) as scratch:
        case = Path(scratch) / "case"
        private = case / "private"
        public = case / "public"
        frames = public / "frames"
        private.mkdir(parents=True)
        frames.mkdir(parents=True)
        (private / "reference.glsl").write_text(source)
        (private / "evaluation.json").write_text(json.dumps(rules, indent=2) + "\n")
        (public / "clip.json").write_text(json.dumps({"duration_seconds": str(duration),
                                                     "timeline": timeline_rules["timeline"]}) + "\n")
        with (public / "timestamps.csv").open("w", newline="") as stream:
            writer = csv.writer(stream)
            writer.writerow(["frame_index", "time_seconds", "time_fraction_seconds", "filename"])
            images = iter_render(source, [float(t) for t in times])
            for i, (t, image) in enumerate(zip(times, images, strict=True)):
                filename = f"frame_{i:03d}.png"
                image.save(frames / filename)
                writer.writerow([i, f"{float(t):.9f}", str(t), filename])
        case.rename(destination)
    hidden = sum(len(values) for values in scoring.values())
    print(f"{destination}: {len(times)} public frames, {hidden} hidden frames")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("reference", type=Path, help="Shadertoy Image GLSL source.")
    parser.add_argument("destination", type=Path, help="New case directory.")
    parser.add_argument("--config", type=Path, default=DEFAULT_CONFIG,
                        help="JSON with the fallback clip duration (default: configs/baseline/shader_001.json).")
    parser.add_argument("--duration-seconds", "--loop-seconds", "--observation-seconds",
                        type=positive_seconds, metavar="SECONDS",
                        help="Override clip duration (otherwise: case setting, GLSL scene clock, or JSON default).")
    parser.add_argument("--timeline", choices=("open", "loop"),
                        help="Override detection: open continues past the clip, loop restarts every period.")
    args = parser.parse_args()
    try:
        prepare_case(args.reference, args.destination, args.duration_seconds, args.config, args.timeline)
    except (ValueError, OSError) as exc:
        parser.exit(1, f"{exc}\n")
