"""Score a submitted shader using a case's private reference and evaluation rules."""
import argparse
import csv
import hashlib
import json
from fractions import Fraction
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from skimage.metrics import structural_similarity

from raft_ofe import RaftOFE, UPDATES, WEIGHTS
from rendering import SIZE, render
from sampling import RENDER_FPS, after_clip_times, hidden_times, public_times

# Motion is measured between each scoring time and one render frame later.
FLOW_STEP = Fraction(1, RENDER_FPS)


def validated_times(private_dir, rules):
    """Return (in-clip times, after-clip times) after checking them against the schedule."""
    if rules.get("timeline") not in ("open", "loop"):
        raise ValueError("timeline must be 'open' or 'loop'.")
    duration = Fraction(str(rules["duration_seconds"]))
    scoring = rules["rgb_ssim"]
    times = [Fraction(str(value)) for value in scoring["hidden_seconds"]]
    after = [Fraction(str(value)) for value in scoring.get("after_clip_seconds", [])]
    expected_after = after_clip_times(duration) if rules["timeline"] == "open" else []
    if times != hidden_times(duration) or after != expected_after:
        raise ValueError("Hidden timestamps do not match the evaluation schedule.")
    manifest = private_dir.parent / "public" / "timestamps.csv"
    with manifest.open(newline="", encoding="utf-8") as stream:
        public = [Fraction(row["time_fraction_seconds"]) for row in csv.DictReader(stream)]
    if public != public_times(duration) or set(public).intersection(times):
        raise ValueError("Public timestamps do not match the input schedule or overlap scoring.")
    return times, after


def rgb_ssim(reference, candidate):
    return float(structural_similarity(reference, candidate, channel_axis=-1, data_range=1.0))


def frame_scores(reference, candidate, times, ofe):
    frames = []
    for exact in times:
        t, later = float(exact), float(exact + FLOW_STEP)
        score = rgb_ssim(np.asarray(reference[t], dtype=np.float32) / 255,
                         np.asarray(candidate[t], dtype=np.float32) / 255)
        error = ofe(reference, candidate, t, later)
        frames.append({"time_fraction_seconds": str(exact), "time_seconds": t,
                       "rgb_ssim": score, "raft_ofe": error})
    count = len(frames)
    return (frames, sum(frame["rgb_ssim"] for frame in frames) / count,
            sum(frame["raft_ofe"] for frame in frames) / count)


def save_comparison(path, reference, candidate, times):
    width, height = SIZE
    preview = Image.new("RGB", (len(times) * width, 2 * (height + 24)), "white")
    draw = ImageDraw.Draw(preview)
    for row, (label, frames) in enumerate([("Reference", reference), ("Candidate", candidate)]):
        y = row * (height + 24)
        for col, t in enumerate(times):
            draw.text((col * width + 8, y + 4), f"{label} | {t:g} s", fill="black")
            preview.paste(frames[t], (col * width, y + 24))
    preview.save(path)


def evaluate(private_dir, candidate_path, output, ofe=None):
    rules = json.loads((private_dir / "evaluation.json").read_text())
    exact_times, exact_after = validated_times(private_dir, rules)
    preview_times = [float(t) for t in exact_times]
    after_times = [float(t) for t in exact_after]
    times = preview_times + after_times + [float(t + FLOW_STEP) for t in exact_times + exact_after]
    reference = (private_dir / "reference.glsl").read_bytes()
    candidate = candidate_path.read_bytes()
    ref = dict(zip(times, render(reference.decode(), times), strict=True))
    gen = dict(zip(times, render(candidate.decode(), times), strict=True))
    if ofe is None:
        ofe = RaftOFE()
    frames, mean, error = frame_scores(ref, gen, exact_times, ofe)
    result = {"timeline": rules["timeline"],
              "duration_seconds": rules["duration_seconds"], "duration_source": rules["duration_source"],
              "optical_flow": {"model": "raft_large", "weights": WEIGHTS.name, "updates": UPDATES,
                               "step_seconds": str(FLOW_STEP), "units": "px", "resolution": list(SIZE)},
              "frames": frames, "mean_ssim": mean, "mean_raft_ofe": error}
    if exact_after:
        (result["after_clip_frames"], result["after_clip_mean_ssim"],
         result["after_clip_mean_raft_ofe"]) = frame_scores(ref, gen, exact_after, ofe)

    # Only official submissions in the matching case can be imported as archived scores.
    case = private_dir.resolve().parent
    project = case.parent.parent
    shader = candidate_path.resolve()
    if (shader.name == "submitted.glsl" and case.parent.name == "cases"
            and shader.parent.parent == project / "runs" / case.name):
        result.update(run_dir=shader.parent.relative_to(project).as_posix(),
                      submitted_sha256=hashlib.sha256(candidate).hexdigest(),
                      reference_sha256=hashlib.sha256(reference).hexdigest())

    output.mkdir(parents=True, exist_ok=True)
    save_comparison(output / "comparison.png", ref, gen, preview_times)
    if after_times:
        save_comparison(output / "comparison_after_clip.png", ref, gen, after_times)
    (output / "scores.json").write_text(json.dumps(result, indent=2) + "\n")
    return result


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("private_dir", type=Path)
    parser.add_argument("candidate", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    print(json.dumps(evaluate(args.private_dir, args.candidate, args.output), indent=2))
