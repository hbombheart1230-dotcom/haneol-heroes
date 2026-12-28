#!/usr/bin/env python3
"""폰 끊김 측정 (PC에서). 측정용 앱은 게임과 다른 이름(com.haneol.heroes.bench)이라 폰의 게임·저장은 건드리지 않는다.

  python tools/bench/bench_phone.py build --godot <godot>            측정용 APK (build/bench/hh-bench.apk)
  python tools/bench/bench_phone.py run [--stages a,b] [--difficulty normal] [--runs 2] [--limit 420]
                                     설치(-r) → 설정 넣기 → 켜기 → 끝날 때까지 온도·클럭 적기 → 꺼내기 → 표
  python tools/bench/bench_phone.py pull [--package com.haneol.heroes] [--dir files/framelog] --out <폴더>
                                     디버그 빌드의 프레임 기록 꺼내기 + 표
  python tools/bench/bench_phone.py report <폴더> [--md 파일]         꺼낸 기록으로 표만
build는 project.godot·export_presets.cfg를 잠깐 바꾸고 끝나면 되돌린다. adb는 --adb, ADB, PATH, 안드로이드 SDK 순으로 찾는다.
"""
import argparse
import os
import re
import shutil
import statistics
import subprocess
import sys
import time
import zipfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bench_check  # noqa: E402  판 대조 (12-20)

ROOT = Path(__file__).resolve().parents[2]
BENCH_PKG = "com.haneol.heroes.bench"
GAME_PKG = "com.haneol.heroes"
APK = ROOT / "build" / "bench" / "hh-bench.apk"
COLS = "t_s ms wave boss alive spawned died draws fx impacts kill_fx node_add node_del physics_steps time_scale choosing paused".split()
FIXED_FPS = True  # build --real-time이면 끔 (예전 방식: 실제 시각대로, 판마다 다른 싸움)
LOAD_S = 2.0  # 판 시작 뒤 이 안의 느린 프레임은 '판 시작'으로 따로 센다


# ---- 측정용 APK ----

def patch_project(text: str) -> str:
    if "run/main_loop_type=" in text:
        raise SystemExit("project.godot에 main_loop_type이 이미 있음")
    return text.replace('run/main_scene=', 'run/main_loop_type="BenchLoop"\nrun/main_scene=', 1)


def patch_presets(text: str) -> str:
    """preset.0 (Android)만: 다른 앱 이름, 봇이 쓰는 tests·tools를 넣는다."""
    head, sep, tail = text.partition("[preset.1]")
    head, n1 = re.subn(r'package/unique_name="[^"]*"', f'package/unique_name="{BENCH_PKG}"', head)
    head, n2 = re.subn(r'package/name="[^"]*"', 'package/name="끊김 측정"', head)
    m = re.search(r'exclude_filter="([^"]*)"', head)
    if n1 != 1 or n2 != 1 or not m:
        raise SystemExit("export_presets.cfg 모양이 예상과 다름")
    keep = [p.strip() for p in m.group(1).split(",") if p.strip() not in ("tests/*", "tools/*")]
    head = head[:m.start(1)] + ", ".join(keep + ["tests/test_*"]) + head[m.end(1):]
    if FIXED_FPS:  # 같은 씨앗 = 같은 판 (12-21): 프레임마다 게임 1/60초, 봇 판단이 실제 시각에 안 흔들림. 프레임 시간은 그대로 실제로 잰다
        if "command_line/extra_args" in head or "[preset.0.options]" not in head:
            raise SystemExit("export_presets.cfg 모양이 예상과 다름 (command_line)")
        head = head.replace("[preset.0.options]\n", '[preset.0.options]\n\ncommand_line/extra_args="--fixed-fps 60 -- fixed=1"\n', 1)
    return head + sep + tail


def release_engine(text: str, template: str) -> str:
    """출시 엔진(android_release.apk)을 디버그 내보내기 자리에: 속도는 출시 빌드, 앱은 debuggable이라 run-as로 기록을 꺼낸다."""
    head, sep, tail = text.partition("[preset.1]")
    head, n = re.subn(r'custom_template/debug="[^"]*"', 'custom_template/debug="%s"' % template, head)
    if n != 1:
        raise SystemExit("custom_template/debug 줄이 없음")
    return head + sep + tail


def build(a) -> None:
    global FIXED_FPS
    FIXED_FPS = not a.real_time
    presets = patch_presets
    if a.release_template:
        t = Path(a.release_template).resolve()
        if not t.is_file():
            raise SystemExit(f"{t} 없음")
        presets = lambda text: release_engine(patch_presets(text), t.as_posix())
    files = {ROOT / "project.godot": patch_project, ROOT / "export_presets.cfg": presets}
    # 지난 build가 중간에 죽어 바꾼 채 남은 것을 '원본'으로 삼지 않게
    if subprocess.run(["git", "-C", str(ROOT), "diff", "--quiet", "HEAD", "--", *map(str, files)]).returncode != 0:
        raise SystemExit("project.godot·export_presets.cfg에 바꾼 것이 있음: git diff로 확인하고 되돌린 뒤 다시")
    saved = {p: p.read_bytes() for p in files}
    shutil.rmtree(ROOT / ".godot" / "exported", ignore_errors=True)  # 낡은 내보내기 캐시
    APK.unlink(missing_ok=True)
    APK.parent.mkdir(parents=True, exist_ok=True)
    try:
        for p, patch in files.items():
            p.write_bytes(patch(saved[p].decode("utf-8")).encode("utf-8"))
        subprocess.run([a.godot, "--headless", "--path", str(ROOT), "--import"], check=True)
        try:  # Godot이 내보내기를 끝내고(DONE) 끝나지 않고 멈추는 일이 있다 (12-20·12-21): 시간이 지나면 끊고 APK가 있으면 그대로 쓴다
            subprocess.run([a.godot, "--headless", "--path", str(ROOT), "--export-debug", "Android", str(APK)], check=True, timeout=a.export_timeout)
        except subprocess.TimeoutExpired:
            print(f"내보내기가 {a.export_timeout}s 안에 안 끝남 — APK가 있으면 그대로 쓴다")
    finally:
        for p, data in saved.items():
            p.write_bytes(data)
    if not APK.exists():
        raise SystemExit("APK가 안 만들어짐")
    try:  # 끊긴 내보내기의 반쪽 APK는 끝의 목차가 없어 열리지 않는다
        zipfile.ZipFile(APK).close()
    except zipfile.BadZipFile:
        raise SystemExit("APK가 덜 써짐 (내보내기 중간에 끊김)")
    print(APK, f"{APK.stat().st_size / 1e6:.0f}MB")


# ---- adb ----

def find_adb(explicit):
    sdk = Path(os.environ.get("LOCALAPPDATA", "")) / "Android" / "Sdk" / "platform-tools" / "adb.exe"
    for c in (explicit, os.environ.get("ADB"), shutil.which("adb"), str(sdk) if sdk.exists() else None):
        if c:
            return c
    raise SystemExit("adb를 못 찾음 (--adb)")


class Adb:
    def __init__(self, exe, serial=None):
        self.base = [exe] + (["-s", serial] if serial else [])

    def run(self, *args, data=None, check=True) -> str:
        r = subprocess.run(self.base + list(args), input=data, capture_output=True)
        if check and r.returncode != 0:
            raise SystemExit(f"adb {' '.join(args)}: {r.stderr.decode('utf-8', 'replace').strip()}")
        return r.stdout.decode("utf-8", "replace")

    def devices(self):
        return [l.split()[0] for l in self.run("devices").splitlines()[1:] if l.strip().endswith("device")]


def pull(adb: Adb, package: str, remote: str, out: Path) -> list:
    """폰 폴더의 CSV를 모두 꺼낸다 (기본 판 + 부속). 판 수는 bench_check가 머리 줄로 센다 — 파일 수가 아니다."""
    out.mkdir(parents=True, exist_ok=True)
    names = [n for n in adb.run("exec-out", "run-as", package, "ls", remote, check=False).split() if n.endswith(".csv")]
    for n in names:
        (out / n).write_text(adb.run("exec-out", "run-as", package, "cat", f"{remote}/{n}"), encoding="utf-8", newline="\n")
    return names


def sample_heat(adb: Adb) -> dict:
    """폰 시각, 배터리 온도(℃), 열 단계(0 보통 ~ 6), 코어 가장 빠른 클럭(MHz). 못 읽는 값은 빈 칸."""
    text = adb.run("shell", "date +%s; echo ---; dumpsys battery; echo ---; dumpsys thermalservice | grep -m1 'Thermal Status';"
                   " echo ---; cat /sys/devices/system/cpu/cpu*/cpufreq/scaling_cur_freq 2>/dev/null", check=False)
    parts = (text.split("---") + ["", "", "", ""])[:4]
    temp = re.search(r"temperature:\s*(\d+)", parts[1])
    status = re.search(r"Thermal Status:\s*(\d+)", parts[2])
    freqs = [int(x) for x in parts[3].split() if x.isdigit()]
    return {"unix": parts[0].strip(), "temp_c": f"{int(temp.group(1)) / 10:.1f}" if temp else "",
            "status": status.group(1) if status else "", "max_mhz": str(max(freqs) // 1000) if freqs else ""}


def run(a) -> int:
    """반환: 0 = 예정한 판이 모두 맞게 남음, 1 = 미완료 (보고서 맨 위에 까닭)."""
    adb = Adb(find_adb(a.adb), a.serial)
    if len(adb.devices()) == 0:
        raise SystemExit("연결된 폰 없음 (adb devices)")
    if not a.no_install:
        if not APK.exists():
            raise SystemExit(f"{APK} 없음: 먼저 build")
        print(adb.run("install", "-r", str(APK)).strip())  # uninstall은 하지 않는다
    cfg = f"stages={a.stages}\ndifficulty={a.difficulty}\nruns={a.runs}\nlimit={a.limit}\ntog={a.tog}\nsplit={int(a.split)}\naura={a.aura}\n"
    adb.run("shell", "am", "force-stop", BENCH_PKG)
    # 측정용 앱 안의 지난 기록을 먼저 지운다 (앱이 켜지다 죽어도 지난 것을 이번 것으로 꺼내지 않게)
    adb.run("shell", f"run-as {BENCH_PKG} sh -c 'rm -rf files/bench && mkdir -p files/bench && cat > files/bench.cfg'",
            data=cfg.encode())
    out = bench_check.unique_out(Path(a.out or ROOT / "build" / "bench" / time.strftime("run_%m%d_%H%M%S")))  # 실행마다 새 폴더
    out.mkdir(parents=True, exist_ok=True)
    adb.run("shell", "input", "keyevent", "KEYCODE_WAKEUP", check=False)
    adb.run("logcat", "-c", check=False)
    activity = adb.run("shell", "cmd", "package", "resolve-activity", "--brief", BENCH_PKG).split()[-1]
    adb.run("shell", "am", "start", "-n", activity)
    heat = ["unix,temp_c,status,max_mhz"]
    total = len(a.stages.split(",")) * a.runs
    deadline = time.time() + total * (a.limit + 90) + 180
    gone = 0
    why = "시간이 다 됨 (화면이 잠겼는지, logcat.txt 확인)"
    while time.time() < deadline:
        time.sleep(a.every)
        if adb.run("get-state", check=False).strip() != "device":
            print("폰 연결이 끊김: 다시 이어지길 기다림")
            continue
        s = sample_heat(adb)
        heat.append(",".join(s[k] for k in ("unix", "temp_c", "status", "max_mhz")))
        (out / "heat.csv").write_text("\n".join(heat) + "\n", encoding="utf-8")
        if "done" in adb.run("exec-out", "run-as", BENCH_PKG, "ls", "files/bench", check=False).split():
            why = ""
            break
        gone = gone + 1 if not adb.run("shell", "pidof", BENCH_PKG, check=False).strip() else 0
        if gone >= 2:
            why = "앱이 꺼졌음 (logcat.txt 확인)"
            break
    if why:
        print(why + ": 지금까지 것을 꺼냅니다")
    log = adb.run("logcat", "-d", "-s", "godot:V", "AndroidRuntime:E", check=False)
    (out / "logcat.txt").write_text(log, encoding="utf-8")
    pull(adb, BENCH_PKG, "files/bench", out)
    has_done = "done" in adb.run("exec-out", "run-as", BENCH_PKG, "ls", "files/bench", check=False).split()
    done = adb.run("exec-out", "run-as", BENCH_PKG, "cat", "files/bench/done", check=False) if has_done else None
    adb.run("shell", "am", "force-stop", BENCH_PKG, check=False)
    c = bench_check.check(bench_check.plan(a.stages, a.runs), main_logs(out), done, why)
    print(f"{'완료' if c['ok'] else '미완료'} {c['got']}/{c['total']}판 꺼냄 → {out}")
    report_dir(out, out / "report.md", bench_check.status_md(c))
    return 0 if c["ok"] else 1


# ---- 표 ----

def parse_log(text: str) -> dict:
    d = {"meta": {}, "slow": [], "sum": []}
    for line in text.splitlines():
        if line.startswith("#"):
            for k, v in re.findall(r"(\w+)=([^\s,]+)", line):
                d["meta"].setdefault(k, v)
        elif line.startswith("slow,"):
            v = line.split(",")[1:]
            if len(v) == len(COLS):
                d["slow"].append({k: float(x) for k, x in zip(COLS, v)})
        elif line.startswith("sum,"):
            v = line.split(",")[1:]
            if len(v) >= 5:  # 12-28부터 끝에 kill_fx 평균 한 칸이 더 붙는다
                d["sum"].append(dict(zip(("t_s", "avg_ms", "max_ms", "frames", "slow"), map(float, v[:5]))))
    return d


def heat_at(heat: list, unix: float):
    near = [h for h in heat if h[0] is not None]
    return min(near, key=lambda h: abs(h[0] - unix)) if near else None


def read_heat(path: Path) -> list:
    out = []
    if path.exists():
        for line in path.read_text(encoding="utf-8").splitlines()[1:]:
            v = line.split(",")
            if len(v) == 4 and v[0].isdigit():
                out.append((int(v[0]), v[1] or "-", v[2] or "-", v[3] or "-"))
    return out


def report(logs: dict, heat: list) -> str:
    md = ["# 폰 끊김 측정", "", "느린 프레임 = 50ms 넘음. '판 시작' = 시작 2초 안. 짐작 없이 잰 값만.", "",
          "## 판마다", "| 파일 | 영웅·전장 | 결과 | 길이 s | 평균 ms | 느린 수 (판 시작) | 최악 ms (판 시작 뺌) | 온도 ℃ 시작→끝 |",
          "|---|---|---|---|---|---|---|---|"]
    waves, worst = {}, []
    for name, d in logs.items():
        m = d["meta"]
        frames = sum(s["frames"] for s in d["sum"])
        avg = sum(s["avg_ms"] * s["frames"] for s in d["sum"]) / frames if frames else 0.0
        fight = [r for r in d["slow"] if r["t_s"] > LOAD_S]
        a = heat_at(heat, float(m.get("start_unix", 0))) if heat and "start_unix" in m else None
        b = heat_at(heat, float(m.get("end_unix", 0))) if heat and "end_unix" in m else None
        md.append(f"| {name} | {m.get('hero', '?')}·{m.get('stage', '?')} | {m.get('end', m.get('result', '?'))} | "
                  f"{float(m.get('seconds', 0)):.0f} | {avg:.1f} | {len(d['slow'])} ({len(d['slow']) - len(fight)}) | "
                  f"{max((r['ms'] for r in fight), default=0):.0f} | {(a[1] + ' → ' + b[1]) if a and b else '-'} |")
        for r in fight:
            waves.setdefault((m.get("stage", "?"), "우두머리" if r["boss"] else int(r["wave"])), []).append(r)
            worst.append((r["ms"], name, r))
    md += ["", "## 전장·물결별 느린 프레임 (판 시작 뺌)",
           "| 전장 | 물결 | 수 | 가운데 ms | 최악 ms | 평균 적 | 그 프레임 생성 합 | 죽음 합 | 평균 draw | 평균 효과(획+충격+처치) |",
           "|---|---|---|---|---|---|---|---|---|---|"]
    mean = lambda rows, f: statistics.fmean(f(r) for r in rows)
    for (stage, wave), rows in sorted(waves.items(), key=lambda kv: -len(kv[1])):
        md.append(f"| {stage} | {wave} | {len(rows)} | {statistics.median(r['ms'] for r in rows):.0f} | "
                  f"{max(r['ms'] for r in rows):.0f} | {mean(rows, lambda r: r['alive']):.1f} | "
                  f"{sum(r['spawned'] for r in rows):.0f} | {sum(r['died'] for r in rows):.0f} | "
                  f"{mean(rows, lambda r: r['draws']):.0f} | {mean(rows, lambda r: r['fx'] + r['impacts'] + r['kill_fx']):.0f} |")
    md += ["", "## 가장 긴 프레임 20", "| ms | 파일 | 판 s | 물결 | 우두머리 | 적 | 생성 | 죽음 | draw | 효과 | 노드+ | 물리 걸음 | 시간 배율 |",
           "|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
    for ms, name, r in sorted(worst, key=lambda x: -x[0])[:20]:
        md.append(f"| {ms:.0f} | {name} | {r['t_s']:.1f} | {r['wave']:.0f} | {r['boss']:.0f} | {r['alive']:.0f} | {r['spawned']:.0f} | "
                  f"{r['died']:.0f} | {r['draws']:.0f} | {r['fx'] + r['impacts'] + r['kill_fx']:.0f} | {r['node_add']:.0f} | "
                  f"{r['physics_steps']:.0f} | {r['time_scale']:.2f} |")
    if heat:
        t0 = heat[0][0]
        md += ["", "## 열·클럭 (1분마다)", "| 분 | 배터리 ℃ | 열 단계 | 최고 클럭 MHz |", "|---|---|---|---|"]
        seen = set()
        for h in heat:
            minute = (h[0] - t0) // 60
            if minute not in seen:
                seen.add(minute)
                md.append(f"| {minute} | {h[1]} | {h[2]} | {h[3]} |")
    return "\n".join(md) + "\n"


SEG = re.compile(r"\[benchseg\] (\d+) (\S+) (w\d+ b\d) frames (\d+) sec ([\d.]+) avg ([\d.]+) p95 ([\d.]+) slow50 (\d+) slow33 (\d+)")


def seg_report(log: str) -> str:
    """BenchSeg 줄 (물결·우두머리 구간별): 구간 길이가 달라도 견주게 분당 느린 수."""
    rows = [m.groups() for m in SEG.finditer(log)]
    if not rows:
        return ""
    out = ["", "## 구간별 (BenchSeg)", "", "| 판 | 전장 | 구간 | 초 | 평균 ms | p95 ms | 50ms+ | 분당 50ms+ | 33ms+ |", "|---|---|---|---|---|---|---|---|---|"]
    for run, stage, key, n, sec, avg, p95, s50, s33 in rows:
        per = int(s50) * 60.0 / float(sec) if float(sec) > 0 else 0.0
        out.append(f"| {run} | {stage} | {key} | {sec} | {avg} | {p95} | {s50} | {per:.1f} | {s33} |")
    return "\n".join(out) + "\n"


def main_logs(folder: Path) -> dict:
    return {n: parse_log((folder / n).read_text(encoding="utf-8")) for n in bench_check.main_csvs(p.name for p in folder.glob("*.csv"))}


def report_dir(folder: Path, md: Path, status: str = "") -> None:
    text = status + report(main_logs(folder), read_heat(folder / "heat.csv"))
    lc = folder / "logcat.txt"
    if lc.exists():
        text += seg_report(lc.read_text(encoding="utf-8", errors="replace"))
    md.parent.mkdir(parents=True, exist_ok=True)
    md.write_text(text, encoding="utf-8")
    print(text)


def main() -> None:
    sys.stdout.reconfigure(encoding="utf-8")
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    b = sub.add_parser("build")
    b.add_argument("--godot", required=True)
    b.add_argument("--release-template", help="출시 엔진으로 잴 때: android_release.apk 자리")
    b.add_argument("--real-time", action="store_true", help="--fixed-fps 없이 (판마다 다른 싸움)")
    b.add_argument("--export-timeout", type=int, default=2700, help="내보내기 최대 초 (넘으면 끊고 APK 확인)")
    r = sub.add_parser("run")
    r.add_argument("--stages", default="hansan_1592,manchuria_395,gyeongbokgung_1433,chochungdo")
    r.add_argument("--difficulty", default="normal", choices=["normal", "hard", "hell"])
    r.add_argument("--runs", type=int, default=2)
    r.add_argument("--limit", type=int, default=420)
    r.add_argument("--every", type=float, default=15.0)
    r.add_argument("--no-install", action="store_true")
    r.add_argument("--split", action="store_true", help="프레임 시간 나눠 재기 (bench_split_report.py로 표)")
    r.add_argument("--tog", default="", help="시험 스위치 id/차례;… (예: oidang_fx/0)")
    r.add_argument("--aura", default="", help="광폭 기운 0 끔 · 1 가벼운 길 · 2 다 (주면 우두머리 칸을 b1 광폭 전 · b2 무적 · b3 광폭으로 나눔)")
    p = sub.add_parser("pull")
    p.add_argument("--package", default=GAME_PKG)
    p.add_argument("--dir", default="files/framelog")
    for s in (r, p):
        s.add_argument("--adb")
        s.add_argument("--serial")
        s.add_argument("--out")
    q = sub.add_parser("report")
    q.add_argument("folder")
    q.add_argument("--md")
    a = ap.parse_args()
    if a.cmd == "build":
        build(a)
    elif a.cmd == "run":
        sys.exit(run(a))
    elif a.cmd == "pull":
        out = Path(a.out or ROOT / "build" / "bench" / time.strftime("pull_%m%d_%H%M"))
        names = pull(Adb(find_adb(a.adb), a.serial), a.package, a.dir, out)
        print(f"{len(names)}개 → {out}")
        report_dir(out, out / "report.md")
    else:
        report_dir(Path(a.folder), Path(a.md or Path(a.folder) / "report.md"))


if __name__ == "__main__":
    main()
