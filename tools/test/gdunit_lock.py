"""gdUnit 전체 시험 잠금과 프로세스 정리 (통합 세션의 run_full 스크립트 규칙을 파이썬으로).

잠금 파일 한 줄: `<주인> <내용> <시각> pid=<pid> until=<epoch> ...`
 - 한 번에 하나만 만든다 (O_EXCL). 동시에 둘이 잡을 수 없다.
 - 자기 pid가 적힌 잠금만 지운다 (멈춘 남의 프로세스가 나중에 남의 잠금을 지우거나 덮어쓰지 않게).
 - 남의 잠금은 until(유닉스초·HH:MM)을 읽을 수 있고 30분 넘게 지났고 잠금에 적힌 pid가 죽었고 gdUnit 프로세스가 하나도 없을 때만 치운다. 못 읽으면 살아 있다고 본다.
 - 빠른 걷기: 이 도구가 쓴 잠금(`by=gdunit_lock` 표지)만, 적힌 pid가 죽었고 파일이 2분 넘게 묵었고 Godot 시험 프로세스가 없으면 기한을 기다리지 않고 치운다 (죽은 실행이 잠금을 2시간 넘게 쥐고 모두를 멈춘 일, 2026-11-29). 손으로 쓴 잠금(굽기·내보내기 등)은 위 규칙 그대로.
 - 부모 셸이 죽으면(고아) 스스로 끝낸다. 끝날 때 Godot 자식 나무를 taskkill /T로 다 끝낸다.
 - STOP 파일이 생기면 몇 초 안에 멈춘다.
"""
import os, re, subprocess, sys, threading, time

HOLD_SECS = 7800  # 한 번 잡는 기한 (until)
STALE_SECS = 1800
BEAT_SECS = 600
DEAD_PID_SECS = 120  # 도구 잠금의 pid가 죽었을 때 이만큼 묵으면 낡은 것 (막 쓰고 죽은 직후 오판을 피할 여유)
TOOL_MARK = "by=gdunit_lock"


def _read(path):
    with open(path, encoding="utf-8", errors="replace") as f:
        return f.read()


def _age(path):
    try:
        return time.time() - os.path.getmtime(path)
    except OSError:
        return 0.0


def parse_until(txt, now=None):
    """잠금 글의 until을 유닉스초로. 유닉스초(9자리 이상)와 HH:MM(오늘 그 시각, 12시간 넘게 앞이면 어제) 둘 다 읽는다. 못 읽으면 None."""
    now = time.time() if now is None else now
    m = re.search(r"until=(\d{9,})", txt)
    if m:
        return int(m.group(1))
    m = re.search(r"until=(\d{1,2}):(\d{2})", txt)
    if m:
        lt = time.localtime(now)
        t = time.mktime((lt.tm_year, lt.tm_mon, lt.tm_mday, int(m.group(1)), int(m.group(2)), 0, 0, 0, -1))
        return t - 86400 if t - now > 43200 else t
    return None


def default_lock():
    return os.path.join(os.environ.get("HH_MAIN_REPO", r"C:\Haneol-Heroes"), "build", "gdunit.lock")


def pid_alive(pid):
    if sys.platform == "win32":
        import ctypes
        k = ctypes.windll.kernel32
        h = k.OpenProcess(0x00100000, False, pid)  # SYNCHRONIZE
        if not h:
            return False
        alive = k.WaitForSingleObject(h, 0) == 0x102  # WAIT_TIMEOUT
        k.CloseHandle(h)
        return alive
    try:
        os.kill(pid, 0)
        return True
    except OSError:
        return False


def kill_tree(pid):
    """프로세스와 그 자식 나무를 모두 끝낸다."""
    if sys.platform == "win32":
        subprocess.run(["taskkill", "/PID", str(pid), "/T", "/F"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    else:
        try:
            os.kill(pid, 9)
        except OSError:
            pass


UNKNOWN = 1 << 30  # 프로세스를 셀 수 없을 때 — '돌고 있음'으로 본다 (실패하면 닫힌 쪽)


def _count_godot(pattern):
    """명령줄이 pattern에 맞는 Godot 프로세스 수. 조회가 실패하거나 읽을 수 없으면 UNKNOWN. win32 밖에서는 0."""
    if sys.platform != "win32":
        return 0
    ps = ("@(Get-CimInstance Win32_Process -Filter \"Name like 'Godot%%'\" -ErrorAction Stop | "
          "Where-Object { $_.CommandLine -match '%s' }).Count" % pattern)
    try:
        r = subprocess.run(["powershell", "-NoProfile", "-Command", ps], capture_output=True, text=True, timeout=60)
    except (OSError, subprocess.SubprocessError):
        return UNKNOWN
    out = (r.stdout or "").strip()
    if r.returncode != 0 or not re.fullmatch(r"\d+", out):
        return UNKNOWN
    return int(out)


def godot_tests_running():
    """GdUnit(GdUnitCmdTool 포함)이나 res://tests를 돌리는 Godot 프로세스 수 (빠른 걷기 전에 본다)."""
    return _count_godot("GdUnit|res://tests")


def gdunit_running():
    """GdUnitCmdTool을 돌리는 Godot 프로세스 수 (남의 잠금이 정말 죽은 것인지 볼 때)."""
    return _count_godot("GdUnitCmdTool")


class Lock:
    """with Lock(...) as lock: ... — lock.should_stop()이 참이면 일을 멈추고 정리한다."""

    def __init__(self, owner, note, path=None, stop_file=None, wait_secs=0, parent_pid=None, log=print):
        self.owner = owner
        self.note = note
        self.path = path or default_lock()
        self.stop_file = stop_file or os.path.join(os.path.dirname(self.path), "gdunit.stop")
        self.wait_secs = wait_secs
        self.parent = parent_pid if parent_pid is not None else os.getppid()
        self.log = log
        self.mine = False
        self._beat = None
        self._done = threading.Event()

    # --- 멈춤 요청 ---
    def orphaned(self):
        return self.parent > 0 and not pid_alive(self.parent)

    def should_stop(self):
        return os.path.exists(self.stop_file) or self.orphaned()

    # --- 잠금 ---
    def line(self):
        until = int(time.time()) + HOLD_SECS
        return "%s %s %s pid=%d until=%d %s" % (self.owner, self.note, time.strftime("%Y-%m-%dT%H:%M:%S"), os.getpid(), until, TOOL_MARK)

    def owned_by_me(self):
        try:
            return "pid=%d " % os.getpid() in _read(self.path) + " "
        except OSError:
            return False

    def _try_create(self):
        try:
            fd = os.open(self.path, os.O_CREAT | os.O_EXCL | os.O_WRONLY)
        except FileExistsError:
            return False
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            f.write(self.line() + "\n")
        return True

    def _stale(self):
        return self._stale_text() is not None

    def _stale_text(self):
        """남의 잠금이 정말 죽었으면 그 글을, 아니면 None. 읽을 수 없거나 조금이라도 의심스러우면 '살아 있음'이다."""
        try:
            txt = _read(self.path)
        except OSError:
            return None
        return txt if self._judge(txt) else None

    def _judge(self, txt):
        m = re.search(r"(?<![\w])pid=(\d+)", txt)
        if m and TOOL_MARK in txt.split() and not pid_alive(int(m.group(1))) and _age(self.path) > DEAD_PID_SECS:
            return godot_tests_running() == 0  # 도구 잠금, 쥔 실행이 죽었다 — 기한을 기다리지 않는다
        until = parse_until(txt)
        if until is None or time.time() - until <= STALE_SECS:
            return False  # 기한을 못 읽거나 아직 기한 안 (30분 여유 포함)
        m = re.search(r"(?<![\w])pid=(\d+)", txt)
        if m and pid_alive(int(m.group(1))):
            return False  # 잠금을 쥔 프로세스가 살아 있다
        return gdunit_running() == 0

    def acquire(self):
        os.makedirs(os.path.dirname(self.path), exist_ok=True)
        t_end = time.time() + self.wait_secs
        while True:
            if self.should_stop():
                raise SystemExit("멈춤 요청 (STOP 파일 또는 부모 종료)")
            if self._try_create():
                self.mine = True
                break
            judged = self._stale_text()
            if judged is not None:
                if self._clear(judged):
                    self.log("낡은 잠금을 치웠다: %s" % judged.strip())
                    continue
                # 못 치웠으면(남의 문지기 등) 아래 기다림·기한으로 간다 — 헛돌지 않는다
            if time.time() >= t_end:
                txt = _read(self.path).strip() if os.path.exists(self.path) else "?"
                guard = self.path + ".clearing"
                if os.path.exists(guard):
                    txt += "\n치우기 문지기가 남아 있다 (%s: %s) — 그 pid가 죽었으면 손으로 지운다" % (guard, _read(guard).strip())
                raise SystemExit("gdunit.lock이 잠겨 있다: %s\n(기다리려면 --wait-minutes N)" % txt)
            time.sleep(5)
        self._beat = threading.Thread(target=self._heartbeat, daemon=True)
        self._beat.start()

    def _clear(self, judged):
        """낡다고 본 바로 그 잠금만 치운다. 치우는 일은 O_EXCL 문지기 파일(<잠금>.clearing)을 잡은 한 대기자만 하고,
        문지기 안에서 글을 다시 읽어 판단한 글과 같고 여전히 낡았을 때만 지운다. 잠금 경로 자체는 옮기지 않는다 —
        낡은 잠금이 있는 동안에는 아무도 새로 잡을 수 없고(O_EXCL), 남의 잠금을 지우는 쪽은 문지기를 쥔 하나뿐이다.
        문지기는 저절로 걷지 않는다 (Codex b9b330e5: 오래됐다고 걷으면 멈춰 있던 주인이 깨어나 새 잠금을 지운다).
        쥔 채 죽은 문지기가 남으면 빠른 걷기만 멈추고, 기다림이 끝날 때 그 파일을 알린다 — 사람이 지운다.
        남은 틈: 이 문지기를 모르는 옛 gdunit_lock.py 복사본(다른 워크트리)은 예전처럼 문지기 없이 지운다 (예전부터 있던 경쟁)."""
        guard = self.path + ".clearing"
        mark = "pid=%d %s\n" % (os.getpid(), time.strftime("%Y-%m-%dT%H:%M:%S"))
        try:
            fd = os.open(guard, os.O_CREAT | os.O_EXCL | os.O_WRONLY)
        except OSError:
            return False  # 다른 대기자가 치우는 중이거나 (죽었으면) 사람이 걷을 때까지 둔다
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            f.write(mark)
        try:
            try:
                txt = _read(self.path)
            except OSError:
                return False  # 이미 없다 (주인이 풀었다)
            if txt != judged or not self._judge(txt):
                return False  # 그사이 바뀌었다 — 손대지 않는다
            try:
                os.remove(self.path)
            except OSError:
                return False
            return True
        finally:
            try:
                if _read(guard) == mark:  # 내 문지기만 지운다
                    os.remove(guard)
            except OSError:
                pass

    def _heartbeat(self):
        while not self._done.wait(BEAT_SECS):
            if self.owned_by_me():
                try:
                    with open(self.path, "w", encoding="utf-8") as f:
                        f.write(self.line() + "\n")
                except OSError:
                    pass

    def release(self):
        self._done.set()
        if self.mine and self.owned_by_me():
            try:
                os.remove(self.path)
            except OSError:
                pass
        self.mine = False

    def __enter__(self):
        self.acquire()
        return self

    def __exit__(self, *exc):
        self.release()
        return False
