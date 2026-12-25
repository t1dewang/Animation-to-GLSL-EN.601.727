"""Synthetic public-frame arrays only. No shaders or samples from the benchmark."""
from fractions import Fraction
import json
import unittest

import numpy as np

from frameworks._motion_hints import suggest
from frameworks._motion_regions import motion_evidence
from frameworks._public_motion import measure


TIMES = [Fraction(i, 12) for i in (0, 1, 12, 13)]
SOURCE = "void mainImage(out vec4 c, in vec2 p){float t=iTime;c=vec4(p.x-t*2.0);}"


def slide(image, shift):
    return np.stack([np.roll(image, shift*i, axis=1) for i in (0, 1, 6, 7)])


class MotionRegionsTest(unittest.TestCase):
    def setUp(self):
        rng = np.random.default_rng(0)
        self.patch = rng.integers(0, 255, (31, 31, 3), dtype=np.uint8)
        self.background = rng.integers(0, 36, (180, 288, 3), dtype=np.uint8)

    def moving(self, first, second=0):
        batch = np.stack([self.background] * 4)
        for t, image in enumerate(batch):
            for y, x, dx in [(15, 33, first), (135, 220, second)]:
                x += dx*(t % 2) + (t//2)*2
                image[y:y+31, x:x+31] = self.patch
        return batch

    def check(self, ref, got, times=TIMES, source=SOURCE):
        info = measure(times, ref, got)
        evidence = motion_evidence(source, info, ref, got)
        self.assertEqual(set(evidence), {"summary", "suggestions", "regions"})
        json.dumps(evidence, allow_nan=False)
        self.assertNotIn(info["reference_hash"], evidence["summary"])
        self.assertLessEqual(len(evidence["suggestions"]), 2)
        return evidence

    def test_local_motion_on_static_background_is_not_a_clock_edit(self):
        ref, got = self.moving(4), self.moving(2)
        self.assertTrue(measure(TIMES, ref, got)["uncertain"])
        evidence = self.check(ref, got)
        cell, = evidence["regions"]
        self.assertEqual((cell["row"], cell["column"], cell["pairs"]), (1, 1, 2))
        self.assertEqual(cell["reference_px_s"], [48, 0])
        self.assertEqual(cell["candidate_px_s"], [24, 0])
        self.assertEqual(cell["image_rate_ratio"], 2)
        self.assertEqual(evidence["suggestions"], [])

    def test_two_independent_motions_with_conflicting_rates(self):
        evidence = self.check(self.moving(4, 3), self.moving(2, -3))
        first, second = evidence["regions"]
        self.assertEqual(first["image_rate_ratio"], 2)
        self.assertEqual(second["image_rate_ratio"], -1)
        self.assertEqual(second["status"], "opposite")
        self.assertIn("Conflicting", evidence["summary"])
        self.assertEqual(evidence["suggestions"], [])

    def test_reliable_global_motion_keeps_existing_ast_hint(self):
        for size in [(180, 288), (39, 63)]:
            a = self.background[:size[0], :size[1]]
            ref, got = slide(a, 4), slide(a, 2)
            old = suggest(SOURCE, measure(TIMES, ref, got))
            self.assertTrue(old)
            self.assertEqual(self.check(ref, got)["suggestions"], old)
        self.assertEqual(self.check(ref, got, source="void mainImage(")["suggestions"], [])

    def test_unrelated_stationary_or_missing_motion(self):
        still, moving = self.moving(0), self.moving(3)
        self.assertEqual(self.check(still, still)["regions"], [])
        check = self.check(moving, still)
        self.assertEqual(check["regions"][0]["status"], "candidate_static")
        self.assertIsNone(check["regions"][0]["image_rate_ratio"])
        self.assertEqual(check["suggestions"], [])
        self.assertEqual(self.check(still, moving)["regions"][0]["status"], "reference_static")

    def test_repeating_partial_period_suppresses_spurious_fft_hint(self):
        # The incomplete last repeat makes a cyclic phase estimate look unique.
        tile = self.background[:, :7]
        bars = np.tile(tile, (1, 42, 1))[:, :288]
        ref, got = slide(bars, 4), slide(bars, 2)
        self.assertTrue(suggest(SOURCE, measure(TIMES, ref, got)))
        evidence = self.check(ref, got)
        self.assertFalse(evidence["suggestions"])
        self.assertTrue(all(c["image_rate_ratio"] is None for c in evidence["regions"]))

    def test_inconsistent_motion_and_long_gap_do_not_create_evidence(self):
        moving, other = self.moving(4), self.moving(2)
        moving[2:] = self.moving(-4)[2:]
        evidence = self.check(moving, other)
        self.assertEqual(evidence["regions"][0]["status"], "uncertain")
        self.assertEqual(evidence["suggestions"], [])
        # Only one pair has the shortest interval. The gap is not a second vote.
        short = self.check(moving[:3], other[:3], TIMES[:3])
        self.assertFalse(short["regions"])
        self.assertFalse(short["suggestions"])
        self.assertIn("Uncertain", short["summary"])

    def test_perpendicular_motion_is_not_a_projectable_scale(self):
        horizontal = self.moving(4)
        vertical = self.moving(0)
        for t in (1, 3):
            x = 33 + (t // 2) * 2
            vertical[t] = vertical[t-1]
            vertical[t, :60, :96] = self.background[:60, :96]
            vertical[t, 19:50, x:x+31] = self.patch
        evidence = self.check(horizontal, vertical)
        cell = evidence["regions"][0]
        self.assertEqual(cell["candidate_px_s"], [0, 48])
        self.assertEqual(cell["status"], "inconsistent_vectors")
        self.assertIsNone(cell["image_rate_ratio"])
        self.assertFalse(evidence["suggestions"])

    def test_local_conflict_vetoes_even_a_dominant_projected_motion(self):
        ref, got = slide(self.background, 4), slide(self.background, 2)
        ref[:, :60, :96] = slide(self.background[:60, :96], -4)
        self.assertTrue(suggest(SOURCE, measure(TIMES, ref, got)))
        result = self.check(ref, got)
        self.assertFalse(result["suggestions"])
        self.assertIn("Conflicting", result["summary"])

    def test_same_ratio_in_opposing_objects_does_not_identify_shared_clock(self):
        result = self.check(self.moving(4, -4), self.moving(2, -2))
        self.assertEqual([c["image_rate_ratio"] for c in result["regions"]], [2, 2])
        self.assertIn("Conflicting", result["summary"])
        self.assertFalse(result["suggestions"])
