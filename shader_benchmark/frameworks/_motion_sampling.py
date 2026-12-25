"""Recommend observations using only the public frame count, known indices and session thumbnails."""

from bisect import bisect_left
from math import sqrt

import numpy as np


def _bursts(count, size):
    """Spread groups of two or three frames across the clip, including both ends."""
    if size < 4:
        return [list(range(size - 1)), [count - 1]]
    groups = (size + 2) // 3
    result = []
    for i in range(groups):
        start = i * size // groups + i * (count - size) // (groups - 1)
        length = (i + 1) * size // groups - i * size // groups
        result.append(list(range(start, start + length)))
    return result


def anchors(count):
    """Fix two separated pairs of consecutive frames for all drafts, even after extra observations."""
    if count < 5:
        raise ValueError("Leave at least one frame between the two pairs of adjacent frames.")
    bursts = _bursts(count, min(200, max(4, (count + 3) // 4)))
    offset = round((len(bursts) - 1) / 4)
    return bursts[offset][:2] + bursts[-1 - offset][-2:]


def _ids(count, seen):
    return {int(i) for i in seen if isinstance(i, (int, np.integer))
            and not isinstance(i, bool) and 0 <= i < count}


def survey_batches(count, seen=()):
    """Target one quarter of public frames in up to two batches of at most 100 frames each."""
    known = _ids(count, seen)
    target = (count + 3) // 4
    limit = min(200, target - len(known))
    if limit <= 0:
        return []
    # Allow for overlap with prior observations on long clips, then select at most limit frames.
    bursts = _bursts(count, len(known) + limit)
    selected = set()
    priority = [0, count - 1] + (anchors(count) if count >= 5 else [])
    for i in priority:
        if len(selected) < limit and i not in known:
            selected.add(i)
    pending = [[i for i in burst if i not in known and i not in selected] for burst in bursts]
    pending = [group for group in pending if group]
    # After a handover, fill gaps first and preserve short bursts of motion.
    if sum(map(len, pending)) <= limit - len(selected):
        selected.update(i for group in pending for i in group)
    else:
        while len(selected) < limit:
            covered = sorted(known | selected)

            def distance(group):
                mid = group[len(group) // 2]
                j = bisect_left(covered, mid)
                return min(mid - covered[j - 1], covered[j] - mid)

            group = max(pending, key=distance)
            selected.update(group[:limit - len(selected)])
            pending.remove(group)
    ids = sorted(selected)
    if len(ids) <= 100:
        return [ids]
    # Split between bursts unless the batch limit forces a split within a burst.
    split = min(range(len(ids)-100, 101), key=lambda i:
                (ids[i] == ids[i-1]+1, abs(2*i - len(ids))))
    return [ids[:split], ids[split:]]


def _signals(count, reference, candidate, incumbent):
    """Yield timestamps and pixel differences. Measure motion only between consecutive frames."""
    def valid(cache):
        return {i: np.asarray(cache[i], dtype=np.float32)
                for i in _ids(count, cache) if np.asarray(cache[i]).size}

    ref, new, old = (valid(c) for c in (reference, candidate, incumbent))
    for i in ref:
        if i + 1 in ref and ref[i].shape == ref[i+1].shape:
            yield i + .5, float(np.abs(ref[i+1] - ref[i]).mean())
    common = {i for i in new.keys() & old.keys() if new[i].shape == old[i].shape}
    for i in common:
        diff = new[i] - old[i]
        yield i, float(np.abs(diff).mean())
        if i + 1 in common and new[i+1].shape == diff.shape:
            yield i + .5, float(np.abs((new[i+1] - old[i+1]) - diff).mean())


def challenge_pair(count, seen, reference, candidate, incumbent):
    """Pick an unseen pair near a strong signal or in the largest gap if no signal is available."""
    if count < 5:
        return []
    reference = reference or {}
    blocked = _ids(count, seen) | _ids(count, reference) | set(anchors(count))
    bounds = [-1, *sorted(blocked), count]
    # Gap edges lie near observed motion. The center covers the least explored part.
    options = {}
    for left, right in zip(bounds, bounds[1:]):
        if right - left >= 3:
            for i in (left+1, (left+right-1)//2, right-2):
                options[i] = min(i-left, right-i-1)
    if not options:
        return []
    evidence = [(t, s) for t, s in _signals(count, reference, candidate or {}, incumbent or {})
                if s > 0 and np.isfinite(s)]
    # Check disagreements at times where only candidate renders are available.
    for t, _ in evidence:
        for i in (int(t)-1, int(t)):
            if 0 <= i < count-1 and i not in blocked and i+1 not in blocked:
                j = bisect_left(bounds, i)
                options[i] = min(i-bounds[j-1], bounds[j]-i-1)

    def rank(i):
        nearby = max((s / (1 + abs(i + .5 - t)) for t, s in evidence), default=0)
        return nearby * sqrt(options[i]), options[i], -i

    start = max(options, key=rank)
    return [start, start+1]
