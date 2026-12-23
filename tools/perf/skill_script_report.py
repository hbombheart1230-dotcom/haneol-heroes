"""skill_script_cost.gd 로그 정리: 기술마다 가만히보다 늘어난 함수 시간 (틀마다 평균 ms).
python tools/perf/skill_script_report.py <godot.log> [몇 줄=25] [self|total|call|peak]
peak = 엔진이 가끔 찍는 한 틀 표본 가운데 가장 무거운 틀 (그리기·처리 들머리만, 0.8ms 넘는 것).
call = 한 번 부를 때 오래 걸리는 것 (가끔 튀는 틀의 까닭), 1ms 넘는 것만."""
import re
import sys

FRAMES = 210


def scenes(path):
    name, block, out = None, {}, {}
    sig = None
    for line in open(path, encoding="utf-8", errors="replace"):
        if line.startswith("[prof] "):
            name, block = line.split(None, 1)[1].strip(), {}
        elif line.startswith("FRAME:"):
            block = {}  # 마지막 묶음 = 모두 더한 것
        elif line.startswith("[prof-end]") and name:
            out[name] = block
            name = None
        elif name and (m := re.match(r"\d+:(.*)::(\d+)::(.*)$", line)):
            sig = f"{m[3]} ({m[1].split('/')[-1]}:{m[2]})"
        elif name and (m := re.match(r"\s*total: ([\d.e-]+)/.*self: ([\d.e-]+)/.*tcalls: (\d+)", line)):
            block[sig] = (float(m[1]), float(m[2]), int(m[3]))
    return out


def spikes(data):
    for name, fns in data.items():
        print(f"== {name} (한 번에 ms | 부른 수)")
        for k, v in sorted(fns.items(), key=lambda kv: -kv[1][0] / max(kv[1][2], 1)):
            if v[2] and v[0] * 1000 / v[2] >= 1.0 and "skill_script_cost" not in k:
                print(f"  {v[0] * 1000 / v[2]:6.2f} | {v[2]:4d}  {k}")


def peaks(path):
    name, frame, sig, best, seen = None, 0, None, {}, 0
    for line in open(path, encoding="utf-8", errors="replace"):
        if line.startswith("[prof] "):
            name, best, frame, last = line.split(None, 1)[1].strip(), {}, 0, None
        elif line.startswith("FRAME:"):
            frame += 1
            for k, v in (last or {}).items():
                best[k] = max(best.get(k, (0, 0)), v)
            last = {}
        elif line.startswith("[prof-end]") and name:  # 마지막 묶음(합)은 버린다
            print(f"== {name} (표본 {frame - 1}틀 | 한 틀 ms | 부름)")
            for k, v in sorted(best.items(), key=lambda kv: -kv[1][0]):
                if v[0] >= 0.8 and re.search(r"_draw|process|step", k):
                    print(f"  {v[0]:6.2f} | {v[1]:4d}  {k}")
            name = None
        elif name and (m := re.match(r"\d+:(.*)::(\d+)::(.*)$", line)):
            sig = f"{m[3]} ({m[1].split('/')[-1]}:{m[2]})"
        elif name and last is not None and (m := re.match(r"\s*total: ([\d.e-]+)/.*tcalls: (\d+)", line)):
            last[sig] = (float(m[1]) * 1000, int(m[2]))


def main():
    if len(sys.argv) > 3 and sys.argv[3] == "peak":
        return peaks(sys.argv[1])
    if len(sys.argv) > 3 and sys.argv[3] == "call":
        return spikes(scenes(sys.argv[1]))
    top = int(sys.argv[2]) if len(sys.argv) > 2 else 25
    col = 0 if len(sys.argv) > 3 and sys.argv[3] == "total" else 1
    data = scenes(sys.argv[1])
    idle = next((v for k, v in data.items() if k.endswith(" idle")), {})
    for name, fns in data.items():
        if name.endswith(" idle"):
            continue
        rows = []
        for k, v in fns.items():
            if "skill_script_cost" in k:
                continue
            b = idle.get(k, (0.0, 0.0, 0))
            rows.append(((v[col] - b[col]) * 1000 / FRAMES, v[0] * 1000 / FRAMES, v[1] * 1000 / FRAMES, v[2] / FRAMES, k))
        rows.sort(reverse=True)
        print(f"== {name} (틀마다 늘어난 ms | 모두 | 제 몫 | 부름)")
        for r in rows[:top]:
            print(f"  {r[0]:6.3f} | {r[1]:6.3f} | {r[2]:6.3f} | {r[3]:7.1f}  {r[4]}")


main()
