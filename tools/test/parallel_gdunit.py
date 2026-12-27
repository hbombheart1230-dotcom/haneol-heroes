#!/usr/bin/env python3
"""gdUnit 시험을 층(tier)으로 고르고, 여러 Godot 프로세스로 나눠 동시에 돌려 한 요약으로 합친다.

  python tools/test/parallel_gdunit.py --tier full --shards 4 --godot <Godot 콘솔 exe>
  python tools/test/parallel_gdunit.py --tier fast --shards 2 --godot <exe>        # 그림·글·UI·안내 고칠 때
  python tools/test/parallel_gdunit.py --tier related --shards 3 --godot <exe>     # 바뀐 파일 기준 + fast
  python tools/test/parallel_gdunit.py --tier sim --shards 4 --godot <exe>         # 전투 수치·적 행동 (느린 시뮬 포함)

- 층: tools/test/tiers.json (fast·sim 목록), related = git diff(--base 이후 + 아직 커밋 안 한 것)에 나온 파일 이름·class_name을
  쓰는 스위트 + fast. full = 전부 (베타·출시 후보).
- 조각 나누기: 스위트를 tools/test/suite_times.json의 지난 시간으로 무거운 것부터 가장 한가한 조각에 넣는다 (LPT).
  시간표에 없는 새 스위트는 중간값. 한 스위트는 쪼개지 않는다 (가장 긴 스위트가 걸리는 시간이 바닥).
- 프로세스마다 사용자 폴더를 따로 쓴다: APPDATA·LOCALAPPDATA를 <out>/shard_N/ 아래로 돌려 user:// 설정·저장 파일이 겹치지 않는다.
  보고서도 조각마다 따로 (-rd). 첫 한 번 --import로 클래스 목록을 맞춘다 (조각들이 같은 .godot 캐시를 동시에 쓰지 않게).
- 규칙: --remote-debug tcp://127.0.0.1:0. 잠금 build/gdunit.lock 하나를 전체가 쥔다 (gdunit_lock.py: 한 번에 하나 O_EXCL,
  자기 pid 잠금만 지움, 부모 셸이 죽으면 스스로 끝, 끝나면 모든 조각의 Godot 나무 taskkill /T, build/gdunit.stop 파일이 생기면 멈춤).
  잠겨 있으면 멈춘다 (--wait-minutes N이면 기다린다). --ignore-lock 없음.
- 요약: 조각별 걸린 시간, 전체 시험·실패 수, 스위트별 시간 상위, 실패 목록, 결정적 시뮬 줄([boss-sim] 등) 수.
  --update-times를 주면 시간표를 이번 값으로 고친다 (실패가 없고 전체일 때).
- 실패로 친다 (Codex e1fc19a7): 고른 스위트가 없음·조각 수 1 미만, --import 실패, 조각이 --shard-timeout-minutes를 넘김
  (그 조각의 Godot 나무를 끝내고 "시간 넘김"), 조각의 시험 수가 0, 부탁한 스위트가 결과에 없음.
"""
import argparse, collections, json, os, re, signal, subprocess, sys, time

sys.stdout.reconfigure(encoding="utf-8")
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import gdunit_lock, tiers  # noqa: E402

ANSI = re.compile(r"\x1b\[[0-9;]*m")
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
SIM_LINE = re.compile(r"\[(?:boss-sim|stage-sim|growth-sim|hazard-sim|cover-sim|fire-sim|grass-sim)[^\]]*\].*")


def secs(s):
    t = 0.0
    for pat, mul in ((r"(\d+)min", 60), (r"(\d+)s\b", 1), (r"(\d+)ms", 0.001)):
        m = re.search(pat, s or "")
        if m:
            t += mul * int(m.group(1))
    return t


def split(suites, times, n, separate=()):
    """무거운 것부터 가장 한가한 조각에. separate의 쌍은 같은 조각에 두지 않는다 (알려진 순서 의존)."""
    known = sorted(times.values())
    mid = known[len(known) // 2] if known else 1.0
    partners = collections.defaultdict(set)
    for group in separate:
        for g in group:
            partners[g].update(x for x in group if x != g)
    bins = [[0.0, []] for _ in range(n)]
    for s in sorted(suites, key=lambda s: -times.get(s, mid)):
        ok = [b for b in bins if not (partners[s] & set(b[1]))] or bins  # 조각이 하나뿐이면 어쩔 수 없다
        b = min(ok, key=lambda b: b[0])
        b[0] += times.get(s, mid)
        b[1].append(s)
    return bins


def shard_cmd(godot, names, d):
    cmd = [godot, "--headless", "--path", ROOT, "-s", "res://addons/gdUnit4/bin/GdUnitCmdTool.gd"]
    for n in names:
        cmd += ["-a", "res://tests/%s.gd" % n]
    return cmd + ["-c", "--ignoreHeadlessMode", "-rd", os.path.join(d, "reports"), "--remote-debug", "tcp://127.0.0.1:0"]


def cpu_name():
    """러너 CPU 이름: 같은 씨앗도 CPU가 다르면 (AMD·Intel) 싸움이 갈려 짝이 아닐 수 있다 (12-27)."""
    try:
        with open("/proc/cpuinfo", encoding="utf-8") as f:
            for line in f:
                if line.startswith("model name"):
                    return line.split(":", 1)[1].strip()
    except OSError:
        pass
    return os.environ.get("PROCESSOR_IDENTIFIER") or "unknown"


def start_shard(i, names, a):
    d = os.path.join(a.out, "shard_%d" % i)
    for sub in ("roaming", "local", "reports"):
        os.makedirs(os.path.join(d, sub), exist_ok=True)
    env = dict(os.environ, APPDATA=os.path.join(d, "roaming"), LOCALAPPDATA=os.path.join(d, "local"),
               XDG_DATA_HOME=os.path.join(d, "local"), XDG_CONFIG_HOME=os.path.join(d, "roaming"))  # 리눅스(CI)의 user://
    log = os.path.join(d, "log.txt")
    f = open(log, "w", encoding="utf-8", errors="replace")
    f.write("[cpu] %s\n" % cpu_name())  # 기록 첫 줄
    f.flush()
    p = subprocess.Popen(shard_cmd(a.godot, names, d), stdout=f, stderr=subprocess.STDOUT, env=env, cwd=ROOT)
    return {"i": i, "p": p, "f": f, "log": log, "t0": time.time(), "dur": None, "timed_out": False}


def parse(log):
    txt = ANSI.sub("", open(log, encoding="utf-8", errors="replace").read())
    suite = collections.defaultdict(float)
    failed, lines = [], []
    n = 0
    for m in re.finditer(r"res://tests/(\S+?)\.gd > (\S+) (PASSED|FAILED|ERROR|SKIPPED)\s+((?:\d+min )?(?:\d+s )?\d+ms)?", txt):
        n += 1
        suite[m.group(1)] += secs(m.group(4))
        if m.group(3) in ("FAILED", "ERROR"):
            failed.append("%s::%s" % (m.group(1), m.group(2)))
    for m in SIM_LINE.finditer(txt):
        lines.append(m.group(0).strip())
    return n, suite, failed, lines


def missing_suites(requested, found):
    """부탁했는데 결과 줄이 하나도 없는 스위트 (로드·구문 실패로 gdUnit이 빼면 나머지만으로 '통과'가 됐다)."""
    return ["%s 결과 없음 (로드 실패로 빠짐? 로그에서 이 이름을 볼 것)" % s for s in requested if s not in found]


CASE_STAGE = "addons/gdUnit4/src/core/execution/stages/GdUnitTestSuiteExecutionStage.gd"


def short_suites(requested, logs, root):
    """선언한 시험보다 적게 돈 스위트 (12-23: 조용히 빠지던 것). 패치(HH_CASE_SNAPSHOT) 전 코드는 알려진 빠짐이 있어 알림만."""
    ran = collections.defaultdict(set)
    bad = []
    for log in logs:
        txt = ANSI.sub("", open(log, encoding="utf-8", errors="replace").read())
        for m in re.finditer(r"res://tests/(\S+?)\.gd > (test_\w+)\S* (?:PASSED|FAILED|ERROR|SKIPPED)", txt):
            ran[m.group(1)].add(m.group(2))
        bad += ["문법 오류: %s" % m.group(0).strip()[:160] for m in re.finditer(r"(?:Parse|Compile) Error:[^\n]*", txt)][:3]
    for s in requested:
        path = os.path.join(root, "tests", s + ".gd")
        if not os.path.isfile(path):
            continue
        declared = set(re.findall(r"(?m)^func (test_\w+)\s*\(", open(path, encoding="utf-8").read()))
        if len(ran.get(s, set()) & declared) < len(declared):
            bad.append("%s: 선언 %d개 가운데 %d개만 돎 (%s …)" % (s, len(declared), len(ran.get(s, set()) & declared),
                       ", ".join(sorted(declared - ran.get(s, set()))[:3])))
    stage = os.path.join(root, CASE_STAGE)
    strict = os.path.isfile(stage) and "HH_CASE_SNAPSHOT" in open(stage, encoding="utf-8").read()
    return bad, strict


def run_all(a, bins, lock):
    """조각을 띄우고 끝나길 기다린다. 멈춤 요청(STOP 파일·부모 종료)이면 모두 정리하고 None."""
    shards = [start_shard(i, b[1], a) for i, b in enumerate(bins) if b[1]]
    try:
        while any(s["dur"] is None for s in shards):
            time.sleep(2)
            for s in shards:
                if s["dur"] is None and s["p"].poll() is not None:
                    s["dur"] = time.time() - s["t0"]
                elif s["dur"] is None and time.time() - s["t0"] > a.shard_timeout_minutes * 60:
                    print("조각 %d 시간 넘김 (%.1f분) — 그 조각을 끝낸다" % (s["i"], a.shard_timeout_minutes))
                    gdunit_lock.kill_tree(s["p"].pid)
                    try:
                        s["p"].wait(timeout=30)
                    except subprocess.TimeoutExpired:  # taskkill이 못 끝냈으면 자기 프로세스라도 끝내고 실패로 간다
                        s["p"].kill()
                        print("조각 %d: 나무 끝내기 30초 안에 안 됨 — 직접 끝냄 (남은 자식은 손으로 확인)" % s["i"])
                    s["dur"] = time.time() - s["t0"]
                    s["timed_out"] = True
            if lock.should_stop():
                print("멈춤 요청 — 조각을 모두 끝낸다")
                return None
        return shards
    finally:
        for s in shards:
            if s["p"].poll() is None:
                gdunit_lock.kill_tree(s["p"].pid)
            s["f"].close()


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--tier", choices=tiers.TIERS, default="full")
    ap.add_argument("--base", default="origin/int/next-m", help="related·sim에서 바뀐 파일을 셀 기준 (git diff base...HEAD)")
    ap.add_argument("--shards", type=int, default=4)
    ap.add_argument("--godot", help="Godot 콘솔 exe (--dry-run이면 없어도 된다)")
    ap.add_argument("--out", default=os.path.join(ROOT, "build", "parallel_gdunit"))
    ap.add_argument("--only", nargs="*", default=[], help="이름에 이 조각이 든 스위트만")
    ap.add_argument("--exact", action="store_true", help="--only를 조각이 아니라 정확한 스위트 이름으로 (CI·작은 줄)")
    ap.add_argument("--no-import", action="store_true")
    ap.add_argument("--update-times", action="store_true")
    ap.add_argument("--shard-timeout-minutes", type=float, default=40.0, help="조각 하나가 이보다 오래 걸리면 끝내고 실패")
    ap.add_argument("--wait-minutes", type=float, default=0.0, help="잠겨 있으면 이만큼 기다린다")
    ap.add_argument("--lock-file", default=None, help="시험용으로 다른 잠금 파일")
    ap.add_argument("--dry-run", action="store_true", help="고른 스위트와 나누기만 보여 주고 돌리지 않는다 (잠금도 안 본다)")
    a = ap.parse_args()
    if not a.dry_run and not a.godot:
        ap.error("--godot가 필요하다")
    if a.shards < 1:
        ap.error("--shards는 1 이상")
    suites = tiers.select(a.tier, ROOT, a.base)
    if a.only:
        suites = [s for s in suites if (s in a.only if a.exact else any(o in s for o in a.only))]
    tpath = os.path.join(HERE, "suite_times.json")
    times = json.load(open(tpath, encoding="utf-8")) if os.path.exists(tpath) else {}
    if not suites:
        print("고른 스위트가 없다 (층 %s, --only %s) — 실패" % (a.tier, a.only))
        sys.exit(1)
    bins = split(suites, times, a.shards, tiers.load().get("separate", []))
    print("층 %s: 스위트 %d개, 예상 %.0fs (한 줄로 돌리면)" % (a.tier, len(suites), sum(times.get(s, 1.0) for s in suites)))
    if a.dry_run:
        for i, b in enumerate(bins):
            print("조각 %d: 예상 %.0fs, 스위트 %d개 (%s ...)" % (i, b[0], len(b[1]), ", ".join(b[1][:3])))
        print("예상 바닥(가장 긴 조각) %.0fs" % max(b[0] for b in bins))
        return
    os.makedirs(a.out, exist_ok=True)
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(143))
    if hasattr(signal, "SIGBREAK"):
        signal.signal(signal.SIGBREAK, lambda *_: sys.exit(143))
    lock = gdunit_lock.Lock("parallel_gdunit", "(%s %d조각)" % (a.tier, a.shards), path=a.lock_file,
                            wait_secs=a.wait_minutes * 60)
    t0 = time.time()
    with lock:
        if not a.no_import:
            imp = subprocess.run([a.godot, "--headless", "--path", ROOT, "--import"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, cwd=ROOT)
            if imp.returncode != 0:
                print("--import 실패 (종료코드 %d) — 시험을 돌리지 않는다" % imp.returncode)
                sys.exit(1)
        t_imp = time.time() - t0
        res = run_all(a, bins, lock)
    if res is None:
        sys.exit(2)
    if not res:
        print("띄운 조각이 없다 — 실패")
        sys.exit(1)
    wall = time.time() - t0
    total, suite_t, failed, sim_lines = 0, collections.defaultdict(float), [], []
    print("조각 %d개, 스위트 %d개, 가져오기 %.0fs, 전체 %.1f분" % (a.shards, len(suites), t_imp, wall / 60))
    for s in sorted(res, key=lambda s: s["i"]):
        n, st, fl, ln = parse(s["log"])
        total += n
        failed += fl
        if s["timed_out"]:
            failed.append("조각 %d 시간 넘김" % s["i"])
        elif n == 0:
            failed.append("조각 %d 시험 0개 (Godot가 시험 전에 멈춤?)" % s["i"])
        else:
            failed += missing_suites(bins[s["i"]][1], st)
        sim_lines += ln
        for k, v in st.items():
            suite_t[k] += v
        print("  조각 %d: 스위트 %d (예상 %.0fs) 시험 %d 걸린 %.0fs 종료코드 %d  %s" % (
            s["i"], len(bins[s["i"]][1]), bins[s["i"]][0], n, s["dur"], s["p"].returncode, s["log"]))
    short, strict = short_suites([n for s in res for n in bins[s["i"]][1]], [s["log"] for s in res], ROOT)
    if strict:
        failed += short
    else:
        for line in short:
            print("  알림(패치 전 코드라 실패로 안 침):", line)
    print("시험 %d개 (실패 %d), 시험 시간 합 %.0fs, 결정적 시뮬 줄 %d" % (total, len(failed), sum(suite_t.values()), len(sim_lines)))
    for f in sorted(failed):
        print("  실패:", f)
    for k, v in sorted(suite_t.items(), key=lambda x: -x[1])[:10]:
        print("  %6.1fs %s" % (v, k))
    with open(os.path.join(a.out, "sim_lines.txt"), "w", encoding="utf-8") as f:
        f.write("\n".join(sorted(sim_lines)) + "\n")
    if a.update_times and a.tier == "full" and not failed:
        json.dump({k: round(v, 1) for k, v in sorted(suite_t.items())}, open(tpath, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
        print("시간표 갱신:", tpath)
    sys.exit(1 if failed or any(s["p"].returncode for s in res) else 0)


if __name__ == "__main__":
    main()
