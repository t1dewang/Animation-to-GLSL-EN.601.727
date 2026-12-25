"""V3 mixed sampling, using only images from successful public tool calls."""
import base64
import io
import re

import numpy as np
from PIL import Image

from .v3_common import arrange
from .tune_diagnostics import measure
from .refine_diagnostics import diagnose

OVERVIEW, MOTION, PREVIEW, VALIDATION = 24, 24, 18, 24


def _spread(pool, count):
    if len(pool) <= count:
        return list(pool)
    return [pool[round(i * (len(pool)-1) / (count-1))] for i in range(count)]


def _thumbnail(item):
    raw = base64.b64decode(item["image_url"].split(",", 1)[1])
    with Image.open(io.BytesIO(raw)) as img:
        return np.array(img.convert("RGB").resize((80, 45), Image.Resampling.BOX), dtype=np.float32)


def _paired(ids):
    return len(ids) % 2 == 0 and all(b == a+1 for a, b in zip(ids[::2], ids[1::2]))


class MixedFrames:
    def __init__(self, description):
        self.n = int(re.search(r"(\d+) public frames", description).group(1))
        _, self.fixed = arrange(description)
        other = [k for k in range(self.n) if k not in self.fixed]
        self.overview = _spread(other, OVERVIEW) if len(other) >= OVERVIEW else _spread(range(self.n), OVERVIEW)
        self.seen = set()
        self.change = {}
        self.errors = {}
        self.motion = self.panel(MOTION)
        self.validation = []

    def observe(self, ids, output, *, overview=False):
        """Estimate change between consecutive observed times, including small moving regions."""
        items = [item for item in output if item["type"] == "input_image"]
        if len(items) != len(ids):
            return
        self.seen.update(ids)
        samples = sorted(zip(ids, map(_thumbnail, items)), key=lambda p: p[0])
        for (a, x), (b, y) in zip(samples, samples[1:]):
            if b <= a:
                continue
            diff = np.abs(y-x).mean(axis=2)
            strength = (float(diff.mean()) + float(np.percentile(diff, 98))) / (b-a)
            # A coarse interval suggests where to look. Its midpoint is only an estimate.
            mid = (a+b-1)//2
            self.change[mid] = max(self.change.get(mid, 0), strength)
        if overview:
            self.motion = self.panel(MOTION)

    def panel(self, count, *, final=False):
        """Pick disjoint adjacent pairs near changes/errors, interleaving coverage of gaps."""
        selected = set(self.fixed)
        starts = range(self.n-1)
        # Revisit the highest-error regions, then probe reference changes and temporal gaps.
        hints = [] if final else sorted(self.errors, key=self.errors.get, reverse=True)[:3]
        hints += sorted((i for i, s in self.change.items() if s > 0),
                        key=self.change.get, reverse=True)
        while len(selected)+2 <= count:
            choices = [i for i in starts if i not in selected and i+1 not in selected]
            if not choices:
                break
            fresh = [i for i in choices if i not in self.seen and i+1 not in self.seen]
            choices = fresh or choices
            # Reserve every third pair for a gap, even if one event dominates the clip.
            if hints and (len(selected)-len(self.fixed))//2 % 3 != 2:
                center = hints.pop(0)
                i = min(choices, key=lambda j: abs(j-center))
            else:
                covered = selected | self.seen
                i = max(choices, key=lambda j: min(abs(j+.5-k) for k in covered))
            selected.update((i, i+1))
        return sorted(selected)

    def render_ids(self, revision):
        # Revision four is the last comparison used before the final correction or selection.
        if revision == 4:
            self.validation = self.panel(VALIDATION, final=True)
            return self.validation
        return self.panel(PREVIEW)

    def guidance(self, target, *, compact):
        if len(target) <= len(self.fixed):
            return ""
        hints = ""
        if compact:
            motion = sorted(self.change, key=self.change.get, reverse=True)[:3]
            errors = sorted(self.errors, key=self.errors.get, reverse=True)[:3]
            hints = (f" Strong reference changes near {motion}. Recent high-error pairs start at {errors}."
                     f" Available IDs 0..{self.n-1}.")
        return (f" Use {len(target)} unique IDs including fixed {self.fixed}."
                " The list above is the default. You may replace up to two non-fixed adjacent pairs "
                "with other adjacent pairs around an ambiguous event. Keep the same count." + hints)

    def accepts(self, ids, target):
        """The model may redirect two non-fixed pairs, never the ranking panel."""
        if len(ids) != len(target) or not all(type(i) is int and 0 <= i < self.n for i in ids):
            return False
        fixed = set(self.fixed)
        actual = set(ids)
        dynamic = sorted(actual - fixed)
        planned = sorted(set(target) - fixed)
        return (len(actual) == len(ids) and fixed <= actual and _paired(dynamic)
                and len(set(dynamic[::2]) - set(planned[::2])) <= 2)

    def feedback(self, pairs, search):
        """Rank only the fixed IDs. Process extra pairs in groups sized for the public metrics."""
        fixed = {i:pairs[i] for i in self.fixed}
        dynamic = sorted(set(pairs) - set(fixed))
        fixed_text, anchor = measure(fixed)
        blocks = [anchor]
        for i in range(0, len(dynamic), 6):
            blocks.append(measure({k:pairs[k] for k in dynamic[i:i+6]})[1])

        # Each block contains whole adjacent pairs from this revision. Use both the
        # appearance and signed frame-difference errors to choose the next neighbourhoods.
        errors = {}
        for block in blocks:
            spatial = dict(zip(block["ids"], block["frame_mae"]))
            for a,b in zip(block["ids"][::2], block["ids"][1::2]):
                delta = next((c["mae"] for c in block["changes"] if c["ids"] == [a,b]), 0.)
                errors[a] = (spatial[a]+spatial[b])/2 + delta
        self.errors = {i:v for i,v in errors.items() if v > 0}
        self.seen.update(pairs)
        ranked = sorted(errors, key=errors.get, reverse=True)
        extra = [a for a in ranked if a in dynamic]
        stats = dict(anchor, dynamic_ids=dynamic, dynamic_blocks=blocks[1:])
        note = f"Fixed comparison IDs {self.fixed}."
        if extra:
            worst = ", ".join(f"{i}-{i+1}={errors[i]:.4f}" for i in extra[:3])
            note += f" Additional pairs guide edits only. Largest extra-pair errors are {worst}."
        if search:
            return None, fixed_text + " " + note, stats
        # Heatmaps for the worst fixed pair and worst dynamic pair, then the worst remaining.
        fixed_ranked = [a for a in ranked if a in fixed]
        focus = list(dict.fromkeys(fixed_ranked[:1] + extra[:1] + ranked))[:3]
        ids = sorted({k for a in focus for k in (a,a+1)} & pairs.keys()) or self.fixed
        atlas, text, detail = diagnose({i:pairs[i] for i in ids})
        stats.update(heatmap_ids=ids, **detail)
        return atlas, note + " " + text, stats

