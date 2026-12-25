"""Audit the batch protocol offline using only run.json and trace.jsonl in the supplied directory.

Count versions by source SHA-256, excluding the empty template. A validated version must
also render or submit successfully. Different versions can look identical. Count returned
candidate images separately from the internal submission render. Count distinct public frame
indices, including side-by-side references. The motion review checks recorded public checkpoints.
It cannot reconstruct pixel differences or evaluate held-out frames from the logs.
"""
import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path

# Match shader_tools.STARTER without importing the renderer or its dependencies.
STARTER = "void mainImage(out vec4 fragColor, in vec2 fragCoord) {\n    // Implement the image here.\n}\n"
TOOLS = ("view_reference", "read_shader", "write_shader", "edit_shader", "render_shader", "submit_shader")
STATUSES = ("ok", "error", "skipped", "rejected")


def require(condition, message):
    if not condition:
        raise ValueError(message)


def digest(source):
    return hashlib.sha256(source.encode()).hexdigest()


def check_review(review, submitted, counts, observations, rendered, turn_hashes):
    """Count measured regressions separately from ties and precautionary rejections."""
    require(review.get("submitted_sha256") == submitted, "Submission hash mismatch.")
    require(review["reference_ids"] == sorted(observations), "Public frame indices do not match.")
    require(review["rendered_frames"] == counts["render_frames"], "Candidate render count mismatch.")
    require(review["same_turn_tested"] == counts["new_version_side_by_side_turns"], "Same-turn verification count mismatch.")
    require(review["unchanged_writes"] == counts["unchanged_writes"], "Unchanged write count mismatch.")
    require(review["invalid_images"] == counts["invalid_image_batches"], "Rejected image batch count mismatch.")
    best = None
    seen = set()
    decisions = Counter()
    regressions = 0
    for item in review["checkpoints"]:
        key, turn, decision = item["source_sha256"], item["turn"], item["decision"]
        frames = rendered.get(key, {})
        require(key not in seen and frames and all(i in frames and frames[i] <= turn for i in review["panel"]),
                "Checkpoint lacks a matching public render.")
        require(item["previous_sha256"] == best and
                (decision == "initial" if best is None else decision in ("improved", "kept_previous")),
                "Version order at checkpoint does not match.")
        seen.add(key)
        decisions[decision] += 1
        if decision != "kept_previous":
            best = key
        elif set(item.get("reasons", [])) & {"rgb_mae", "delta_mae", "ssim", "fresh pair delta_mae"}:
            regressions += 1
    require(best == review.get("best_sha256") and decisions["improved"] == review["promotions"],
            "Public promotion records do not match.")
    if submitted:
        require(review["submitted_incumbent"] is (submitted == best), "The submission record disagrees with the retained draft.")
    restores = review["restores"]
    for row in restores:
        turn = row["turn"]
        prior = [c["source_sha256"] for c in review["checkpoints"]
                 if c["turn"] < turn and c["decision"] != "kept_previous"]
        require(prior and row["matched"] is (turn_hashes.get(turn) == prior[-1]), "Restore record mismatch.")
    return dict(same_turn_tested=review["same_turn_tested"], checkpoints=len(seen),
                promotions=decisions["improved"], kept_previous=decisions["kept_previous"],
                regressions=regressions, restore_attempts=len(restores),
                restore_matches=sum(r["matched"] for r in restores),
                submitted_incumbent=review.get("submitted_incumbent"))


def audit(run):
    run = Path(run)
    state, trace = run / "run.json", run / "trace.jsonl"
    for path in (state, trace):
        require(not path.is_symlink() and path.is_file(), f"Expected a regular file named {path.name}.")
    info = json.loads(state.read_text(encoding="utf-8"))
    require(info.get("max_tool_calls_per_turn") == 3 and info.get("max_frames_per_call") == 100,
            "Expected the batch protocol with at most three tools per turn and 100 frames per call.")
    review = info.get("motion_review")
    observations, rendered_at, turn_hashes = set(), {}, {}
    counts = Counter(dict.fromkeys((
        "turns", "tool_calls_executed", "input_tokens", "output_tokens",
        "reference_only_turns", "render_only_turns", "changed_turns",
        "change_then_render_attempt_turns", "change_then_render_ok_turns",
        "new_version_render_ok_turns", "new_version_side_by_side_turns", "invalid_image_batches",
        "unchanged_writes", "restorations", "reference_frames", "render_frames_requested",
        "render_frames", "submit_frames", "invalid_arguments",
    ), 0))
    tools = {name: Counter(dict.fromkeys(STATUSES, 0)) for name in TOOLS}
    references, versions, validated, models = set(), set(), set(), set()
    source = STARTER
    with trace.open(encoding="utf-8") as stream:
        for turn, line in enumerate(stream, 1):
            event = json.loads(line)
            calls = event.get("tool_calls")
            require(isinstance(calls, list) and not ({"name", "arguments", "tool_text"} & event.keys()),
                    "Detected a legacy or mixed protocol.")
            require(event["turn"] == turn and not counts["submit_frames"], "Turns are out of sequence or calls continued after submission.")
            counts["turns"] += 1
            for field in ("input_tokens", "output_tokens"):
                counts[field] += event["usage"].get(field, 0)
            if event.get("model"):
                models.add(event["model"])
            names = {c["name"] for c in calls}
            if review is not None and calls:
                actions = review["turns"][turn-1]["actions"]
                require([(a["name"], a["status"]) for a in actions] ==
                        [(c["name"], c["status"]) for c in calls], "Recorded actions differ from the trace.")
            rejected = any(c["status"] == "rejected" for c in calls)
            if rejected or len(calls) > 3 or ("submit_shader" in names and len(calls) != 1):
                require(all(c["status"] == "rejected" for c in calls), "Invalid batch or partial batch rejection.")
            changed = tried = rendered = failed = False
            new_keys = set()
            new_render = new_compare = False
            for index, call in enumerate(calls):
                name, status = call["name"], call["status"]
                require(name in tools and status in STATUSES, "Invalid tool name or status.")
                tools[name][status] += 1
                if rejected:
                    continue
                require((status == "skipped") == (failed and name != "view_reference"), "Tools were skipped out of order.")
                if status == "skipped":
                    continue
                failed |= status == "error" and name != "view_reference"
                try:
                    args = json.loads(call["arguments"])
                except (TypeError, ValueError):
                    # The runner increments tool_calls_executed only after parsing JSON.
                    require(status == "error", "Cannot parse the arguments of a successful call.")
                    counts["invalid_arguments"] += 1
                    continue
                counts["tool_calls_executed"] += 1
                if name == "render_shader":
                    tried |= changed
                    if isinstance(args, dict) and isinstance(args.get("frame_ids"), list):
                        counts["render_frames_requested"] += len(args["frame_ids"])
                if status == "error":
                    continue
                if name in ("write_shader", "edit_shader"):
                    if name == "write_shader":
                        new = args["source"]
                    else:
                        old = args["old_text"]
                        # read_text() normalizes line endings only when loading text for editing.
                        text = source.replace("\r\n", "\n").replace("\r", "\n")
                        require(old and text.count(old) == 1, "Cannot replay an edit recorded as successful.")
                        new = text.replace(old, args["new_text"], 1)
                    if new == source:
                        counts["unchanged_writes"] += 1
                    else:
                        source, changed = new, True
                        counts["restorations"] += digest(source) in versions or source == STARTER
                        if source != STARTER and source.strip():
                            key = digest(source)
                            if key not in versions:
                                new_keys.add(key)
                            versions.add(key)
                if name in ("render_shader", "view_reference"):
                    ids = args["frame_ids"]
                    require(isinstance(ids, list) and 1 <= len(ids) <= 100 and
                            all(type(i) is int and i >= 0 for i in ids), "Invalid frame count or index.")
                    require(type(call["images_returned"]) is int and len(ids) == call["images_returned"],
                            "Returned image count mismatch.")
                    view = "reference" if name == "view_reference" else args["view"]
                    if name == "render_shader":
                        require(view in ("candidate", "side_by_side"), "Invalid render view.")
                        rendered |= changed
                        counts["render_frames"] += len(ids)
                        new_render |= digest(source) in new_keys
                    if view != "candidate":
                        references.update(ids)
                        counts["reference_frames"] += len(ids)
                        if review is not None and not actions[index]["accepted_images"]:
                            counts["invalid_image_batches"] += 1
                        else:
                            observations.update(ids)
                            if name == "render_shader":
                                key = digest(source)
                                new_compare |= key in new_keys
                                frames = rendered_at.setdefault(key, {})
                                for i in ids:
                                    frames.setdefault(i, turn)
                if name in ("render_shader", "submit_shader"):
                    if source != STARTER and source.strip():
                        validated.add(digest(source))
                    if name == "submit_shader":
                        require(source != STARTER and source.strip(), "Submitted the empty template.")
                        counts["submit_frames"] += 1
            turn_hashes[turn] = digest(source)
            counts["new_version_render_ok_turns"] += new_render
            counts["new_version_side_by_side_turns"] += new_compare
            counts["reference_only_turns"] += names == {"view_reference"} and not rejected
            counts["render_only_turns"] += names == {"render_shader"} and not rejected
            counts["changed_turns"] += changed
            counts["change_then_render_attempt_turns"] += tried
            counts["change_then_render_ok_turns"] += rendered

    for field in ("input_tokens", "output_tokens", "tool_calls_executed"):
        require(counts[field] == info[field], f"{field} differs from run.json.")
    missing = info["requests_attempted"] - counts["turns"]
    require(missing == 0 or (missing == 1 and info["status"] in ("running", "error", "interrupted")),
            "requests_attempted does not match the number of turns.")
    require(info["requests_attempted"] <= info["max_calls"], "Request budget exceeded.")
    require(bool(counts["submit_frames"]) == (info["status"] == "submitted"), "Submission status mismatch.")
    totals = sum(tools.values(), Counter())
    extra = {}
    if review is not None:
        require(review["distinct_changes"] == len(versions), "Distinct revision count mismatch.")
        extra["motion_review"] = check_review(review, digest(source) if counts["submit_frames"] else None,
                                             counts, observations, rendered_at, turn_hashes)
    return {**{k: info[k] for k in ("case", "framework", "model", "reasoning_effort", "status", "requests_attempted")},
            "response_models": sorted(models), "untraced_requests": missing, **counts,
            "tool_calls": {s: totals[s] for s in STATUSES}, "by_tool": tools,
            "distinct_versions": len(versions), "validated_versions": len(validated),
            "distinct_references": len(references), "reference_ids": sorted(references), **extra}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("runs", type=Path, nargs="+", metavar="RUN_DIR")
    try:
        print(json.dumps([audit(path) for path in parser.parse_args().runs], indent=2, ensure_ascii=False))
    except (OSError, ValueError, KeyError, TypeError, AttributeError, IndexError) as exc:
        parser.error(str(exc))
