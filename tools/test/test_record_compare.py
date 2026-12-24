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


if __name__ == "__main__":
    unittest.main()
