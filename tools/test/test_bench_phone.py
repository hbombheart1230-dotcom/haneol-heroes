"""폰 측정 판 세기 회귀 시험 (12-20): 모의 ADB로 1/3(중간에 앱 꺼짐)과 3/3(부속 파일 6개).
python -m unittest tools/test/test_bench_phone.py"""
import argparse
import io
import os
import sys
import tempfile
import unittest
from contextlib import redirect_stdout
from pathlib import Path

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "bench"))
import bench_check  # noqa: E402
import bench_phone  # noqa: E402

STAGES = "hansan_1592,manchuria_395,chochungdo"


def csv(n, stage):
    return (f"# bench start_unix=100 end_unix=200 stage={stage} run={n} end=WIN\n"
            f"# hero=x stage={stage}\nsum,10.0,20.0,30.0,600,2\n")


class FakeAdb(bench_phone.Adb):
    """폰 흉내: files/bench 안 파일, 앱 살아 있음 여부. bench_phone.run이 부르는 명령만."""

    def __init__(self, files, alive=True):
        self.files, self.alive = files, alive

    def run(self, *args, data=None, check=True):
        a = list(args)
        if a == ["devices"]:
            return "List of devices attached\nX\tdevice\n"
        if a == ["get-state"]:
            return "device\n"
        if a[:2] == ["shell", "pidof"]:
            return "123\n" if self.alive else ""
        if a[:2] == ["shell", "cmd"]:
            return "com.haneol.heroes.bench/.Main\n"
        if a[:1] == ["exec-out"] and a[3] == "ls":
            return "\n".join(self.files) + "\n"
        if a[:1] == ["exec-out"] and a[3] == "cat":
            return self.files.get(a[4].split("/")[-1], "")
        return ""


def args(out):
    return argparse.Namespace(adb="adb", serial=None, no_install=True, stages=STAGES, difficulty="normal", runs=1, limit=1,
                              tog="", split=True, every=0.0, out=str(out))


class BenchPhoneTest(unittest.TestCase):
    def go(self, fake):
        with tempfile.TemporaryDirectory() as tmp:
            out = Path(tmp) / "run"
            bench_phone.Adb = lambda *_a, **_k: fake
            bench_phone.find_adb = lambda _x: "adb"
            buf = io.StringIO()
            with redirect_stdout(buf):
                rc = bench_phone.run(args(out))
            return rc, (out / "report.md").read_text(encoding="utf-8"), buf.getvalue()

    def test_one_of_three_is_incomplete(self):
        files = {"01_hansan_1592_normal.csv": csv(1, "hansan_1592"), "01_hansan_1592_normal_split.csv": "x",
                 "01_hansan_1592_normal_drawby.csv": "x"}
        rc, md, said = self.go(FakeAdb(files, alive=False))
        self.assertEqual(rc, 1)
        self.assertTrue(md.startswith("**미완료** 1/3판"), md[:80])
        self.assertIn("빠진 판: 2(manchuria_395), 3(chochungdo)", md)
        self.assertIn("앱이 꺼졌음", md)
        self.assertIn("미완료 1/3판", said)

    def test_three_of_three_with_six_side_files(self):
        files = {"done": "3"}
        for n, st in bench_check.plan(STAGES, 1):
            base = f"{n:02d}_{st}_normal"
            files[base + ".csv"] = csv(n, st)
            files[base + "_split.csv"] = "x"
            files[base + "_drawby.csv"] = "x"
        rc, md, said = self.go(FakeAdb(files))
        self.assertEqual(rc, 0)
        self.assertTrue(md.startswith("**완료** 3/3판"), md[:80])
        self.assertIn("완료 3/3판", said)

    def test_duplicate_and_wrong_stage(self):
        logs = {"01_a.csv": {"meta": {"run": "1", "stage": "hansan_1592"}, "sum": [{"frames": 10}]},
                "01_b.csv": {"meta": {"run": "1", "stage": "hansan_1592"}, "sum": [{"frames": 10}]},
                "02_c.csv": {"meta": {"run": "2", "stage": "chochungdo"}, "sum": [{"frames": 0}]}}
        c = bench_check.check(bench_check.plan("hansan_1592,manchuria_395", 1), logs, "2")
        self.assertFalse(c["ok"])
        text = "; ".join(c["problems"])
        self.assertIn("판 1 겹침", text)
        self.assertIn("판 2 전장 어긋남", text)
        self.assertIn("판 2 유효 프레임 0", text)

    def test_unique_out_never_reuses_a_full_folder(self):
        with tempfile.TemporaryDirectory() as tmp:
            base = Path(tmp) / "run"
            base.mkdir()
            (base / "old.csv").write_text("x")
            self.assertEqual(bench_check.unique_out(base).name, "run_2")


if __name__ == "__main__":
    unittest.main()
