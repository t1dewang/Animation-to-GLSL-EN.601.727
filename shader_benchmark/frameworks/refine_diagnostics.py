"""Public-frame diagnostics for one side-by-side shader render.

Spatial formula and palette follow RefineSVG §3.2 and its published defaults:
https://arxiv.org/html/2607.27699v1#S3.SS2
https://github.com/liuxiaobo66/RefineSVG/blob/master/SVG_refine_grpo/svg_react_feedback_tool.py
The adjacent-frame residual is an animation-specific extension.
"""

import numpy as np
from PIL import Image, ImageDraw, ImageFont


def _channels(rgb):
    red, green, blue = rgb.transpose(2, 0, 1)
    y = 0.299 * red + 0.587 * green + 0.114 * blue
    dy, dx = np.gradient(y)
    return y, 0.564 * (blue - y), 0.713 * (red - y), np.hypot(dx, dy)


def _normalize(delta):
    return np.clip(delta / max(float(np.percentile(delta, 99)), 1e-6), 0, 1)


def _spatial(reference, candidate):
    y, cb, cr, edge = _channels(reference)
    pred_y, pred_cb, pred_cr, pred_edge = _channels(candidate)
    light = _normalize(np.abs(y - pred_y))
    chroma = _normalize(np.hypot(cb - pred_cb, cr - pred_cr))
    edges = _normalize(np.abs(edge - pred_edge))
    return np.clip(0.25 * light + 0.35 * chroma + 0.40 * edges, 0, 1) ** 0.75


def _heatmap(values):
    anchors = (0, 0.2, 0.4, 0.65, 0.82, 1)
    colors = ((0, 0, 0), (0, 0, 180), (0, 210, 255),
              (255, 230, 0), (255, 80, 0), (255, 0, 0))
    planes = [np.interp(values, anchors, channel) for channel in zip(*colors)]
    return Image.fromarray(np.stack(planes, axis=-1).astype(np.uint8))


def _sheet(tiles):
    # Keep the same aspect ratio as each input. The tool's full-resolution
    # reference/candidate pairs remain in the conversation alongside this sheet.
    w = 256
    h = round(w * tiles[0][1].height / tiles[0][1].width)
    columns = min(3, len(tiles))
    rows = (len(tiles) + columns - 1) // columns
    sheet = Image.new("RGB", (columns * w, rows * (h + 22)), "#22252c")
    draw = ImageDraw.Draw(sheet)
    font = ImageFont.load_default(size=14)
    for i, (label, image) in enumerate(tiles):
        x, y = i % columns * w, i // columns * (h + 22)
        draw.text((x + 5, y + 2), label, font=font, fill="white")
        sheet.paste(image.resize((w, h), Image.Resampling.BOX), (x, y + 22))
    return sheet


def diagnose(pairs):
    """Return an RGB contact sheet, feedback text and JSON-safe observations.

    pairs maps each frame ID to (reference, candidate) PIL images from the
    same successful tool call. Adjacent pairs never cross calls or revisions.
    """
    if not 1 <= len(pairs) <= 6:
        raise ValueError("Expected 1-6 frame pairs.")
    if any(type(k) is not int or k < 0 for k in pairs):
        raise ValueError("Expected non-negative integer frame IDs.")
    size = pairs[min(pairs)][0].size
    if min(size) < 2:
        raise ValueError("Computing gradients needs at least 2 pixels per dimension.")

    spatial, temporal = [], []
    images, changes = [], []
    previous = None
    for k in sorted(pairs):
        ref, pred = pairs[k]
        if ref.size != size or pred.size != size:
            raise ValueError("All frames must have identical dimensions.")
        target, actual = (np.asarray(img.convert("RGB"), dtype=np.float32) / 255
                          for img in (ref, pred))
        score = _spatial(target, actual)
        images.append((f"Spatial  {k}", _heatmap(score)))
        spatial.append({"frame": k, "rgb_mae": float(np.abs(target - actual).mean()),
                        "map_mean": float(score.mean())})

        if previous is not None and previous[0] + 1 == k:
            # Signed changes preserve direction. Their absolute difference
            # is in [0, 2], so one fixed scale suffices for all motion maps.
            d_ref, d_pred = target - previous[1], actual - previous[2]
            residual = np.abs(d_ref - d_pred).mean(axis=2)
            changes.append((f"Temporal  {k - 1} -> {k}", _heatmap(np.sqrt(residual / 2))))
            temporal.append({"frames": [k - 1, k], "delta_mae": float(residual.mean()),
                             "reference_change": float(np.abs(d_ref).mean()),
                             "candidate_change": float(np.abs(d_pred).mean())})
        previous = k, target, actual

    feedback = [
        "Residual maps: black = match, blue/cyan to yellow/red = increasing error.",
        "Spatial uses per-frame percentile scaling. Compare raw RGB MAE (0-1) instead of color across frames:",
        ", ".join(f"{s['frame']}={s['rgb_mae']:.4f}" for s in spatial) + ".",
    ]
    if temporal:
        feedback += [
            "Temporal shows signed RGB change mismatch, fixed sqrt(error/2) scale.",
            "Change MAE (0-2), then mean absolute changes [reference/candidate]:",
            ", ".join(f"{t['frames'][0]}->{t['frames'][1]}={t['delta_mae']:.4f} "
                      f"[{t['reference_change']:.4f}/{t['candidate_change']:.4f}]"
                      for t in temporal) + ".",
        ]
    else:
        feedback.append("No adjacent frames in this render. Temporal error is unknown.")
    return _sheet(images + changes), " ".join(feedback), {"spatial": spatial, "temporal": temporal}
