"""Local translation checks from public side-by-side images only.

Regional velocities are diagnostics. A spatial match cannot identify the
GLSL site that caused it; only the existing full-frame AST path proposes edits.
"""
from fractions import Fraction

import numpy as np
from skimage.feature import match_template

from ._motion_hints import rate_ratio, suggest


def _locate(a, b, center, half, radius):
    """Integer displacement of a textured patch, without wraparound."""
    y, x = center
    patch = a[y-half:y+half+1, x-half:x+half+1]
    if patch.std() < 3:
        return None
    top, left = max(0, y-radius-half), max(0, x-radius-half)
    window = b[top:y+radius+half+1, left:x+radius+half+1]
    scores = match_template(window, patch)
    i, j = np.unravel_index(scores.argmax(), scores.shape)
    peak = scores[i, j]
    dy, dx = int(i+top+half-y), int(j+left+half-x)
    # Reject clipped searches, stationary matches and competing periodic peaks.
    if (not 0 < i < scores.shape[0]-1 or not 0 < j < scores.shape[1]-1
            or peak < .90 or peak-scores[y-top-half, x-left-half] < .04):
        return None
    scores[max(0, i-2):i+3, max(0, j-2):j+3] = -1
    if peak - scores.max() < .08:
        return None
    return dx, dy


def _match(a, b):
    """Center the patch on visible change, then require a reciprocal match."""
    if np.array_equal(a, b):
        return (0, 0), None
    h, w = a.shape[:2]
    if min(h, w) < 20:
        return None, None
    changed = np.abs(a.astype(np.int16)-b).max(axis=-1) >= 4
    ys, xs = np.nonzero(changed)
    if len(xs) < 16:
        return None, None
    half = min(24, min(h, w)//4)
    radius = min(64, max(h, w)//2)
    cy, cx = int(ys.mean()), int(xs.mean())
    y = min(max(half, cy), h-half-1)
    x = min(max(half, cx), w-half-1)
    # Estimate displacement on luminance. Flat or chroma-only signals may abstain.
    aa, bb = (im @ np.array([.299, .587, .114], dtype=np.float32) for im in (a, b))
    fwd = _locate(aa, bb, (y, x), half, radius)
    if fwd is None:
        return None, None
    dx, dy = fwd
    if _locate(bb, aa, (y+dy, x+dx), half, radius) != (-dx, -dy):
        return None, None
    return fwd, (cx, cy)


def _stable(shifts):
    if len(shifts) < 2 or None in shifts:
        return None
    mean = np.mean(shifts, axis=0)
    spread = np.linalg.norm(np.asarray(shifts)-mean, axis=1).max()
    if spread > .2*np.linalg.norm(mean):
        return None
    return mean


def _region(ref, got, indices, dt):
    pairs = [[_match(batch[i], batch[i+1]) for i in indices] for batch in (ref, got)]
    ref_move, got_move = (_stable([v for v, _ in seq]) for seq in pairs)
    if all(v == (0, 0) for seq in pairs for v, _ in seq):
        return None
    ratio = None
    if ref_move is None or got_move is None:
        status = "uncertain"
    elif not np.any(got_move):
        status = "candidate_static"
    elif not np.any(ref_move):
        status = "reference_static"
    elif any(np.linalg.norm(np.subtract(a, b)) > .25*min(ref.shape[1:3])
             for (_, a), (_, b) in zip(*pairs)):
        status = "unmatched_locations"
    else:
        scale = float((ref_move @ got_move) / (got_move @ got_move))
        # The same projection tolerance as the full-frame analysis. Verify
        # the common scale on EVERY short pair, not just the average motion.
        if any(np.linalg.norm(np.subtract(a, np.multiply(scale, b))) > .25*np.linalg.norm(a)
               for (a, _), (b, _) in zip(*pairs)):
            status = "inconsistent_vectors"
        else:
            status, ratio = "parallel" if scale > 0 else "opposite", scale

    def speed(move):
        return None if move is None else (move/dt).tolist()

    return dict(status=status, reference_px_s=speed(ref_move), candidate_px_s=speed(got_move),
                image_rate_ratio=ratio, pairs=len(indices))


def _describe(cell):
    def vector(v):
        return "?" if v is None else f"({v[0]:.3g},{v[1]:.3g})"
    loc = f"r{cell['row']}c{cell['column']}"
    velocities = f"{vector(cell['reference_px_s'])}/{vector(cell['candidate_px_s'])}"
    ratio = cell["image_rate_ratio"]
    rate = "" if ratio is None else f", ratio {ratio:.3g}"
    return f"{loc} {velocities} {cell['status']}{rate}"


def motion_evidence(source, info, reference, candidate):
    """Summarize equal-lag pairs measured by _public_motion.measure, without tools."""
    ref, got = np.asarray(reference), np.asarray(candidate)
    if (ref.shape != got.shape or list(ref.shape) != info["shape"]
            or ref.dtype != np.uint8 or got.dtype != np.uint8
            or len(info["steps"]) != len(ref)-1):
        raise ValueError("Expected the public RGB batches used for measure().")
    indices = [i for i, step in enumerate(info["steps"]) if step["shortest"]]
    regions = []
    result = dict(summary="Uncertain motion: need two equal short intervals.",
                  regions=regions, suggestions=[])
    if len(indices) < 2:
        return result
    dt = float(Fraction(info["lag"]))
    # Use the same 3x3 boundaries and origin as _public_motion._tiles.
    for row, (a, b) in enumerate(zip(np.array_split(ref, 3, 1), np.array_split(got, 3, 1))):
        for col, (r, c) in enumerate(zip(np.array_split(a, 3, 2), np.array_split(b, 3, 2))):
            cell = _region(r, c, indices, dt)
            if cell:
                regions.append(dict(cell, row=row+1, column=col+1,
                                    delta_mae=info["delta_tiles"][row*3+col]))

    if not regions:
        result["summary"] = "Static public frames. Motion between observations is uncertain."
        return result

    global_ratio = rate_ratio(info)
    supported = [c for c in regions if c["image_rate_ratio"] is not None]
    ratios = [c["image_rate_ratio"] for c in supported]
    # An incomplete period at an image boundary can produce a spuriously
    # unique FFT peak. Require independent local support before suggesting
    # a clock change. Tiny inputs have no room for two full-sized patches.
    if global_ratio is not None:
        if min(ref.shape[1:3]) < 60:
            whole = _region(ref, got, indices, dt)
            if whole and whole["image_rate_ratio"] is not None:
                ratios.append(whole["image_rate_ratio"])
            else:
                global_ratio = None
        elif len(ratios) < 2:
            global_ratio = None
    if global_ratio is not None:
        ratios.append(global_ratio)
    conflict = (any(c["status"] in ("inconsistent_vectors", "candidate_static", "reference_static")
                    for c in regions)
                or bool(ratios and max(ratios)-min(ratios) > .2*abs(np.median(ratios))))
    # A shared scale alone does not imply coherent motion across the frame.
    # Opposing objects can have the same reference/candidate speed ratio.
    for key in ("reference_px_s", "candidate_px_s"):
        velocities = np.asarray([c[key] for c in supported])
        if len(velocities) > 1:
            units = velocities/np.linalg.norm(velocities, axis=1, keepdims=True)
            if (units @ units.T).min() < .96:
                conflict = True

    if global_ratio is not None and not conflict:
        result["suggestions"] = suggest(source, info)
    ranked = sorted(regions, key=lambda c: (c["status"] == "uncertain", -c["delta_mae"]))
    # Preserve evidence for a minority motion even if many cells share the
    # same larger error. Only the three most informative cells go in the text.
    if conflict and supported:
        typical = np.median([c["reference_px_s"] + c["candidate_px_s"] for c in supported], axis=0)
        outlier = max(supported, key=lambda c: np.linalg.norm(
            np.asarray(c["reference_px_s"] + c["candidate_px_s"]) - typical))
        if outlier not in ranked[:3]:
            ranked[2] = outlier
    summary = (f"{len(indices)} pairs at dt={info['lag']}s, 3x3 from top left. "
               "Apparent reference/candidate px/s (+right,+down), ? uncertain: "
               + "; ".join(map(_describe, ranked[:3])) + ". ")
    if conflict:
        summary += "Conflicting motion evidence. Check separate terms. "
    elif global_ratio is not None:
        summary += f"Full-frame projected ratio {global_ratio:.3g}. "
    result["summary"] = summary + "Aliasing possible. Never apply a cell ratio to a shared clock."
    return result
