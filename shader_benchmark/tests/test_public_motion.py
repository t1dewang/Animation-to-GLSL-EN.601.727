"""Test temporal measurements with real pixel operations on synthetic signals."""

from fractions import Fraction
import json
import unittest

import numpy as np

from frameworks._public_motion import feedback, measure, prefer


class PublicMotionTest(unittest.TestCase):
    def setUp(self):
        self.a = np.random.default_rng(43).integers(0, 256, (39, 63, 3), dtype=np.uint8)
        self.times = [0, Fraction(1, 12)]
        self.ref = np.stack([self.a, np.roll(self.a, (1, 3), axis=(0, 1))])

    def test_direction_and_rollback(self):
        reverse = np.stack([self.a, np.roll(self.a, (-1, -3), axis=(0, 1))])
        trial = measure(self.times, self.ref, reverse)
        self.assertEqual(trial["steps"][0]["reference_shift"], [3, 1])
        self.assertEqual(trial["steps"][0]["candidate_shift"], [-3, -1])
        self.assertFalse(trial["uncertain"])
        self.assertGreater(trial["delta_mae"], 0)
        self.assertNotIn("reference_hash", feedback(trial))
        json.dumps(trial, allow_nan=False)
        good = measure(self.times, self.ref, self.ref)
        self.assertEqual(good["ssim"], 1)
        self.assertTrue(prefer(trial, good))
        self.assertFalse(prefer(good, trial))
        self.assertFalse(prefer(good, good))

    def test_shortest_interval_only(self):
        ref = np.zeros((4, 9, 9, 3), dtype=np.uint8)
        got = ref.copy()
        got[2:] = 255
        trial = measure([Fraction(i, 12) for i in (0, 1, 19, 20)], ref, got)
        self.assertEqual(trial["lag"], "1/12")
        self.assertEqual([s["dt"] for s in trial["steps"]], ["1/12", "3/2", "1/12"])
        self.assertEqual([s["delta_mae"] for s in trial["steps"]], [0, 1, 0])
        self.assertEqual(trial["delta_mae"], 0)
        self.assertEqual(trial["rgb_mae"], .5)

    def test_static_and_periodic_ambiguity(self):
        still = np.stack([self.a]*2)
        same = measure(self.times, still, still)
        self.assertTrue(same["uncertain"])
        self.assertIn("uncertain", feedback(same))
        self.assertFalse(prefer(same, same))
        bars = np.zeros((2, 32, 64, 3), dtype=np.uint8)
        bars[0, :, ::4] = 255
        bars[1, :, 1::4] = 255
        ambiguous = measure(self.times, bars, bars)
        self.assertIsNone(ambiguous["steps"][0]["reference_shift"])
        self.assertTrue(ambiguous["uncertain"])

    def test_guard_correct_tile_when_average_improves(self):
        zeros = np.zeros((2, 18, 18, 3), dtype=np.uint8)
        base = zeros.copy()
        base[:, :6] = 255
        trial = zeros.copy()
        trial[:, 12:, :6] = 50
        old = measure(self.times, zeros, base)
        new = measure(self.times, zeros, trial)
        self.assertGreater(new["ssim"], old["ssim"])
        self.assertLess(new["rgb_mae"], old["rgb_mae"])
        self.assertFalse(prefer(old, new))

    def test_guard_motion_regression_and_mismatched_evidence(self):
        old = measure(self.times, self.ref, np.stack([self.a]*2))
        new = measure(self.times, self.ref, self.ref)
        self.assertFalse(prefer(old, dict(new, delta_mae=old["delta_mae"]+0.01)))
        self.assertFalse(prefer(old, measure([0, 1], self.ref, self.ref)))
        self.assertFalse(prefer(old, measure(self.times, self.ref[::-1], self.ref[::-1])))
        self.assertFalse(prefer(None, new))
        self.assertFalse(prefer(old, None))
        with self.assertRaises(ValueError):
            measure([1, 1], self.ref, self.ref)
        with self.assertRaises(ValueError):
            measure([1, 0], self.ref, self.ref)
        with self.assertRaises(ValueError):
            measure(self.times, self.ref, self.ref.astype(float))
        with self.assertRaises(ValueError):
            measure(self.times, self.ref, self.ref[:, :6])
