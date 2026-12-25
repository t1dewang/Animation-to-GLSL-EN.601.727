"""Summarize local runs by condition or recompute published series means from frame scores."""
import argparse
import hashlib
import json
from collections import defaultdict
from math import isclose
from pathlib import Path
from statistics import mean, stdev

PROJECT = Path(__file__).resolve().parent.parent
METRICS = {
    "mean_ssim": "RGB SSIM ↑",
    "mean_raft_ofe": "RAFT-OFE (px) ↓",
    "after_clip_mean_ssim": "after-clip RGB SSIM ↑",
    "after_clip_mean_raft_ofe": "after-clip RAFT-OFE (px) ↓",
}
KEYS = ("case", "framework", "model", "reasoning_effort", "max_calls",
        "max_frames_per_call", "max_tool_calls_per_turn")


def headline(scores):
    return {key: scores[key] for key in METRICS if key in scores}


def score_files(project):
    """Validate local re-evaluations before joining them to their original runs."""
    seen = set()
    for path in sorted(project.glob("reports/*/scores/*.json")):
        data = json.loads(path.read_text())
        parts = Path(data.get("run_dir", "")).parts
        if len(parts) != 3 or parts[0] != "runs" or ".." in parts:
            raise ValueError(f"Expected runs/<case>/<id> in {path}. Score the original submitted.glsl.")
        run = project.joinpath(*parts)
        if not (run / "run.json").is_file():
            continue
        if run in seen:
            raise ValueError(f"Multiple re-evaluations for {run}.")
        seen.add(run)
        reference = project / "cases" / parts[1] / "private/reference.glsl"
        submitted = run / "submitted.glsl"
        for source, field in [(reference, "reference_sha256"), (submitted, "submitted_sha256")]:
            if not data.get(field):
                raise ValueError(f"Missing {field} in {path}.")
            if hashlib.sha256(source.read_bytes()).hexdigest() != data[field]:
                raise ValueError(f"Stale scores in {path}: {source} changed.")
        yield path, run, data


METHODS = ("baseline", "modular_reconstruction", "motion", "baseline_motion",
           "refinemap", "paramsearch")
CASES = tuple(f"shader_{n:03d}" for n in range(1, 9))


def case_result(project, method, case):
    """Verify a single archived run. Loss on public frames is separate from held-out scores."""
    folder = project / "results" / method / case
    path = folder / "scores.json"
    data = json.loads(path.read_text(encoding="utf-8"))
    tokens = json.loads((folder / "tokens.json").read_text(encoding="utf-8"))
    total = tokens["input_tokens"] + tokens["output_tokens"]
    if total != tokens["total_tokens"]:
        raise ValueError(f"Token counts disagree in {folder}.")
    if (data["case"], data["method"]) != (case, method):
        raise ValueError(f"Wrong method or case in {path}.")
    reference = project / "cases" / case / "private/reference.glsl"
    if hashlib.sha256(reference.read_bytes()).hexdigest() != data["reference_sha256"]:
        raise ValueError(f"Reference shader changed for {path}.")
    shader = folder / "submitted.glsl"
    if data["status"] == "budget_exhausted":
        # The last validation render for ED-209 timed out. Its draft has no official OFE.
        if ((method, case) != ("baseline_motion", "shader_008") or shader.exists()
                or data["submitted_sha256"] is not None or data["mean_ssim"] != 0
                or data["mean_raft_ofe"] is not None or data.get("frames")):
            raise ValueError(f"Invalid missing submission in {path}.")
        return {"mean_ssim": 0.0}, total
    if data["status"] != "submitted" or data["timeline"] not in ("open", "loop"):
        raise ValueError(f"Invalid submission or timeline in {path}.")
    if hashlib.sha256(shader.read_bytes()).hexdigest() != data["submitted_sha256"]:
        raise ValueError(f"Submitted shader changed for {path}.")
    scores = {}
    for prefix in (("", "after_clip_") if data["timeline"] == "open" else ("",)):
        frames = data[prefix + "frames"]
        if len(frames) != 5:
            raise ValueError(f"Expected five {prefix}frames in {path}.")
        for metric, field in (("mean_ssim", "rgb_ssim"), ("mean_raft_ofe", "raft_ofe")):
            key = prefix + metric
            scores[key] = mean(frame[field] for frame in frames)
            if not isclose(scores[key], data[key], abs_tol=1e-12):
                raise ValueError(f"Frame scores disagree with {key} in {path}.")
    return scores, total


def report_means(project=PROJECT):
    """Reproduce Table 2 offline, averaging frames within each case before averaging cases."""
    for method in METHODS:
        results = [case_result(project, method, case) for case in CASES]
        tokens = sum(total for _, total in results)
        print(f"{method} | {tokens:,} tokens ({tokens / 1e6:.2f}M)")
        for key, label in METRICS.items():
            values = [scores[key] for scores, _ in results if key in scores]
            if values:
                print(f"  {label:<28} {mean(values):.4f} (n={len(values)})")



def spread(values):
    if not values:
        return "-"
    return f"{mean(values):.4f}" + (f" ±{stdev(values):.4f}" if len(values) > 1 else "")


def main(runs=PROJECT / "runs"):
    groups = defaultdict(list)
    rescored = {run: headline(data) for _, run, data in score_files(runs.parent)}
    skipped = 0
    for path in sorted(runs.glob("*/*/run.json")):
        state = json.loads(path.read_text())
        if path.parent in rescored and state["status"] == "submitted":
            state["score"] = rescored[path.parent]
        if state["status"] == "submitted" and "mean_raft_ofe" not in state.get("score", {}):
            print(f"Missing RAFT-OFE, skipped: {path.parent}")
            skipped += 1
            continue
        if "score" in state:
            # Runs before this field was recorded used the original six-frame limit.
            state.setdefault("max_frames_per_call", 6)
            state.setdefault("max_tool_calls_per_turn", 1)
            groups[tuple(state.get(key) for key in KEYS)].append(state)
        else:
            skipped += 1
    for key, states in sorted(groups.items(), key=str):
        submitted = sum(state["status"] == "submitted" for state in states)
        print(" | ".join(f"{name}={value}" for name, value in zip(KEYS, key)))
        print(f"  runs {len(states)} | submitted {submitted}/{len(states)}")
        for metric, label in METRICS.items():
            values = [s["score"][metric] for s in states if s["score"].get(metric) is not None]
            if values:
                print(f"  {label:<28} {spread(values)}")
    if not groups:
        print("No scored runs yet. Use --reports to summarize published scores.")
    if skipped:
        print(f"Not counted: {skipped} run(s) without a usable score.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--reports", action="store_true", help="Verify shaders and recompute Table 2 from results/.")
    if parser.parse_args().reports:
        report_means()
    else:
        main()
