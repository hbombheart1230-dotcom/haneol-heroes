"""vs_compare 키·충돌·순서 시험 (12-20): python -m unittest tools/test/test_vs_compare.py"""
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "sim"))
import vs_compare as vc  # noqa: E402


def line(kind, seed, res, diff="normal", run="1", build="abc", miss="0.2", off=5):
    return (f"[vs-{kind}] hansan_1592/yi_sun_sin miss 20% seed {seed}: {res} total 100.0, boss_at 50.0, boss 50.0, hp 10/100, "
            f"taken 90, level 10, potions 1, hops 2, windups 50, offscreen {off}, dashes 30, bog 0.0, walls 0, died , over 0, healed 0"
            f" | meta build={build} run={run} mode={kind} diff={diff} miss={miss} human=1 view=720x1280 speed=x4 limit=600 cards=first")


class VsCompareTest(unittest.TestCase):
    def test_order_does_not_change_the_result(self):
        a = [line("game", 1, "WIN", diff="normal"), line("game", 1, "LOSE", diff="hard"), line("sim", 1, "LOSE")]
        r1, c1 = vc.collect(a)
        r2, c2 = vc.collect(list(reversed(a)))
        self.assertEqual(c1, [])
        self.assertEqual(c2, [])
        self.assertEqual(vc.report(r1), vc.report(r2))
        self.assertIn("diff hard", vc.report(r1))  # 난이도가 키에 들어가 두 판이 따로 남는다

    def test_same_condition_different_result_is_a_conflict(self):
        _, c = vc.collect([line("game", 1, "WIN", run="1"), line("game", 1, "LOSE", run="2")])
        self.assertEqual(len(c), 1)
        self.assertIn("CONFLICT", c[0])

    def test_same_result_from_two_runs_is_fine(self):
        rows, c = vc.collect([line("game", 1, "WIN", run="1"), line("game", 1, "WIN", run="2")])
        self.assertEqual(c, [])
        self.assertEqual(len(rows), 1)

    def test_other_build_is_another_key(self):
        rows, c = vc.collect([line("game", 1, "WIN", build="a"), line("game", 1, "LOSE", build="b")])
        self.assertEqual(c, [])
        self.assertEqual(len(rows), 2)

    def test_missing_seeds_and_unmeasured_offscreen(self):
        rows, _ = vc.collect([line("game", 1, "WIN"), line("game", 2, "WIN"), line("sim", 1, "WIN", off=-1)])
        text = vc.report(rows)
        self.assertIn("sim : missing seeds 2", text)
        self.assertIn("offscreen 미측정", text)


if __name__ == "__main__":
    unittest.main()
