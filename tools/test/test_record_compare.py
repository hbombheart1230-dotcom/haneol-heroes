"""tools/sim/record_compare.py의 물결 되돌리기: python tools/test/test_record_compare.py"""
import os, sys, unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "sim"))
import record_compare as rc
import run_score as rs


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


class RunScore(unittest.TestCase):
    LINE = "[vs-game] %sst_1/yi miss 0%% seed %d: %s total 120.0, boss_at %s, boss 5.0, hp %d/100, taken 60, level 9, potions 0, died %s, over 0"
    BOT = '[bot] %sst_1/yi miss 0 seed %d: bot=x | {"arrow":{"seen":1},"attr_diff":1,"boss_hp_left":25,"boss_hp_max":100}'

    def test_order_of_outcomes(self):
        s = [rs.score(False, 0, 100, -1, 1, "w1"), rs.score(False, 0, 100, -1, 1, "w6"), rs.score(False, 0, 100, 90, 1, "boss"),
             rs.score(False, 0, 100, 90, 0.1, "boss"), rs.score(True, 5, 100, 90, 0, ""), rs.score(True, 100, 100, 90, 0, "")]
        self.assertEqual(s, sorted(s))
        self.assertEqual((s[0], s[2], s[-1]), (0.0, 0.5, 2.0))
        self.assertIsNone(rs.score(False, 0, 100, -1, 1, ""))

    def test_reads_games_with_and_without_arm(self):
        for arm in ("", "base "):
            g = rs.read([self.LINE % (arm, 11, "LOSE", "80.0", 0, "boss"), self.BOT % (arm, 11), self.LINE % (arm, 18, "WIN", "80.0", 50, "")])[arm.strip()]
            self.assertAlmostEqual(g[("st_1", "yi", 11)]["score"], 0.875)
            self.assertAlmostEqual(g[("st_1", "yi", 18)]["score"], 1.5)
            self.assertAlmostEqual(g[("st_1", "yi", 18)]["dpm"], 30.0)

    def test_unknown_when_width_holds_zero(self):
        self.assertEqual([rs.verdict(-1, 1), rs.verdict(0.1, 1), rs.verdict(-1, -0.1)], ["모름", "가림", "가림"])

    def test_people_are_the_blocks(self):
        xs, who = [1.0] * 6 + [-0.1] * 6, [0] * 6 + [1] * 6  # 한 사람만 좋아진 결과: 판끼리는 가려도 사람끼리는 모름
        self.assertGreater(rs.width(xs)[0], 0)
        self.assertLess(rs.width_by(xs, who)[0], 0)
        self.assertEqual(tuple(round(x, 6) for x in rs.without_one(xs, who)), (-0.1, 1.0))

    def test_reads_who_played(self):
        g = rs.read([self.LINE % ("", 11, "WIN", "80.0", 50, ""), (self.BOT % ("", 11)).replace("bot=x", "bot=v23persona17")])[""]
        self.assertEqual(g[("st_1", "yi", 11)]["who"], 17)
        self.assertEqual(rs.people(g, g, "x"), [])


if __name__ == "__main__":
    unittest.main()
