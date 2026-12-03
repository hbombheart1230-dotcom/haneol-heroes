#!/usr/bin/env python3
"""우두머리 장면 측정 (BenchBoss 앱): 설치(-r) → 켜기 → done까지 → 꺼내기 → 표. 앱은 bench_phone build --loop BenchBoss.
  python tools/bench/bench_scene_phone.py <apk> <out 폴더>   |   ... --table <폴더> [<폴더> ...]
"""
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import bench_phone as bp


def run(apk: str, out: Path) -> None:
    adb = bp.Adb(bp.find_adb(None))
    print(adb.run("install", "-r", apk).strip())  # uninstall은 하지 않는다
    adb.run("shell", "am", "force-stop", bp.BENCH_PKG)
    adb.run("shell", f"run-as {bp.BENCH_PKG} sh -c 'rm -rf files/bench && mkdir -p files/bench'")
    out.mkdir(parents=True, exist_ok=True)
    adb.run("shell", "input", "keyevent", "KEYCODE_WAKEUP", check=False)
    adb.run("logcat", "-c", check=False)
    heat = [bp.sample_heat(adb)]
    activity = adb.run("shell", "cmd", "package", "resolve-activity", "--brief", bp.BENCH_PKG).split()[-1]
    adb.run("shell", "am", "start", "-n", activity)
    deadline = time.time() + 600
    while time.time() < deadline:
        time.sleep(10)
        if "done" in adb.run("exec-out", "run-as", bp.BENCH_PKG, "ls", "files/bench", check=False).split():
            break
        if not adb.run("shell", "pidof", bp.BENCH_PKG, check=False).strip():
            print("앱이 꺼졌음")
            break
    heat.append(bp.sample_heat(adb))
    log = adb.run("logcat", "-d", "-s", "godot:V", "AndroidRuntime:E", check=False)
    (out / "logcat.txt").write_text(log, encoding="utf-8")
    names = bp.pull(adb, bp.BENCH_PKG, "files/bench", out)
    adb.run("shell", "am", "force-stop", bp.BENCH_PKG, check=False)
    print(f"{len(names)} files → {out}; temp {heat[0]['temp_c']} → {heat[-1]['temp_c']}, status {heat[-1]['status']}")


def table(folders) -> None:
    sys.stdout.reconfigure(encoding="utf-8")

    def pct(v, q):
        v = sorted(v)
        return v[int(q * (len(v) - 1))] if v else 0.0

    for folder in folders:
        rows, peaks = [], []
        for p in sorted(Path(folder).glob("*_split.csv")):
            L = p.read_text(encoding="utf-8").splitlines()
            peaks.append(int(L[0].split("max_alive=")[1].split()[0]))
            cols = L[1][2:].split(",")
            rows += [dict(zip(cols, map(float, x.split(",")))) for x in L[2:] if x]
        ms = [r["ms"] for r in rows]
        crowd = [r for r in rows if r["alive"] >= 22]
        mean = lambda rs, k: sum(r[k] for r in rs) / max(len(rs), 1)
        print(f"== {folder}: 판 {len(peaks)}, 프레임 {len(ms)}, 최대 적 {min(peaks)}~{max(peaks)}")
        print("  p50 %.1f p95 %.1f p99 %.1f 최악 %.0f | 25ms+ %d (%.1f%%) 50ms+ %d" % (
            pct(ms, .5), pct(ms, .95), pct(ms, .99), max(ms), sum(m > 25 for m in ms),
            100.0 * sum(m > 25 for m in ms) / len(ms), sum(m > 50 for m in ms)))
        print("  적 22+ 프레임 %d: ms %.1f 걸음 %.1f | " % (len(crowd), mean(crowd, "ms"), mean(crowd, "steps"))
              + " ".join("%s=%.1f" % (k, mean(crowd, k)) for k in
                         "ph_combat ph_shot ph_other draw_combat draw_fx draw_world render".split()))


if __name__ == "__main__":
    if sys.argv[1] == "--table":
        table(sys.argv[2:])
    else:
        run(sys.argv[1], Path(sys.argv[2]))
