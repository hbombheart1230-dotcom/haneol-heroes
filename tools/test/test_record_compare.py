"""tools/sim/record_compare.py의 물결 되돌리기: python tools/test/test_record_compare.py"""
import os, sys, unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "sim"))
import record_compare as rc


class Relabel(unittest.TestCase):
    def waves(self, ws):
        return [r["wave"] for r in rc.relabel([{"wave": w} for w in ws])]

    def test_mid_boss_goes_back_to_its_wave(self):
        self.assertEqual(self.waves(["w3", "boss", "boss", "w3", "boss", "w4", "w6", "boss"]),
                         ["w3", "w3", "w3", "w3", "w3", "w4", "w6", "boss"])

    def test_boss_only_run_stays(self):
        self.assertEqual(self.waves(["w6", "boss", "boss"]), ["w6", "boss", "boss"])
        self.assertEqual(self.waves(["boss", "boss"]), ["boss", "boss"])


class OldSound(unittest.TestCase):
    HEAD = "# hero=x stage=y difficulty=1 result=z device=d d%s toggles=a"

    def sfx(self, rec):
        return [r["sfx"] for r in rc.game([self.HEAD % rec, "t,wave,sfx", "1,w1,0", "2,w1,1", "3,w1,2"])["rows"]]

    def test_old_zero_is_unknown_new_zero_is_silent(self):
        self.assertEqual(self.sfx(""), ["", "1", "2"])
        self.assertEqual(self.sfx(" rec=2"), ["0", "1", "2"])


if __name__ == "__main__":
    unittest.main()
