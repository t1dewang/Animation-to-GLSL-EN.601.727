"""Compare public side-by-side images without session or filesystem access."""

from fractions import Fraction
import hashlib

import numpy as np
from skimage.metrics import structural_similarity


def _tiles(errors):
    """Average each cell of a fixed 3 by 3 grid, starting at the top left."""
    return [float(cell.mean()) for row in np.array_split(errors, 3, axis=0)
            for cell in np.array_split(row, 3, axis=1)]


def _shift(a, b):
    """Estimate a dominant integer shift via phase correlation and verify the unwrapped overlap."""
    if np.array_equal(a, b):
        return None
    x, y = (image.mean(axis=2, dtype=np.float64) for image in (a, b))
    x -= x.mean()
    y -= y.mean()
    cross = np.fft.rfft2(y) * np.fft.rfft2(x).conj()
    magnitude = abs(cross)
    usable = magnitude > magnitude.max() * 1e-9
    if not usable.any():
        return None
    cross[usable] /= magnitude[usable]
    cross[~usable] = 0
    corr = np.fft.irfft2(cross, s=x.shape, axes=(0, 1))
    iy, ix = np.unravel_index(corr.argmax(), corr.shape)
    peak = corr[iy, ix]
    corr[iy, ix] = 0
    # Ambiguous peaks, zero or excessive shifts and weak correlation give no reliable direction.
    h, w = x.shape
    dy, dx = int((iy + h//2) % h - h//2), int((ix + w//2) % w - w//2)
    if (peak <= 2*corr.max() or (dx == 0 and dy == 0)
            or abs(dx)*2 >= w or abs(dy)*2 >= h):
        return None
    u = x[max(0,-dy):h-max(0,dy), max(0,-dx):w-max(0,dx)]
    v = y[max(0,dy):h-max(0,-dy), max(0,dx):w-max(0,-dx)]
    u, v = u-u.mean(), v-v.mean()
    denom = np.sqrt((u*u).sum() * (v*v).sum())
    if not denom or (u*v).sum() < .8*denom:
        return None
    return [dx, dy]


def measure(times, reference, candidate):
    """Use all frames for RGB and SSIM. Aggregate only the shortest lag and list longer ones separately."""
    ts = tuple(map(Fraction, times))
    ref, got = np.asarray(reference), np.asarray(candidate)
    if (ref.dtype != np.uint8 or got.dtype != np.uint8 or ref.shape != got.shape
            or ref.ndim != 4 or ref.shape[-1] != 3 or min(ref.shape[1:3]) < 3
            or not 2 <= len(ts) == len(ref) or ts[0] < 0):
        raise ValueError("Expected matching timestamped uint8 RGB batches.")
    lags = [t1-t0 for t0, t1 in zip(ts, ts[1:])]
    lag = min(lags)
    if lag <= 0:
        raise ValueError("Timestamps must be strictly increasing.")
    window = min(7, min(ref.shape[1:3]))
    values = [float(structural_similarity(a, b, data_range=255, channel_axis=-1,
                                          win_size=window-(window % 2 == 0)))
              for a, b in zip(ref, got, strict=True)]
    error = got.astype(np.int16) - ref
    rgb = abs(error).mean(axis=(0, 3)) / 255
    steps = []
    delta = np.zeros_like(rgb)
    for i, dt in enumerate(lags):
        diff = abs(error[i+1]-error[i]).mean(axis=2) / 255
        if dt == lag:
            delta += diff
        ref_shift = _shift(ref[i], ref[i+1])
        got_shift = _shift(got[i], got[i+1])
        steps.append(dict(t0=str(ts[i]), t1=str(ts[i+1]), dt=str(dt),
                          delta_mae=float(diff.mean()), shortest=dt == lag,
                          reference_shift=ref_shift, candidate_shift=got_shift,
                          uncertain=ref_shift is None or got_shift is None))
    delta /= lags.count(lag)
    return dict(times=list(map(str, ts)), shape=list(ref.shape),
                reference_hash=hashlib.sha256(ref.tobytes()).hexdigest(),
                ssim=float(np.mean(values)), rgb_mae=float(rgb.mean()), delta_mae=float(delta.mean()),
                rgb_tiles=_tiles(rgb), delta_tiles=_tiles(delta), lag=str(lag), steps=steps,
                uncertain=all(s["uncertain"] for s in steps if s["shortest"]))


def prefer(previous, trial):
    """Require a strict improvement on the same evidence. Ignore isolated peaks and long-range extrapolation."""
    if not previous or not trial or any(previous[k] != trial[k] for k in ("times", "shape", "reference_hash")):
        return False
    if not (trial["ssim"] >= previous["ssim"] and trial["rgb_mae"] <= previous["rgb_mae"]
            and trial["delta_mae"] <= previous["delta_mae"]):
        return False
    if trial["ssim"] == previous["ssim"] and trial["delta_mae"] == previous["delta_mae"]:
        return False
    # Protect exact cells. Check mean errors separately for the worst three cells and the other six.
    for key in ("rgb_tiles", "delta_tiles"):
        old, new = np.asarray(previous[key]), np.asarray(trial[key])
        if np.any((old == 0) & (new > 0)):
            return False
        order = np.argsort(old, kind="stable")
        if any(new[ids].mean() > old[ids].mean() for ids in (order[-3:], order[:-3])):
            return False
    return True


def feedback(evidence):
    """Return brief feedback without frame hashes or file paths."""
    def region(key):
        index = int(np.argmax(evidence[key]))
        return f"row {index//3+1}, column {index%3+1}" if evidence[key][index] else "none"
    pairs = [s for s in evidence["steps"] if s["shortest"]]
    worst = max(pairs, key=lambda s: s["delta_mae"])
    def shift(value):
        return "uncertain" if value is None else str(value)
    return (
        f"Public preview only. SSIM {evidence['ssim']:.4f}, RGB MAE {evidence['rgb_mae']:.4f}. "
        f"Signed change MAE {evidence['delta_mae']:.4f} over {len(pairs)} pair(s) at dt={evidence['lag']}s. "
        f"Worst 3x3 cells from top left, appearance {region('rgb_tiles')}, change {region('delta_tiles')}. "
        f"Highest change error at {worst['t0']} to {worst['t1']}s. Apparent shift in px (right, down), "
        f"reference {shift(worst['reference_shift'])}, candidate {shift(worst['candidate_shift'])}. "
        "Static, repetitive or mixed motion may be ambiguous. Shifts can alias."
    )
