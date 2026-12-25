"""Pure image tests, without rendering or any model request."""

import json
import unittest
import numpy as np
from PIL import Image, ImageDraw

if __package__:
    from .refine_diagnostics import diagnose, _spatial
else:
    from refine_diagnostics import diagnose, _spatial


def marker(x):
    image = Image.new("RGB", (64, 36))
    ImageDraw.Draw(image).rectangle((x, 8, x + 5, 13), fill="white")
    return image


class DiagnosticsTest(unittest.TestCase):
    def test_static_match(self):
        still = marker(12)
        sheet, feedback, stats = diagnose({0: (still, still), 1: (still, still)})
        self.assertEqual(sheet.mode, "RGB")
        self.assertEqual(sheet.size, (768, 166))
        self.assertEqual(stats["spatial"][0]["map_mean"], 0)
        self.assertEqual(stats["temporal"][0]["delta_mae"], 0)
        self.assertIn("0->1", feedback)
        self.assertIsNone(sheet.crop((0, 22, 768, 166)).getbbox())
        json.dumps(stats, allow_nan=False)

    def test_constant_color_and_spatial_formula(self):
        black = np.zeros((8, 8, 3), dtype=np.float32)
        red = black.copy()
        red[:, :, 0] = 1
        # For flat colors, only lightness and chroma contribute.
        np.testing.assert_allclose(_spatial(black, red), 0.60**0.75, rtol=1e-6)
        red[:, :4] = 0
        row = _spatial(black, red)[3]
        self.assertAlmostEqual(float(row[3]), 0.40**0.75, places=6)
        self.assertAlmostEqual(float(row[4]), 1)
        self.assertEqual(row[2], 0)

    def test_no_adjacency_or_cross_call_leakage(self):
        a, b = marker(6), marker(10)
        for batch in ({1: (a, b)}, {2: (b, a), 5: (a, b)}):
            _, text, stats = diagnose(batch)
            self.assertEqual(stats["temporal"], [])
            self.assertIn("unknown", text)

    def test_static_appearance_error_is_not_motion(self):
        a, b = marker(6), marker(10)
        _, _, stats = diagnose({3: (a, b), 2: (a, b)})
        self.assertGreater(stats["spatial"][0]["rgb_mae"], 0)
        self.assertEqual(stats["temporal"][0]["frames"], [2, 3])
        self.assertEqual(stats["temporal"][0]["delta_mae"], 0)

    def test_missing_and_reversed_motion(self):
        a, b = marker(8), marker(21)
        _, _, stats = diagnose({0: (a, a), 1: (b, a), 3: (a, b), 4: (b, a)})
        still, reverse = stats["temporal"]
        self.assertGreater(still["reference_change"], 0)
        self.assertEqual(still["candidate_change"], 0)
        self.assertAlmostEqual(still["delta_mae"], still["reference_change"])
        self.assertAlmostEqual(reverse["delta_mae"], 2 * still["delta_mae"])
        self.assertEqual(reverse["reference_change"], reverse["candidate_change"])

    def test_maximum_size(self):
        pairs = {k: (marker(k).resize((640, 360)), marker(k + 10).resize((640, 360)))
                 for k in range(6)}
        sheet, _, stats = diagnose(pairs)
        self.assertEqual(sheet.size, (768, 664))
        self.assertEqual(len(stats["temporal"]), 5)
        json.dumps(stats, allow_nan=False)

    def test_invalid_shapes_and_frame_ids(self):
        a = marker(1)
        for batch in ({}, {0: (a, a.resize((32, 18)))}, {-1: (a, a)},
                      {0: (a, a), 1: (a.resize((2, 2)), a.resize((2, 2)))},
                      {k: (a, a) for k in range(7)}):
            with self.subTest(keys=list(batch)), self.assertRaises(ValueError):
                diagnose(batch)


if __name__ == "__main__":
    unittest.main()
