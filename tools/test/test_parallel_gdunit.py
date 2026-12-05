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


if __name__ == "__main__":
    unittest.main()
