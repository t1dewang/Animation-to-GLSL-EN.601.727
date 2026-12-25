"""Public image evidence, keyed by the exact editor version at render time."""
import base64
from fractions import Fraction
import hashlib
import io
import json
import re

import numpy as np
from PIL import Image

from ._motion_regions import motion_evidence
from ._motion_sampling import anchors, challenge_pair
from ._public_motion import feedback, measure, prefer


def digest(source):
    return hashlib.sha256(source.encode()).hexdigest()


def _decode(output, ids, view, count):
    """Reject mislabeled batches, external URLs, wrong time bases and mixed views."""
    if (view not in ('reference', 'side_by_side') or not 1 <= len(ids) <= 100 or
            len(output) != len(ids)*2):
        raise ValueError("invalid public frame batch")
    width = 640 if view == 'reference' else 1280
    for k, i in enumerate(ids):
        label, picture = output[2*k:2*k+2]
        match = re.fullmatch(r"frame (\d+) \| t=([0-9/]+) s \| (\w+)", label.get("text", ""))
        prefix = 'data:image/png;base64,'
        url = picture.get('image_url', '')
        if (label.get('type') != 'input_text' or not match or type(i) is not int
                or not 0 <= i < count or int(match[1]) != i
                or Fraction(match[2]) != Fraction(i, 12) or match[3] != view
                or picture.get('type') != 'input_image' or not url.startswith(prefix)):
            raise ValueError("untrusted frame metadata")
        with Image.open(io.BytesIO(base64.b64decode(url[len(prefix):], validate=True))) as image:
            if image.format != 'PNG' or image.size != (width, 360):
                raise ValueError("wrong image dimensions")
            pixels = np.asarray(image.convert('RGB'))
        yield i, pixels[:, :640], pixels[:, 640:] if width == 1280 else None


def _thumb(image):
    return image[::8, ::8].copy()


def _regressions(a, b):
    causes = [k for k in ('rgb_mae', 'delta_mae') if b[k] > a[k]]
    if b['ssim'] < a['ssim']:
        causes.append('ssim')
    return causes or ['3x3 protection or no strict gain']


def shift_change(old, new):
    """Only paired, reliable shortest-step displacements can earn velocity credit."""
    pairs = [(a, b) for a, b in zip(old['steps'], new['steps'], strict=True)
             if a['shortest'] and b['shortest'] and not a['uncertain'] and not b['uncertain']
             and (a['t0'], a['t1']) == (b['t0'], b['t1'])]
    if len(pairs) < 2:
        return None

    def mean_error(index):
        return float(np.mean([np.linalg.norm(np.subtract(pair[index]['candidate_shift'],
                                                         pair[index]['reference_shift']))
                              for pair in pairs]))
    return dict(pairs=len(pairs), before_px=mean_error(0), after_px=mean_error(1))


class Checkpoints:
    """A fixed comparison panel. Other frames inform proposals, never pad this panel."""

    def __init__(self, count, stats):
        self.count = count
        self.panel = anchors(count)
        self.stats = stats
        stats.update(panel=self.panel, checkpoints=[], invalid_images=0, distinct_displays=0,
                     measurable_shift_comparisons=0, shift_improvements=0)
        self.references = {}  # small previews, no private pixels
        self.predictions = {}
        self.ref_hashes = {}
        self.fixed_reference = {}
        self.fixed = {}
        self.checked = {}
        self.displays = set()
        self.best = None
        self.last_challenger = None
        self.challenge = []
        self.extra = {}

    def new_pair(self):
        return challenge_pair(self.count, set(self.references), self.references,
                              self.predictions.get(self.last_challenger),
                              self.predictions.get(self.best))

    def begin_turn(self, pair):
        # A paired challenge is comparable only if both versions are returned
        # on exactly these public timestamps in this ordered batch.
        self.challenge = pair
        self.extra = {}

    def observe(self, key, args, output, view):
        ids = args.get("frame_ids", [])
        pending = {}
        try:
            for i, ref, got in _decode(output, ids, view, self.count):
                sign = hashlib.sha256(ref.tobytes()).hexdigest()
                if self.ref_hashes.get(i, sign) != sign or (i in pending and pending[i][0] != sign):
                    raise ValueError("different images at the same timestamp")
                keep = i in self.panel or i in self.challenge
                pending[i] = (sign, _thumb(ref), _thumb(got) if got is not None else None,
                              ref.copy() if keep else None,
                              got.copy() if got is not None and keep else None)
        except (ValueError, OSError, ZeroDivisionError, TypeError, AttributeError):
            self.stats['invalid_images'] += 1
            return False
        for i, (sign, ref, got, full_ref, full_got) in pending.items():
            self.ref_hashes[i] = sign
            self.references[i] = ref
            if i in self.panel:
                self.fixed_reference[i] = full_ref
            if got is None:
                continue
            self.predictions.setdefault(key, {})[i] = got
            if i in self.panel:
                self.fixed.setdefault(key, {})[i] = full_got
            if i in self.challenge:
                self.extra.setdefault(key, {})[i] = full_got
                self.extra.setdefault('reference', {})[i] = full_ref
        return True

    def missing(self, key):
        return [i for i in self.panel if i not in self.fixed.get(key, {})]

    def _challenge_check(self, key):
        if not self.challenge or self.best == key or self.best is None:
            return None
        if not all(i in self.extra.get(k, {}) for k in (key, self.best) for i in self.challenge):
            return dict(ids=self.challenge, compared=False)
        return dict(ids=self.challenge, compared=True)

    def check(self, turn, source):
        key = digest(source)
        if key in self.checked or self.missing(key):
            return None
        ids = self.panel
        ref = np.stack([self.fixed_reference[i] for i in ids])
        got = np.stack([self.fixed[key][i] for i in ids])
        info = measure([Fraction(i, 12) for i in ids], ref, got)
        try:
            evidence = motion_evidence(source, info, ref, got)
        except (ValueError, ArithmeticError, RecursionError):
            evidence = dict(summary="Ambiguous motion. No safe rate estimate.", suggestions=[], regions=[])
        prior = self.checked.get(self.best)
        pixels = hashlib.sha256(got.tobytes()).hexdigest()
        record = dict(turn=turn, source_sha256=key, previous_sha256=self.best,
                      new_pixels=pixels not in self.displays, evidence=info, **evidence)
        self.displays.add(pixels)
        self.stats['distinct_displays'] = len(self.displays)
        self.checked[key] = record
        accept = prior is None or prefer(prior['evidence'], info)
        if prior:
            displacement = shift_change(prior['evidence'], info)
            record['shift_change'] = displacement
            if displacement:
                self.stats['measurable_shift_comparisons'] += 1
            record['different_pixels'] = any(
                not np.array_equal(self.fixed[self.best][i], self.fixed[key][i]) for i in ids)
            if not accept:
                record['reasons'] = _regressions(prior['evidence'], info)
            self.last_challenger = self.best if accept else key
        trial = self._challenge_check(key)
        if trial:
            record['challenge'] = trial
            if not trial['compared']:
                record.setdefault('reasons', []).append('incomplete paired comparison')
                accept = False
                self.last_challenger = key
            else:
                # Retain the full reference at these additional times for this turn only.
                residuals = []
                for version in (self.best, key):
                    left, right = self.challenge
                    errors = [self.extra[version][j].astype(np.int16) - self.extra['reference'][j]
                              for j in (left, right)]
                    residuals.append(float(np.abs(errors[1]-errors[0]).mean()/255))
                trial.update(old_delta=residuals[0], new_delta=residuals[1])
                if residuals[1] > residuals[0]:
                    record.setdefault('reasons', []).append('fresh pair delta_mae')
                    accept = False
                    self.last_challenger = key
        if accept:
            self.best = key
            self.stats['best_sha256'] = key
            if prior and displacement and displacement['after_px'] < displacement['before_px']:
                self.stats['shift_improvements'] += 1
        record['decision'] = ('initial' if not prior else 'improved') if accept else 'kept_previous'
        self.stats['checkpoints'].append(record)
        return record

    def describe(self, key):
        current = self.checked.get(key)
        if current is None:
            return 'Unverified current version. No score is available for this version.'
        msg = feedback(current['evidence']) + ' ' + current['summary']
        if current['suggestions']:
            msg += (' Optional single-site AST hypotheses. Confirm the affected object before '
                    'editing. ' + json.dumps(current['suggestions']))
        if key != self.best:
            msg += ' Better verified draft retained. Check ' + ', '.join(current.get('reasons', [])) + '.'
        if not current['new_pixels']:
            msg += ' These four rendered frames duplicate an earlier version. Change a visible feature.'
        drift = current.get('shift_change')
        if drift:
            msg += (f" Matched shift error vs previous best, {drift['before_px']:.2f} to "
                    f"{drift['after_px']:.2f} px/step. This cannot establish local motion correctness.")
        return msg
