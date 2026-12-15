"""idle_probe.gd 기록을 모아 함수별 한가한 프레임 시간 표 (상위 N).

python tools/bench/idle_probe_report.py <log> [<log> ...] [--top 15]
ACCUMULATED 표(한가한 구간 하나의 누적)를 함수별로 더하고, 그 앞 '[idle] off frames=' 수로 나눠 프레임당 us를 낸다.
_watch(측정 스크립트 자신)는 뺀다.
"""
import re
import sys
from collections import defaultdict

SIG = re.compile(r"^\d+:(\S+)$")
VAL = re.compile(r"total: ([\d.e-]+)/\d+ % \s*self: ([\d.e-]+)/\d+ % tcalls: (\d+)")
OFF = re.compile(r"\[idle\] off frames=(\d+) usec=(\d+)")


def read(path, tot, by_stage):
    frames = 0
    usec = 0
    pending = 0
    in_acc = False
    sig = None
    stage = path.split("idle_")[-1].replace(".log", "")
    for line in open(path, encoding="utf-8", errors="replace"):
        m = OFF.search(line)
        if m:
            pending = int(m.group(1))
            usec += int(m.group(2))
            continue
        if line.startswith("ACCUMULATED"):
            in_acc = True
            frames += pending
            continue
        if line.startswith("[idle] on") or line.startswith("FRAME:"):
            in_acc = False
            continue
        if not in_acc:
            continue
        m = SIG.match(line.strip())
        if m:
            sig = m.group(1)
            continue
        m = VAL.search(line)
        if m and sig and not sig.endswith("::_watch"):
            t, s, c = float(m.group(1)), float(m.group(2)), int(m.group(3))
            for d in (tot, by_stage[stage]):
                d[sig][0] += t
                d[sig][1] += s
                d[sig][2] += c
    return stage, frames, usec


def main():
    args = sys.argv[1:]
    top = 15
    if "--top" in args:
        i = args.index("--top")
        top = int(args[i + 1])
        del args[i:i + 2]
    tot = defaultdict(lambda: [0.0, 0.0, 0])
    by_stage = defaultdict(lambda: defaultdict(lambda: [0.0, 0.0, 0]))
    frames_all = 0
    usec_all = 0
    stage_frames = {}
    for p in args:
        st, f, u = read(p, tot, by_stage)
        stage_frames[st] = f
        frames_all += f
        usec_all += u
    print(f"idle frames {frames_all}, mean frame {usec_all / max(frames_all, 1) / 1000:.2f} ms (profiler on)")
    script_self = sum(v[1] for v in tot.values())
    print(f"script self total per idle frame: {script_self / max(frames_all, 1) * 1e6:.0f} us")
    rows = sorted(tot.items(), key=lambda kv: -kv[1][1])
    print("\n# by self time")
    print("rank | self us/frame | total us/frame | calls/frame | " + " | ".join(stage_frames) + " (self us/frame) | function")
    for i, (sig, (t, s, c)) in enumerate(rows[:top], 1):
        per = [by_stage[st][sig][1] / max(fr, 1) * 1e6 for st, fr in stage_frames.items()]
        print(f"{i} | {s / frames_all * 1e6:.0f} | {t / frames_all * 1e6:.0f} | {c / frames_all:.1f} | "
              + " | ".join(f"{x:.0f}" for x in per) + f" | {sig}")
    print("\n# entry points by total time (_process/_physics_process/_draw)")
    entry = [kv for kv in tot.items() if re.search(r"\.(_process|_physics_process|_draw)$|::(_process|_physics_process|_draw)$", kv[0])]
    entry.sort(key=lambda kv: -kv[1][0])
    for i, (sig, (t, s, c)) in enumerate(entry[:top], 1):
        print(f"{i} | total {t / frames_all * 1e6:.0f} us | self {s / frames_all * 1e6:.0f} | calls {c / frames_all:.2f} | {sig}")


if __name__ == "__main__":
    main()
