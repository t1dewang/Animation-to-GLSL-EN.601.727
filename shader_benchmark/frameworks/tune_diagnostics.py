"""A fixed, local ShaderAgent search objective on already returned public frames.

Match both ids and reference_sha256 before ranking candidates. The caller groups
frames by shader revision. This module never renders or accesses case files.
"""

import hashlib

import numpy as np
from PIL import Image


def _worst_tile(error):
    """One maximum-MAE tile, with half-open bounds in bottom-left GLSL space."""
    height, width = error.shape[:2]
    worst = None
    for row in range(3):
        y0, y1 = row * height // 3, (row + 1) * height // 3
        for col in range(3):
            x0, x1 = col * width // 3, (col + 1) * width // 3
            tile = error[y0:y1, x0:x1]
            if not tile.size:
                continue
            mae = float(np.abs(tile).mean() / 255)
            if worst is None or mae > worst["mae"]:
                worst = {
                    "xyxy": [x0, height - y1, x1, height - y0],
                    "mae": mae,
                    "rgb_bias": (tile.mean(axis=(0, 1)) / 255).tolist(),
                }
    return worst


def measure(pairs):
    """Return (model feedback, JSON metrics) for 1–6 {id: (ref, candidate)} RGB pairs.

    L = mean |E[k]| + mean |E[k+1] - E[k]|, where E = candidate - reference
    in unit RGB. Only consecutive public IDs are used for the second term.
    Missing temporal evidence is explicitly marked and contributes no term.
    """
    if not 1 <= len(pairs) <= 6:
        raise ValueError("Expected one to six frame pairs.")
    if any(type(k) is not int or k < 0 for k in pairs):
        raise ValueError("Frame IDs must be non-negative integers.")
    ids = sorted(pairs)
    digest = hashlib.sha256()
    size = None
    frame_mae, changes = [], []
    previous = None
    worst_error = None
    worst_mae = -1.0
    for k in ids:
        ref, candidate = pairs[k]
        for image in (ref, candidate):
            if not isinstance(image, Image.Image) or image.mode != "RGB":
                raise ValueError("Expected PIL RGB images.")
            size = size or image.size
            if image.size != size or min(size) < 1:
                raise ValueError("All images must have the same non-empty dimensions.")
        digest.update(f"{k}/{size[0]}/{size[1]}/".encode("ascii"))
        digest.update(ref.tobytes())
        # Signed int16 handles both pixel differences and their ±510 changes.
        r = np.asarray(ref, dtype=np.int16)
        c = np.asarray(candidate, dtype=np.int16)
        error = c - r
        mae = float(np.abs(error).mean() / 255)
        frame_mae.append(mae)
        if mae > worst_mae:
            worst_mae, worst_id, worst_error = mae, k, error
        if previous is not None and previous[0] == k - 1:
            _, old_ref, old_candidate = previous
            dr, dc = r - old_ref, c - old_candidate
            changes.append({
                "ids": [k - 1, k],
                "mae": float(np.abs(dc - dr).mean() / 255),
                "reference_change": float(np.abs(dr).mean() / 255),
                "candidate_change": float(np.abs(dc).mean() / 255),
            })
        previous = k, r, c

    spatial = sum(frame_mae) / len(ids)
    temporal = sum(d["mae"] for d in changes) / len(changes) if changes else None
    loss = spatial + (temporal or 0.0)
    tile = _worst_tile(worst_error)
    metrics = {
        "objective": "rgb_mae_plus_adjacent_delta_mae_v1",
        "ids": ids, "reference_sha256": digest.hexdigest(),
        "loss": loss, "spatial_mae": spatial, "temporal_mae": temporal,
        "frame_mae": frame_mae, "adjacent_pairs": [c["ids"] for c in changes],
        "changes": changes, "worst_frame": worst_id, "worst_tile": tile,
    }
    text = (f"Public proxy loss {loss:.6f} (lower is better, compare identical IDs only). "
            f"RGB MAE {spatial:.6f} on {ids}. ")
    if changes:
        worst = max(changes, key=lambda d: d["mae"])
        text += (f"Adjacent delta MAE {temporal:.6f}. Worst pair {worst['ids']}, "
                 f"mean |change| ref {worst['reference_change']:.5f}, "
                 f"candidate {worst['candidate_change']:.5f}. ")
    else:
        text += "No adjacent frames, motion unmeasured. "
    if worst_mae:
        bias = ", ".join(f"{b:+.4f}" for b in tile["rgb_bias"])
        text += (f"Worst frame {worst_id}, peak tile in GLSL pixels [x0,y0,x1,y1) "
                 f"{tile['xyxy']}, MAE {tile['mae']:.5f}, "
                 f"mean RGB bias (candidate minus ref, unit scale) [{bias}].")
    else:
        text += "Exact match on the sampled pixels."
    return text, metrics
