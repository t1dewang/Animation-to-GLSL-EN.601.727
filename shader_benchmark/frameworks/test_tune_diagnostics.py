"""Offline, synthetic tests for the public-frame parameter objective."""

import json
import unittest

from PIL import Image

if __package__:
    from .tune_diagnostics import measure
else:
    from tune_diagnostics import measure


def gray(value, size=(6, 6)):
    return Image.new("RGB", size, (value,) * 3)


class MeasureTests(unittest.TestCase):
    def test_exact_match_and_deterministic_order(self):
        pairs = {5: (gray(255), gray(255)), 4: (gray(0), gray(0))}
        text, m = measure(pairs)
        self.assertEqual(m["ids"], [4, 5])
        self.assertEqual(m["adjacent_pairs"], [[4, 5]])
        self.assertEqual(m["loss"], 0)
        self.assertEqual(m["temporal_mae"], 0)
        self.assertEqual(json.loads(json.dumps(m, allow_nan=False)), m)
        self.assertEqual(measure(dict(reversed(list(pairs.items())))), (text, m))

    def test_improved_parameter_reduces_loss_on_same_panel(self):
        def probe(gain):
            return measure({k: (gray(100 * k), gray(gain * k)) for k in range(3)})[1]
        frozen, closer, exact = map(probe, [0, 85, 100])
        self.assertEqual(frozen["reference_sha256"], closer["reference_sha256"])
        self.assertLess(exact["loss"], closer["loss"])
        self.assertLess(closer["loss"], frozen["loss"])
        self.assertAlmostEqual(closer["loss"], 30 / 255)
        self.assertEqual(closer["adjacent_pairs"], [[0, 1], [1, 2]])
        self.assertNotEqual(frozen["reference_sha256"], measure({
            k: (gray(90 * k), gray(0)) for k in range(3)
        })[1]["reference_sha256"])

    def test_delta_sign_and_uint8_overflow(self):
        black, white = gray(0), gray(255)
        _, m = measure({0: (black, white), 1: (white, black)})
        self.assertEqual(m["spatial_mae"], 1)
        self.assertEqual(m["temporal_mae"], 2)
        self.assertEqual(m["loss"], 3)

    def test_sparse_frames_do_not_invent_a_temporal_score(self):
        text, m = measure({1: (gray(0), gray(255)), 3: (gray(255), gray(255))})
        self.assertIsNone(m["temporal_mae"])
        self.assertEqual(m["loss"], .5)
        self.assertIn("motion unmeasured", text)

    def test_peak_tile_origin_and_color_sign(self):
        ref, candidate = gray(0), gray(0)
        candidate.paste((255, 0, 0), (4, 0, 6, 2))
        _, m = measure({12: (ref, candidate)})
        self.assertEqual(m["worst_tile"]["xyxy"], [4, 4, 6, 6])
        self.assertEqual(m["worst_tile"]["rgb_bias"], [1., 0., 0.])
        self.assertAlmostEqual(m["loss"], 1 / 27)
        self.assertEqual(ref.getbbox(), None)

    def test_wrong_inputs(self):
        rgb = gray(0)
        for pairs in ({}, {i: (rgb, rgb) for i in range(7)}, {-1: (rgb, rgb)},
                      {0: (rgb, gray(0, (6, 7)))}, {0: (rgb, rgb.convert("L"))}):
            with self.subTest(ids=list(pairs)), self.assertRaises(ValueError):
                measure(pairs)


if __name__ == "__main__":
    unittest.main()
