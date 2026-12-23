"""parallel_gdunit의 스위트별 결과 확인. python tools/test/test_parallel_gdunit.py"""
import os, sys, tempfile, unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import parallel_gdunit as pg  # noqa: E402

LOG = """res://tests/test_a.gd > test_one PASSED 12ms
res://tests/test_a.gd > test_two SKIPPED 0ms
SCRIPT ERROR: Parse Error: ... at: res://tests/test_b.gd:3
res://tests/test_c.gd > test_only FAILED 1s 5ms
"""


class MissingSuites(unittest.TestCase):
    def _found(self):
        with tempfile.NamedTemporaryFile("w", delete=False, encoding="utf-8", suffix=".txt") as f:
            f.write(LOG)
        try:
            return pg.parse(f.name)[1]
        finally:
            os.remove(f.name)

    def test_suite_without_result_line_is_missing(self):
        miss = pg.missing_suites(["test_a", "test_b", "test_c"], self._found())
        self.assertEqual(1, len(miss))
        self.assertTrue(miss[0].startswith("test_b "))

    def test_all_present(self):
        self.assertEqual([], pg.missing_suites(["test_a", "test_c"], self._found()))




class ShortSuites(unittest.TestCase):
    """선언한 시험보다 적게 돈 스위트를 잡는다 (12-23)."""

    def run_case(self, marker):
        import parallel_gdunit as pg
        with tempfile.TemporaryDirectory() as d:
            os.makedirs(os.path.join(d, "tests"))
            with open(os.path.join(d, "tests", "test_a.gd"), "w", encoding="utf-8") as f:
                f.write("func test_one() -> void:\n\tpass\n\nfunc test_two(timeout := 10) -> void:\n\tpass\n")
            stage = os.path.join(d, pg.CASE_STAGE)
            os.makedirs(os.path.dirname(stage))
            with open(stage, "w", encoding="utf-8") as f:
                f.write("# HH_CASE_SNAPSHOT" if marker else "")
            log = os.path.join(d, "log.txt")
            with open(log, "w", encoding="utf-8") as f:
                f.write("  res://tests/test_a.gd > test_one PASSED 2ms\n  res://tests/test_a.gd > test_one PASSED 2ms\n")
            return pg.short_suites(["test_a"], [log], d)

    def test_repeat_does_not_count(self):
        bad, strict = self.run_case(True)
        self.assertTrue(strict)
        self.assertEqual(len(bad), 1)
        self.assertIn("test_two", bad[0])

    def test_old_code_only_warns(self):
        bad, strict = self.run_case(False)
        self.assertFalse(strict)


if __name__ == "__main__":
    unittest.main()
