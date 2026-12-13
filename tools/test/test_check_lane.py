"""check_lane.py 판정 시험 (git 없이): python -m unittest tools/test/test_check_lane.py"""
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(__file__))
import check_lane as cl  # noqa: E402

FILES = {"test_fonts.gd", "test_korean_wording.gd", "test_boss_sim.gd", "retry_flow_drive.gd"}
SIMS = {"test_boss_sim"}


class CheckLaneTest(unittest.TestCase):
    def run_check(self, only, sims="none"):
        return cl.check("x", only, sims, FILES, SIMS)

    def test_clean_list_passes(self):
        p, w, o, s = self.run_check("test_fonts, test_korean_wording")
        self.assertEqual(p, [])
        self.assertEqual(o, "test_fonts,test_korean_wording")
        self.assertEqual(s, "none")

    def test_empty_only_and_no_sims_is_zero_tests(self):
        p, _, _, _ = self.run_check("")
        self.assertTrue(any("0개" in x for x in p))

    def test_missing_name_suggests_close(self):
        p, _, o, _ = self.run_check("test_font,test_fonts")
        self.assertTrue(any("없음" in x and "test_fonts" in x for x in p))
        self.assertEqual(o, "test_fonts")

    def test_helper_file_flagged(self):
        p, _, _, _ = self.run_check("retry_flow_drive")
        self.assertTrue(any("도우미" in x for x in p))

    def test_path_and_suffix_stripped(self):
        p, _, o, _ = self.run_check("res://tests/test_fonts.gd")
        self.assertEqual(len(p), 1)
        self.assertEqual(o, "test_fonts")

    def test_sim_in_only_warns(self):
        p, w, _, _ = self.run_check("test_boss_sim")
        self.assertEqual(p, [])
        self.assertTrue(any("sim 층" in x for x in w))

    def test_empty_sims_means_all(self):
        p, w, _, s = self.run_check("", sims="")
        self.assertEqual(p, [])
        self.assertEqual(s, "")
        self.assertTrue(any("전부" in x for x in w))


if __name__ == "__main__":
    unittest.main()
