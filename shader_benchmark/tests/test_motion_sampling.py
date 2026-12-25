"""Test sampling logic with synthetic thumbnails and frame indices."""

from itertools import chain
import unittest

import numpy as np

from frameworks._motion_sampling import anchors, challenge_pair, survey_batches


class SurveyTests(unittest.TestCase):
    def check_survey(self, count, seen):
        batches = survey_batches(count, seen)
        self.assertLessEqual(len(batches), 2)
        self.assertTrue(all(1 <= len(batch) <= 100 for batch in batches))
        ids = list(chain.from_iterable(batches))
        self.assertEqual(ids, sorted(set(ids)))
        self.assertFalse(set(ids).intersection(seen))
        self.assertTrue(all(0 <= i < count for i in ids))
        missing = (count + 3) // 4 - len(set(seen))
        self.assertEqual(len(ids), min(200, max(0, missing)))
        return ids

    def test_all_lengths(self):
        for count in range(12, 445):
            with self.subTest(count=count):
                ids = self.check_survey(count, [])
                self.assertEqual([ids[0], ids[-1]], [0, count-1])
                self.assertTrue(any(y == x+1 for x, y in zip(ids, ids[1:])))
                a, b, c, d = anchors(count)
                self.assertTrue(0 <= a < b < c < d < count)
                self.assertEqual((b-a, d-c), (1, 1))
                self.assertGreater(c-b, 1)
                if count > 12:
                    self.assertTrue(set(anchors(count)) <= set(ids))
                self.check_survey(count, [0, count//3, count-1])

    def test_batch_boundaries(self):
        for count, expected in ((12, 3), (144, 36), (400, 100), (401, 101),
                                (444, 111), (800, 200), (10000, 200)):
            ids = self.check_survey(count, [])
            self.assertEqual(len(ids), expected)
            self.check_survey(count, ids[:50])

    def test_handover_deduplicates_and_preserves_ids(self):
        seen = [0, 1, 1, np.int64(2), 3, 4, 5]
        result = self.check_survey(144, seen)
        self.assertEqual(seen, [0, 1, 1, 2, 3, 4, 5])
        self.assertEqual(result, list(chain.from_iterable(
            survey_batches(144, [-1, 144, False, 5.2, *reversed(seen)]))))
        self.assertTrue(set(anchors(144)) <= set(result).union(seen))
        self.assertEqual(survey_batches(144, range(36)), [])
        self.assertEqual(survey_batches(144, range(70)), [])
        self.assertEqual(len(self.check_survey(444, range(109))), 2)


class SelectionTests(unittest.TestCase):
    def setUp(self):
        self.black = np.zeros((3, 5, 3), np.uint8)
        self.white = np.full_like(self.black, 255)

    def test_reference_motion_attracts_an_unseen_neighbour(self):
        seen = [15, 16, 120, 121]
        early = {15:self.black, 16:self.white, 120:self.black, 121:self.black}
        late = {15:self.black, 16:self.black, 120:self.white, 121:self.black}
        self.assertIn(challenge_pair(144, seen, early, {}, {}), ([13, 14], [17, 18]))
        self.assertIn(challenge_pair(144, seen, late, None, None), ([118, 119], [122, 123]))
        self.assertTrue(np.all(self.white == 255))

    def test_motion_disagreement(self):
        seen = [15, 16, 120, 121]
        stationary = dict.fromkeys(seen, self.black)
        first = {15:self.white, 16:self.black, 120:self.white, 121:self.white}
        second = {15:self.black, 16:self.white, 120:self.black, 121:self.black}
        got = challenge_pair(144, seen, stationary, first, second)
        self.assertIn(got, ([13, 14], [17, 18]))
        self.assertEqual(got, challenge_pair(144, reversed(seen), stationary, second, first))

    def test_candidate_only_pixels_can_trigger_direct_check(self):
        new = {14:self.black, 15:self.white}
        best = {14:self.white, 15:self.black}
        self.assertEqual(challenge_pair(144, (), {}, new, best), [14, 15])
        self.assertNotIn(14, challenge_pair(144, (14,), {}, new, best))

    def test_gaps_and_exhaustion(self):
        # Two isolated changes do not establish motion between adjacent frames.
        seen = set(range(144)) - set(range(50, 67)) - {80, 81}
        refs = {79:self.black, 82:self.white}
        self.assertEqual(challenge_pair(144, seen, refs, {}, {}), [57, 58])
        self.assertEqual(challenge_pair(144, set(range(144))-set(anchors(144)), {}, {}, {}), [])
        self.assertEqual(challenge_pair(144, range(0, 144, 2), {}, {}, {}), [])
        self.assertEqual(challenge_pair(144, set(range(144))-{80, 81}, {}, {}, {}), [80, 81])
        self.assertEqual(challenge_pair(144, set(range(144))-{80, 81}, {80:self.black}, {}, {}), [])

    def test_repeated_observation_never_repeats(self):
        seen = set()
        for _ in range(72):
            pair = challenge_pair(144, seen, {}, {}, {})
            if not pair:
                break
            self.assertEqual(pair[1], pair[0]+1)
            self.assertFalse(set(pair) & (seen | set(anchors(144))))
            seen.update(pair)
        self.assertEqual(challenge_pair(144, seen, {}, {}, {}), [])
