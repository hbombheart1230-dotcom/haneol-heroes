"""hitch_events.gd 로그 → 종류별 표 (기기와 상관없는 사건 위주).
python tools/perf/hitch_events_report.py <로그> [--max-load 0] [--max-shader 0] [--max-churn 400] [--max-draw 400] [--csv]
종료 코드 1: 판 안 load / 셰이더 첫 사용 / 노드 churn / draw call 중 하나라도 상한을 넘음 (시험으로 쓸 때).
"""
import io
import re
import sys
from collections import Counter, defaultdict

LINE = re.compile(r"^F (\d+) ([\d.]+) draw (\d+) prim (\d+) nodes (\d+) add (\d+) rem (\d+) proc ([\d.]+) phys ([\d.]+) (?:ts ([\d.]+) )?ev (.*)$")


def parse(path):
    frames, phases, hero = [], [], ""
    for raw in open(path, encoding="utf-8", errors="replace"):
        s = raw.strip()
        m = LINE.match(s)
        if m:
            f = m.groups()
            frames.append(dict(i=int(f[0]), ms=float(f[1]), draw=int(f[2]), prim=int(f[3]), nodes=int(f[4]), add=int(f[5]),
                               rem=int(f[6]), proc=float(f[7]), phys=float(f[8]), ts=float(f[9] or 1.0), ev=[] if f[10] == "-" else f[10].split(";")))
        elif s.startswith("EVENT_PHASE"):
            p = s.split()
            phases.append((int(p[2]), p[1]))
        elif s.startswith("HERO"):
            hero = s
    return frames, phases, hero


def phase_of(phases, i):
    cur = "start"
    for fi, name in phases:
        if fi <= i:
            cur = name
        else:
            break
    return cur


def main():
    sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8")
    a = sys.argv[1:]
    path = a[0]
    opt = {k: int(a[a.index(k) + 1]) for k in ("--max-load", "--max-shader", "--max-churn", "--max-draw") if k in a}
    frames, phases, hero = parse(path)
    if not frames:
        print("프레임 줄 없음")
        return 2
    print(hero, "| 프레임", len(frames))
    if not any(l.startswith("END ") for l in open(path, encoding="utf-8", errors="replace")):
        print("END 줄 없음: 촬영이 중간에 끊겼다 (충돌·시간 초과)")
        return 2
    if len(frames) <= 6:
        print("프레임이 너무 적다")
        return 2
    loads = Counter()
    background = Counter()
    shaders = Counter()
    by_phase = defaultdict(lambda: Counter())
    for f in frames:
        ph = phase_of(phases, f["i"])
        for e in f["ev"]:
            kind, _, name = e.partition(":")
            if kind == "B":
                background[name] += 1
            else:
                (loads if kind == "L" else shaders)[name] += 1
            by_phase[ph][kind] += 1
    print("\n## 판 안 불러오기 (load) — 목표 0: %d종" % len(loads))
    for k, v in loads.most_common(30):
        print("  ", k)
    print("\n## 판 안 처음 쓰인 셰이더·혼합 (파이프라인 첫 컴파일 짐작) — 목표 0: %d종" % len(shaders))
    for k, v in shaders.most_common(30):
        print("  ", k)
    body = [f for f in frames if f["i"] > 5]  # 처음 몇 프레임은 판 꾸리기(기준선)
    churn = max(f["add"] + f["rem"] for f in body)
    worst_c = max(body, key=lambda f: f["add"] + f["rem"])
    worst_d = max(frames, key=lambda f: f["draw"])
    print("\n## 프레임당 최대: 노드 새로+지움 %d (프레임 %d, %s), draw call %d (프레임 %d, %s)" % (
        churn, worst_c["i"], phase_of(phases, worst_c["i"]), worst_d["draw"], worst_d["i"], phase_of(phases, worst_d["i"])))
    print("   draw 상위 5:", sorted((f["draw"] for f in frames), reverse=True)[:5], " 노드 churn 상위 5:", sorted((f["add"] + f["rem"] for f in frames), reverse=True)[:5])
    ms = sorted(f["ms"] for f in frames)
    med = ms[len(ms) // 2]
    slow = [f for f in frames if f["ts"] < 0.9]  # 의도된 멈춤·느려짐 (GameTime: 큰 타격·마무리·한 박자)
    print("\n## 의도된 시간 느려짐/멈춤 (Engine.time_scale<0.9): %d프레임 — 끊김 수에서 뺀다" % len(slow))
    spikes = [f for f in frames if f["ms"] > max(3 * med, 25) and f["ts"] >= 0.9]
    print("\n## 튄 프레임 (ms > max(중앙값×3, 25)): %d개, 중앙값 %.1f ms (ms는 기기마다 다름 — PC에서만 읽는다)" % (len(spikes), med))
    cause = Counter()
    for f in spikes:
        tags = []
        if any(e.startswith("L:") for e in f["ev"]):
            tags.append("load")
        if any(e.startswith("S:") for e in f["ev"]):
            tags.append("셰이더")
        if f["add"] + f["rem"] > 40:
            tags.append("노드churn")
        if f["draw"] > 300:
            tags.append("draw多")
        if f["proc"] > 8:
            tags.append("스크립트")
        cause[",".join(tags) or "설명 못함"] += 1
    for k, v in cause.most_common():
        print("  %-24s %d" % (k, v))
    print("   설명 못한 튄 프레임 상위:", [(f["i"], round(f["ms"], 1), phase_of(phases, f["i"])) for f in sorted(spikes, key=lambda f: -f["ms"]) if not f["ev"]][:8])
    print("\n## 장면별 사건 수:", {k: dict(v) for k, v in by_phase.items()})
    bad = []
    if len(loads) > opt.get("--max-load", 10**9):
        bad.append("판 안 load %d종" % len(loads))
    if len(shaders) > opt.get("--max-shader", 10**9):
        bad.append("셰이더 첫 사용 %d종" % len(shaders))
    if churn > opt.get("--max-churn", 10**9):
        bad.append("노드 churn %d" % churn)
    if worst_d["draw"] > opt.get("--max-draw", 10**9):
        bad.append("draw call %d" % worst_d["draw"])
    print("\n상한 넘음:", bad or "없음")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
