"""ci_seeds.py 시험 (Godot 없이): python -m unittest tools/test/test_ci_seeds.py"""
import os, sys, tempfile, unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ci_seeds as cs


class Plan(unittest.TestCase):
    def test_base_split_keeps_every_seed_once_in_order(self):
        env = "HH_AP_SEED_BASE=2000 HH_AP_SEED_N=10 HH_AP_MISS=0.3"
        parts = cs.plan(env, 4)
        self.assertEqual(len(parts), 4)
        got = [s for p in parts for s in cs.seeds_of(cs.parse_env(p))[1]]
        self.assertEqual(got, cs.seeds_of(cs.parse_env(env))[1])
        self.assertEqual(parts[0], "HH_AP_SEED_BASE=2000 HH_AP_SEED_N=3")

    def test_base_default_is_twelve(self):
        self.assertEqual(len(cs.seeds_of({"HH_AP_SEED_BASE": "5"})[1]), 12)

    def test_lists(self):
        self.assertEqual(cs.plan("HH_AP_SEEDS=11_23_37", 2), ["HH_AP_SEEDS=11_23", "HH_AP_SEEDS=37"])
        self.assertEqual(cs.plan("HH_SEEDS=11_23_37", 2), ["HH_SEEDS=11,23", "HH_SEEDS=37"])

    def test_one_shard_does_not_touch_the_env(self):
        self.assertEqual(cs.plan("HH_SEEDS=11_23", 1), [""])
        self.assertEqual(cs.plan("HH_AP_SEED_BASE=1 HH_AP_SEED_N=abc", 1), [""])

    def test_one_shard_adds_nothing(self):
        self.assertEqual(cs.plan("", 1), [""])
        self.assertEqual(cs.plan("HH_SEEDS=6", 1), [""])

    def test_no_more_jobs_than_seeds(self):
        self.assertEqual(len(cs.plan("HH_AP_SEEDS=1_2", 8)), 2)

    def test_refused(self):
        for env, n in (("", 2), ("HH_SEEDS=6", 2), ("HH_AP_SEEDS=1_1", 2), ("HH_AP_SEEDS=1_2", 17), ("", 0)):
            with self.assertRaises(ValueError, msg=(env, n)):
                cs.plan(env, n)


class Merge(unittest.TestCase):
    def run_merge(self, shards, env):
        with tempfile.TemporaryDirectory() as tmp:
            for name, lines in shards.items():
                d = os.path.join(tmp, "in", name)
                os.makedirs(d)
                open(os.path.join(d, "tag_lines.txt"), "w", encoding="utf-8").write("\n".join(lines) + "\n")
            problems, _ = cs.merge(os.path.join(tmp, "in"), os.path.join(tmp, "out"), env)
            p = os.path.join(tmp, "out", "gdunit-x.txt")
            return problems, open(p, encoding="utf-8").read().splitlines() if os.path.exists(p) else []

    ENV = ["HH_AP_SEEDS=9", "HH_AP_SEEDS=10"]

    def test_lines_are_collected_and_sorted_by_number(self):
        problems, lines = self.run_merge({"gdunit-x-s0": ["[a] s seed 9: WIN"], "gdunit-x-s1": ["[a] s seed 10: LOSE"]}, self.ENV)
        self.assertEqual(problems, [])
        self.assertEqual(lines, ["[a] s seed 9: WIN", "[a] s seed 10: LOSE"])

    def test_measurement_that_ignores_the_seed_env_fails(self):
        same = ["[a] s seed 9: WIN", "[a] s seed 10: WIN"]
        problems, _ = self.run_merge({"gdunit-x-s0": same, "gdunit-x-s1": same}, self.ENV)
        self.assertTrue(any("두 작업" in p for p in problems))

    def test_missing_seed_and_job_fail(self):
        problems, _ = self.run_merge({"gdunit-x-s0": ["[a] s seed 9: WIN"]}, self.ENV)
        self.assertTrue(any("산출물이 없는" in p for p in problems))
        self.assertTrue(any("줄이 없는 씨앗: 10" in p for p in problems))

    def test_suite_with_no_artifact_at_all_fails(self):
        with tempfile.TemporaryDirectory() as tmp:
            d = os.path.join(tmp, "gdunit-x-s0")
            os.makedirs(d)
            problems, _ = cs.merge(tmp, os.path.join(tmp, "out"), ["HH_AP_SEEDS=9"], ["gdunit-x", "gdunit-y"])
            self.assertIn("gdunit-y — 산출물이 하나도 없다", problems)

    def test_nothing_to_merge_fails(self):
        self.assertEqual(self.run_merge({"other": []}, self.ENV)[0], ["모을 산출물이 없다"])


if __name__ == "__main__":
    unittest.main()
