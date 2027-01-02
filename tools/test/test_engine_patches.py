"""엔진 패치 넣기 시험 (40): 넣기·다시 넣기·되돌리기·안 맞으면 그대로. python -m unittest tools/test/test_engine_patches.py"""
import contextlib
import io
import os
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "build", "engine"))
import apply_patches as ap  # noqa: E402

PATCH = "설명 줄\n\n--- a/m/x.cpp\n+++ b/m/x.cpp\n@@ -1,3 +1,4 @@\n one\n-two\n+TWO\n+more\n three\n"


class EnginePatches(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        root = Path(self.tmp.name)
        self.src, self.patches = root / "src", root / "patches"
        (self.src / "m").mkdir(parents=True)
        self.patches.mkdir()
        self.file = self.src / "m" / "x.cpp"
        self.file.write_bytes(b"one\ntwo\nthree\n")
        (self.patches / "0001.patch").write_bytes(PATCH.replace("\n", "\r\n").encode("utf-8"))  # 윈도우에서 받은 패치도

    def tearDown(self):
        self.tmp.cleanup()

    def run_it(self, undo=False):
        with contextlib.redirect_stdout(io.StringIO()):
            return ap.run(self.src, undo, self.patches)

    def test_apply_twice_then_undo(self):
        self.assertEqual(self.run_it(), ["0001.patch"])
        self.assertEqual(self.file.read_bytes(), b"one\nTWO\nmore\nthree\n")
        self.assertEqual(self.run_it(), [])
        self.assertEqual(self.run_it(undo=True), ["0001.patch"])
        self.assertEqual(self.file.read_bytes(), b"one\ntwo\nthree\n")

    def test_wrong_source_is_left_alone(self):
        self.file.write_bytes(b"other\n")
        with self.assertRaises(SystemExit):
            self.run_it()
        self.assertEqual(self.file.read_bytes(), b"other\n")

    def test_real_patches_are_listed(self):
        self.assertTrue(list(ap.PATCHES.glob("*.patch")))


if __name__ == "__main__":
    unittest.main()
