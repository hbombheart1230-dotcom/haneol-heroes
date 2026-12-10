"""gdunit_lock·tiers 시험: python -m unittest tools/test/test_gdunit_lock.py"""
import os, subprocess, sys, tempfile, time, unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gdunit_lock, tiers  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))


class LockTest(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.mkdtemp()
        self.path = os.path.join(self.dir, "gdunit.lock")
        self.stop = os.path.join(self.dir, "gdunit.stop")

    def mk(self, **kw):
        return gdunit_lock.Lock("t", "x", path=self.path, stop_file=self.stop, parent_pid=os.getpid(), log=lambda *_: None, **kw)

    def test_second_taker_cannot_overwrite(self):
        a = self.mk()
        a.acquire()
        before = self._text()
        with self.assertRaises(SystemExit):
            self.mk().acquire()
        self.assertEqual(self._text(), before)  # 남이 덮어쓰지 못했다
        a.release()
        self.assertFalse(os.path.exists(self.path))

    def test_only_my_pid_lock_is_removed(self):
        a = self.mk()
        a.acquire()
        with open(self.path, "w") as f:  # 다른 프로세스가 잠금을 넘겨받았다
            f.write("other pid=99999999 until=%d\n" % (time.time() + 999))
        a.release()
        self.assertTrue(os.path.exists(self.path))  # 남의 잠금은 안 지운다

    def test_stale_lock_with_no_gdunit_is_taken_over(self):
        with open(self.path, "w") as f:
            f.write("old pid=1 until=%d\n" % (time.time() - 99999))
        orig = gdunit_lock.gdunit_running
        gdunit_lock.gdunit_running = lambda: 0
        try:
            a = self.mk()
            a.acquire()
            self.assertTrue(a.owned_by_me())
            a.release()
        finally:
            gdunit_lock.gdunit_running = orig

    def test_fresh_lock_is_not_taken_over(self):
        with open(self.path, "w") as f:
            f.write("old pid=1 until=%d\n" % (time.time() + 999))
        with self.assertRaises(SystemExit):
            self.mk().acquire()

    def test_stop_file_and_orphan_request_stop(self):
        a = self.mk()
        self.assertFalse(a.should_stop())
        open(self.stop, "w").close()
        self.assertTrue(a.should_stop())
        os.remove(self.stop)
        p = subprocess.Popen([sys.executable, "-c", "pass"])
        p.wait()
        b = gdunit_lock.Lock("t", "x", path=self.path, stop_file=self.stop, parent_pid=p.pid)
        self.assertTrue(b.orphaned())  # 부모(이미 끝난 프로세스)가 없다

    def test_hhmm_until_is_not_mistaken_for_a_unix_time(self):
        """통합 보고: until=11:04 (시:분)을 유닉스초 11로 읽어 살아 있는 남의 잠금을 지웠다."""
        now = time.mktime((2026, 11, 27, 10, 45, 0, 0, 0, -1))
        self.assertAlmostEqual(gdunit_lock.parse_until("x until=11:04 started=10:44", now), now + 19 * 60, delta=1)
        self.assertAlmostEqual(gdunit_lock.parse_until("x until=00:10", now), now - (10 * 3600 + 35 * 60), delta=1)  # 오늘 00:10
        self.assertIsNone(gdunit_lock.parse_until("until=soon", now))
        self.assertEqual(gdunit_lock.parse_until("pid=5 until=1795744035", now), 1795744035)
        with open(self.path, "w") as f:
            f.write("formation session until=%s started=x\n" % time.strftime("%H:%M", time.localtime(time.time() + 600)))
        gdunit_lock.gdunit_running, orig = (lambda: 0), gdunit_lock.gdunit_running
        try:
            a = self.mk()
            self.assertFalse(a._stale())  # 기한 안 (HH:MM)
            with open(self.path, "w") as f:
                f.write("formation session until=garbage\n")
            self.assertFalse(a._stale())  # 못 읽으면 살아 있음
            with open(self.path, "w") as f:
                f.write("x pid=%d until=%d\n" % (os.getpid(), time.time() - 99999))
            self.assertFalse(a._stale())  # 기한은 지났어도 적힌 pid가 살아 있다
        finally:
            gdunit_lock.gdunit_running = orig

    def _dead_pid(self):
        p = subprocess.Popen([sys.executable, "-c", "pass"])
        p.wait()
        return p.pid

    def _write_aged(self, text, age):
        with open(self.path, "w") as f:
            f.write(text)
        t = time.time() - age
        os.utime(self.path, (t, t))

    def test_dead_tool_lock_is_cleared_before_its_until(self):
        """2026-11-29: 죽은 parallel_gdunit가 until까지 잠금을 쥐어 모든 세션이 1시간 반 멈췄다."""
        dead = self._dead_pid()
        fresh_until = time.time() + 7000
        orig = gdunit_lock.godot_tests_running
        try:
            gdunit_lock.godot_tests_running = lambda: 0
            a = self.mk()
            self._write_aged("parallel_gdunit (full 4) t pid=%d until=%d by=gdunit_lock\n" % (dead, fresh_until), 300)
            self.assertTrue(a._stale())  # 도구 잠금 + pid 죽음 + 5분 묵음 → 바로 치운다
            self._write_aged("parallel_gdunit (full 4) t pid=%d until=%d by=gdunit_lock\n" % (dead, fresh_until), 10)
            self.assertFalse(a._stale())  # 막 쓰인 잠금은 아직 둔다
            self._write_aged("parallel_gdunit (full 4) t pid=%d until=%d by=gdunit_lock\n" % (os.getpid(), fresh_until), 300)
            self.assertFalse(a._stale())  # 쥔 pid가 살아 있다
            self._write_aged("bake session pid=%d until=%d\n" % (dead, fresh_until), 300)
            self.assertFalse(a._stale())  # 손 잠금은 표지가 없으니 until 규칙 그대로
            self._write_aged("bake session pid=%d until=%d note=by=gdunit_lockish\n" % (dead, fresh_until), 300)
            self.assertFalse(a._stale())  # 표지는 낱말 하나로 맞아야 한다
            gdunit_lock.godot_tests_running = lambda: 1
            self._write_aged("parallel_gdunit (full 4) t pid=%d until=%d by=gdunit_lock\n" % (dead, fresh_until), 300)
            self.assertFalse(a._stale())  # Godot 시험이 아직 돈다
            gdunit_lock.godot_tests_running = lambda: 0
            a.acquire()  # 기다리는 쪽이 실제로 치우고 잡는다
            self.assertTrue(a.owned_by_me())
            self.assertIn("by=gdunit_lock", self._text().split())
            a.release()
        finally:
            gdunit_lock.godot_tests_running = orig

    def _text(self):
        with open(self.path) as f:
            return f.read()

    def test_clear_removes_only_the_lock_it_judged(self):
        """Codex 8fedb50f·610c351e: 대기자 A가 낡은 잠금을 보고 → B가 치우고 새로 잡고 → A가 늦게 치우러 오면
        B의 살아 있는 잠금을 지우거나 옮기면 안 된다. 문지기를 쥔 다른 대기자가 있으면 손대지 않는다."""
        dead = self._dead_pid()
        old = "old pid=%d until=1 by=gdunit_lock\n" % dead
        orig = gdunit_lock.godot_tests_running
        gdunit_lock.godot_tests_running = lambda: 0
        try:
            a, b = self.mk(), self.mk()
            self._write_aged(old, 300)
            judged_by_a = a._stale_text()
            self.assertEqual(judged_by_a, old)  # A가 낡았다고 봤다
            self.assertTrue(b._clear(b._stale_text()))  # B가 먼저 치우고
            self.assertTrue(b._try_create())  # 새로 잡았다
            live = self._text()
            self.assertFalse(a._clear(judged_by_a))  # A의 늦은 치우기는 실패하고
            self.assertEqual(self._text(), live)  # B의 잠금은 그대로 제자리에
            self.assertEqual(sorted(os.listdir(self.dir)), ["gdunit.lock"])  # 문지기·찌꺼기가 남지 않는다
            os.remove(self.path)
            self._write_aged(old, 300)
            guard = self.path + ".clearing"
            with open(guard, "w") as f:
                f.write("pid=%d x\n" % dead)  # 다른 대기자가 치우다가 죽었다 (또는 멈춰 있다)
            t = time.time() - 3600
            os.utime(guard, (t, t))
            self.assertFalse(a._clear(old))  # 오래됐어도 남의 문지기는 걷지 않는다 (Codex b9b330e5)
            self.assertEqual(self._text(), old)
            self.assertTrue(os.path.exists(guard))
            with self.assertRaises(SystemExit) as cm:
                a.acquire()  # 기다림이 끝나면 남은 문지기를 알린다
            self.assertIn("gdunit.lock.clearing", str(cm.exception))
            os.remove(guard)  # 사람이 지웠다
            self.assertTrue(a._clear(old))
            self.assertEqual(os.listdir(self.dir), [])
            self.assertFalse(a._clear(old))  # 잠금이 없으면 아무것도 안 한다
        finally:
            gdunit_lock.godot_tests_running = orig

    @unittest.skipUnless(sys.platform == "win32", "Windows 프로세스 조회")
    def test_process_lookup_failure_counts_as_running(self):
        class R:
            def __init__(self, code, out):
                self.returncode, self.stdout = code, out
        orig = gdunit_lock.subprocess.run
        try:
            for r in (R(1, ""), R(0, ""), R(0, "oops"), R(1, "0")):
                gdunit_lock.subprocess.run = lambda *a, r=r, **k: r
                self.assertGreater(gdunit_lock.godot_tests_running(), 0)
                self.assertGreater(gdunit_lock.gdunit_running(), 0)
            gdunit_lock.subprocess.run = lambda *a, **k: R(0, "0\r\n")
            self.assertEqual(gdunit_lock.godot_tests_running(), 0)
        finally:
            gdunit_lock.subprocess.run = orig

    def test_kill_tree_ends_the_child(self):
        p = subprocess.Popen([sys.executable, "-c", "import time; time.sleep(60)"])
        gdunit_lock.kill_tree(p.pid)
        p.wait(timeout=10)
        self.assertIsNotNone(p.returncode)


class TierTest(unittest.TestCase):
    def test_tier_lists_name_existing_suites_without_overlap_issues(self):
        t = tiers.load()
        suites = set(tiers.all_suites(ROOT))
        for key in ("fast", "sim"):
            for s in t[key]:
                self.assertIn(s, suites, "tiers.json의 %s에 없는 스위트 %s" % (key, s))

    def test_full_is_everything_and_tiers_are_nested(self):
        suites = tiers.all_suites(ROOT)
        self.assertEqual(tiers.select("full", ROOT), suites)
        fast = set(tiers.select("fast", ROOT))
        rel = set(tiers.select("related", ROOT, base="HEAD"))
        sim = set(tiers.select("sim", ROOT, base="HEAD"))
        self.assertTrue(fast <= rel <= sim <= set(suites))

    def test_related_picks_suites_that_mention_the_changed_file(self):
        suites = ["test_a", "test_b"]
        words = tiers.stems(ROOT, ["scripts/ui/hero_badge.gd", "tools/x.py", "README.md"])
        self.assertIn("hero_badge", words)
        self.assertIn("HeroBadge", words)
        self.assertNotIn("x", words)
        self.assertEqual(suites, suites)


class SplitTest(unittest.TestCase):
    def test_separate_pairs_never_share_a_shard(self):
        import parallel_gdunit as pg
        suites = ["a", "b", "c", "d", "e"]
        times = {"a": 50, "b": 40, "c": 30, "d": 20, "e": 10}
        for n in (2, 3, 4):
            bins = pg.split(suites, times, n, [["a", "b"]])
            for b in bins:
                self.assertFalse("a" in b[1] and "b" in b[1], "n=%d: %s" % (n, bins))
            self.assertEqual(sorted(x for b in bins for x in b[1]), suites)
        one = pg.split(suites, times, 1, [["a", "b"]])  # 조각이 하나면 어쩔 수 없다
        self.assertEqual(len(one[0][1]), 5)

    def test_known_order_dependence_pair_is_listed(self):
        self.assertIn(["test_difficulty", "test_upgrade_readout"], tiers.load()["separate"])


if __name__ == "__main__":
    unittest.main()
