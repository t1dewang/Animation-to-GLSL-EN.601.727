"""V3 · v3_driver. Only public Session data enters a model request.

Count checked revisions rather than API turns. Request a native, ordered batch,
confirm each patch immediately, and never manufacture a call for a missing tool.
The separate submit step is mandatory. Its frame-zero compile check can reject
a bad final edit, so keep repair budget even if the model only emits single calls.
"""
import json
from statistics import fmean
from time import monotonic

from shader_tools import image_item, text_item
from .task_prompt import PROMPT
from .v3_common import arrange, code_hash, numeric_only, panels
from .refine_diagnostics import diagnose
from .tune_diagnostics import measure

VIEW, WRITE, EDIT, RENDER, READ, SUBMIT = (
    "view_reference", "write_shader", "edit_shader", "render_shader", "read_shader", "submit_shader"
)


def extra_pairs(n, fixed):
    used = set(fixed)
    ids = []
    for frac in (.28, .63, .94):
        i = min(range(n - 1), key=lambda j: (j in used or j+1 in used, abs(j-frac*(n-1))))
        ids.extend([i, i+1])
        used.update([i, i+1])
    return sorted(set(ids))


def restore_patch(current, best):
    """One exact contiguous replacement for the verified version, with unique context."""
    if best == current:
        return None
    start = 0
    while start < min(len(best), len(current)) and current[start] == best[start]:
        start += 1
    tail = 0
    while tail < min(len(best), len(current))-start and current[-1-tail] == best[-1-tail]:
        tail += 1
    while True:
        start, tail = max(start-24, 0), max(tail-24, 0)
        old, new = current[start:len(current)-tail], best[start:len(best)-tail]
        if old and current.count(old) == 1:
            return {"old_text": old, "new_text": new}
        if not start and not tail:
            raise ValueError("Cannot restore an empty candidate with a patch")


def confirmed_source(source, name, args, texts):
    """An acknowledgement confirms saving, not compilation or visual correctness."""
    if "Candidate saved." not in texts:
        raise ValueError("Missing save acknowledgement")
    if name == WRITE:
        new = args["source"]
    else:
        old = args["old_text"]
        if not old or source.count(old) != 1:
            raise ValueError("Patch and local version disagree")
        new = source.replace(old, args["new_text"], 1)
    return new.replace("\r\n", "\n").replace("\r", "\n")


def batch_request(action, ids, goal):
    order = [action, RENDER] + ([READ] if action == EDIT else [])
    prompt = (f"Return exactly {len(order)} native function calls in ONE response, in this order: "
              + " then ".join(order) + ". Emit the whole list now. Calls run sequentially. "
              f"The second call is render_shader(frame_ids={ids}, view='side_by_side'). "
              "It uses the just-saved shader. Do not wait for the save reply. ")
    if action == EDIT:
        prompt += ("The final call read_shader() confirms the saved text. "
                   "Use a minimal unique contiguous old_text and its replacement. No full-file rewrites. ")
    return order, prompt + goal


def drive(session, mode, *, sampler=None):
    """Run the shared V3 loop with the sampling policy supplied by the framework."""
    search = mode == "paramsearch"
    if mode not in ("refinemap", "paramsearch"):
        raise ValueError(mode)
    broad, fixed = arrange(session.sampling_description)
    extra = extra_pairs(broad[-1]+1, fixed)
    if sampler:
        broad, fixed, extra = sampler.overview, sampler.fixed, []
    base = PROMPT.format(sampling=session.sampling_description, timeline=session.timeline_description)
    flow = dict(version=3, mode=mode, overview=broad, panel=fixed, validation=extra,
                steps=[], observations=[])
    if sampler:
        flow.update(sampling="mixed", motion=sampler.motion)
    session.state.update(instructions=base, policy=flow)
    source, best_source, problem = "", "", ""
    best = None
    evidence, memory, overview = [], [], []
    revision, edit_turn, checked = -1, None, False
    target = fixed
    # Draft + 4 ranked edits for ParamSearch. RefineMap adds one final correction
    # after seeing held-out public pairs on edit 4. No unranked edit before restore.
    while not session.done:
        t, left = session.turn + 1, session.max_calls - session.turn
        detail = False
        goal = ""
        if left == 1 or (not problem and source and (
                (not search and revision >= 5) or
                (search and best and source == best_source and (revision >= 4 or left <= 3)))):
            phase, tools, prompt = "submit", [SUBMIT], "Use submit_shader alone now."
        elif search and best and source != best_source and (left <= 2 or (revision >= 4 and checked)):
            phase = "restore"
            patch = restore_patch(source, best_source)
            if len(patch["old_text"])+len(patch["new_text"]) < len(best_source):
                tools = [EDIT, READ]
                prompt = ("Call edit_shader with these exact arguments, then read_shader() in this "
                          "response to confirm. " + json.dumps(patch))
            else:
                tools = [WRITE]
                prompt = "Restore this exact verified source with write_shader once.\n" + best_source
        elif not source and t <= 2 and left >= 3:
            phase = "overview" if t == 1 else "motion"
            tools = [VIEW]
            requested = broad if t == 1 else (sampler.motion if sampler else fixed)
            prompt = f"Call view_reference once with frame_ids={requested}."
        elif source and not checked and not problem:
            phase, tools = "measure", [RENDER]
            prompt = f"Call render_shader once, view='side_by_side', frame_ids={target}."
        elif source and left <= 2 and not problem:
            phase, tools, prompt = "submit", [SUBMIT], "Use submit_shader alone now."
        else:
            detail = True
            if not source:
                phase = "draft"
                goal = ("Write a complete working shader using continuous time, preserving camera, "
                        "motion and geometry. Group tuning constants. Never embed reference images.")
            elif problem:
                phase, goal = "repair", "Fix the reported error locally. Preserve working logic."
            elif search:
                phase = "structure" if revision == 2 else "parameter"
                goal = ("Correct one systematic formula issue." if phase == "structure" else
                        "Tune one or two numeric constants based on the measured loss.")
            else:
                phase = "residual_edit"
                focus = ("layout, scale and depth", "motion speed and direction", "timing and phase",
                         "edges and color", "the largest remaining discrepancy on the extra pairs")
                goal = ("Use the spatial and temporal error maps and the original pair to correct "
                        + focus[min(revision, 4)] + ". Preserve matched regions.")
            upcoming = revision + 1 if phase != "repair" else revision
            if sampler:
                target = sampler.render_ids(upcoming)
                flow["validation"] = sampler.validation
            else:
                target = extra if not search and upcoming == 4 else fixed
            tools, prompt = batch_request(EDIT if source else WRITE, target, goal)
        if sampler and RENDER in tools:
            prompt += sampler.guidance(target, compact=not detail)
        parts = [text_item(prompt)]
        if detail:
            parts = [text_item(base)]
            if source:
                parts.append(text_item("Current code for literal edits:\n" + source))
            parts.extend(evidence)
            if memory:
                parts.append(text_item("\n".join(memory[-5:])))
            if problem:
                parts.append(text_item(problem[:2200]))
            parts.append(text_item("Return all requested calls together, in order."))
        step = dict(turn=t, phase=phase, tools=tools, calls=[], compact=not detail)
        if sampler and (VIEW in tools or RENDER in tools):
            step["requested_frames"] = requested if VIEW in tools else target
        flow["steps"].append(step)
        started = monotonic()
        _, calls = session.ask([{"role": "user", "content": parts}],
                               prompt if detail else "Execute the requested calls in order.", tools=tools)
        step["model_seconds"] = round(monotonic()-started, 3)
        if not calls:
            break
        started = monotonic()
        results = session.call_tools(calls)
        step["tool_seconds"] = round(monotonic()-started, 3)
        problem = ""
        observed = []
        changed = False
        for call, result in zip(calls, results, strict=True):
            name, output = call["name"], result["output"]
            texts = [i["text"] for i in output if i["type"] == "input_text"]
            errors = [s for s in texts if s.startswith("Tool error:")]
            rec = dict(tool=name, success=not errors)
            step["calls"].append(rec)
            if errors:
                problem = problem or errors[0]
                continue
            args = json.loads(call["arguments"])
            if name == VIEW:
                if sampler:
                    rec["frames"] = args["frame_ids"]
                    sampler.observe(rec["frames"], output, overview=phase == "overview")
                    if phase == "overview":
                        flow["motion"] = sampler.motion
                observed.extend(output)
            elif name in (WRITE, EDIT):
                old = source
                source = confirmed_source(old, name, args, texts)
                rec.update(saved=True, version=code_hash(source), numeric_only=numeric_only(old,source))
                if not changed and phase not in ("restore", "repair"):
                    revision += 1
                changed, checked, edit_turn = True, False, t
                if phase == "restore":
                    rec["restored"] = source == best_source
                    checked = rec["restored"]
                    if not checked:
                        problem = "Restored text did not match the verified version."
            elif name == READ:
                rec["readback_match"] = texts == [source]
                if not rec["readback_match"]:
                    if texts:
                        source = texts[0]
                    checked, problem = False, "Readback differs. Inspect current source before editing."
            elif name == RENDER:
                ids = args["frame_ids"]
                valid = sampler.accepts(ids, target) if sampler else 1 <= len(ids) <= 6 and sorted(ids) == target
                pairs = panels(result,args) if valid else {}
                if not pairs or len(pairs) != len(ids):
                    if sampler:
                        rec.update(frames=ids, accepted=False)
                    checked = False
                    continue
                checked = True
                rec.update(version=code_hash(source), same_turn=changed)
                observed = list(output)
                if sampler:
                    rec.update(frames=sorted(pairs), accepted=True)
                    atlas, feedback, stats = sampler.feedback(pairs, search)
                if search:
                    if not sampler:
                        feedback, stats = measure(pairs)
                    comparable = (stats["ids"] == fixed and
                                  (not best or best["reference_sha256"] == stats["reference_sha256"]))
                    if comparable and (not best or stats["loss"] < best["loss"]):
                        best_source = source
                        best = dict(hash=code_hash(source), edit_turn=edit_turn, loss=stats["loss"],
                                    reference_sha256=stats["reference_sha256"])
                        flow["best"] = best
                    if comparable:
                        memory.append(f"T{t} loss {stats['loss']:.6f}, best {best['loss']:.6f}.")
                else:
                    if not sampler:
                        atlas, feedback, stats = diagnose(pairs)
                    observed.append(image_item(atlas))
                    if sampler:
                        memory.append(f"T{t} fixed RGB MAE {stats['spatial_mae']:.5f}.")
                    else:
                        memory.append(f"T{t} {'extra' if target==extra else 'fixed'} RGB MAE "
                                      f"{fmean(s['rgb_mae'] for s in stats['spatial']):.5f}.")
                observed.append(text_item(feedback))
                flow["observations"].append(dict(turn=t,edit_turn=edit_turn,version=code_hash(source),
                                                  frames=sorted(pairs),stats=stats))
        if phase == "overview":
            overview = observed
        if observed:
            evidence = overview + observed if phase == "motion" else observed
        step.update(revision=revision, confirmed=changed, checked=checked, success=not problem)
        if source:
            flow["last_version"] = code_hash(source)
        if best:
            flow["final_matches_best"] = source == best_source
