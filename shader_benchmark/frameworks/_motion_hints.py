"""Suggest a one-site velocity edit, never execute an edit outside the six tools."""
from statistics import median

import numpy as np

from temporal.glsl_ast import analyze, field, nodes, parse, word
from temporal.variants import FLOAT


def rate_ratio(info):
    """Least-squares projection of matched image steps. Abstain on nonparallel motion."""
    ratios = []
    for step in info["steps"]:
        if not step["shortest"] or step["uncertain"]:
            continue
        ref = np.asarray(step["reference_shift"], dtype=float)
        got = np.asarray(step["candidate_shift"], dtype=float)
        scale = float(ref @ got / (got @ got))
        if np.linalg.norm(ref-scale*got) > .25*np.linalg.norm(ref):
            return None
        ratios.append(scale)
    if len(ratios) < 2:
        return None
    ratio = median(ratios)
    if not .25 <= abs(ratio) <= 4 or abs(ratio-1) < .05:
        return None
    if max(abs(v-ratio) for v in ratios) > .2*abs(ratio):
        return None
    return ratio


def suggest(source, info):
    """Only time-dependent scalar multipliers with one unambiguous source match."""
    ratio = rate_ratio(info)
    if ratio is None:
        return []
    flow = analyze(source)
    if flow.unsupported or flow.source != source:
        return []
    edits = []
    for node in nodes(parse(source)):
        if node.type != "binary_expression" or word(field(node,"operator")) != "*":
            continue
        left, right = field(node, "left"), field(node, "right")
        for clock, number in [(left, right), (right, left)]:
            text, old = word(number), word(node)
            if (not flow.temporal(clock) or not FLOAT.fullmatch(text) or len(old) > 96 or
                    source.count(old) != 1 or not 0 < float(text) < 1e6):
                continue
            # Use node byte offsets to avoid changing other, equal literals.
            b = node.text
            value = f"({float(text)*ratio:.8e})".encode()
            new = b[:number.start_byte-node.start_byte] + value + b[number.end_byte-node.start_byte:]
            edits.append(dict(old_text=old, new_text=new.decode(), image_rate_ratio=ratio))
            if len(edits) == 2:
                return edits
    return edits
