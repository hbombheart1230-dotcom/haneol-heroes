#!/usr/bin/env python3
"""폰 손가락 기록(touchlog/run_*.csv)에서 '적을 찍어 고르기'(TapTarget, 28)가 우연히 걸린 것을 센다.

  python tools/perf/tap_pick_count.py <run_*.csv ...> [--all]     (--all = 고른 것마다 한 줄)

- 28 기록에는 고른 순간이 p 줄로 있다: 상태 새적/같은적, 판정 적 id, dist 옮긴 px, need 등급 (0 졸병 1 정예 2 중장 3 대장).
- 뜻은 알 수 없으니 '의심'으로 나눈다 (먼저 맞는 것 하나):
    무해      이미 겨누던 적
    되돌아감  고른 뒤 BACK초 안에 손이 앞 자리 (고르기 전 탭 둘레)로 돌아가 거기서 두드림 = 손이 떠돌다 걸린 것  ← 우연 의심
    곧 바꿈    AGAIN초 안에 다른 적을 또 고름                                                              ← 우연 의심
    스침      고른 자리에서 다시 두드리지 않음 (BACK초 안 같은 자리 탭 0) 이고 내닫기·끌기로 넘어감            ← 우연 의심
    뜻함      그 자리에서 이어 두드림
    모름      고른 뒤 손이 없음 (판 끝 등)
- p 줄이 없는 옛 기록: 규칙(120px·1.5초·뗀 자리)으로 '고를 수 있었던 탭' 수만 = 우연의 윗값 (그 밑에 적이 있었는지는 모름).
"""
import argparse, collections, csv, math, re, sys

MOVE, RECENT, BACK, AGAIN = 120.0, 1500.0, 1500.0, 1000.0
SUSPECT = ("되돌아감", "곧 바꿈", "스침")


def load(path):
    head, rows = "", []
    with open(path, encoding="utf-8", newline="") as f:
        lines = [x for x in f.read().splitlines() if x]
    head = next((x for x in lines if x.startswith("# device")), "")
    body = [x for x in lines if not x.startswith("#")]
    for r in csv.DictReader(body):
        try:
            rows.append({"ms": float(r["ms"]), "ev": r["ev"], "id": int(r["id"]), "x": float(r["x"]), "y": float(r["y"]),
                         "state": r["state"], "verdict": r["verdict"], "dist": float(r["dist"]), "need": float(r["need"])})
        except (KeyError, TypeError, ValueError):
            continue
    m = re.search(r"unit=([\d.]+)", head)
    return float(m[1]) if m else 1.0, rows


def touches(rows, unit):
    """손짓마다 [누른 ms, 뗀 ms, 누른 자리, 뗀 자리, 톡인가]. 톡 = 짧고 거의 안 움직이고 튕김·모음이 아님."""
    out, down = [], {}
    for r in rows:
        at = (r["x"] / unit, r["y"] / unit)
        if r["ev"] == "d":
            down[r["id"]] = {"t0": r["ms"], "p0": at, "far": 0.0, "busy": False}
        elif r["id"] in down and r["ev"] in "muc":
            d = down[r["id"]]
            d["far"] = max(d["far"], math.dist(at, d["p0"]))
            d["busy"] = d["busy"] or r["verdict"] == "플릭" or r["state"] == "모음"
            if r["ev"] != "m":
                out.append((d["t0"], r["ms"], d["p0"], at, r["ev"] == "u" and not d["busy"] and d["far"] <= 40.0 and r["ms"] - d["t0"] < 450.0))
                del down[r["id"]]
    return out


def could_pick(ts):
    """TapTarget.moved와 같은 규칙으로 '고를 수 있었던' 탭 수."""
    taps, lift, n = [], None, 0
    for t0, t1, p0, p1, tap in ts:
        if not tap:
            lift = (p1, t1)
            continue
        if taps:
            near = [p for i, (p, t) in enumerate(taps) if i == len(taps) - 1 or t0 - t <= RECENT]
            if all(math.dist(p0, p) > MOVE for p in near) and (lift is None or t0 - lift[1] > RECENT or math.dist(p0, lift[0]) > MOVE):
                n += 1
        taps, lift = (taps + [(p0, t1)])[-4:], None
    return n


def judge(rows, ts, unit):
    out = []
    picks = [r for r in rows if r["ev"] == "p"]
    for i, p in enumerate(picks):
        at = (p["x"] / unit, p["y"] / unit)
        before = [t[2] for t in ts if t[4] and p["ms"] - 4000.0 <= t[1] < p["ms"] - 1.0][-3:]
        after = [t for t in ts if p["ms"] + 1.0 < t[0] <= p["ms"] + BACK]
        here = sum(1 for t in after if t[4] and math.dist(t[2], at) <= MOVE)
        back = next((k for k, t in enumerate(after) if t[4] and math.dist(t[2], at) > MOVE and any(math.dist(t[2], b) <= MOVE for b in before)), None)
        nxt = picks[i + 1] if i + 1 < len(picks) else None
        if p["state"] == "같은적":
            why = "무해"
        elif back is not None and here <= 2:
            why = "되돌아감"
        elif nxt and nxt["ms"] - p["ms"] <= AGAIN and nxt["state"] != "같은적":
            why = "곧 바꿈"
        elif here == 0:
            why = "스침" if after else "모름"
        else:
            why = "뜻함"
        out.append((p, why))
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("files", nargs="+")
    ap.add_argument("--all", action="store_true")
    a = ap.parse_args()
    total = collections.Counter()
    for f in a.files:
        unit, rows = load(f)
        ts = touches(rows, unit)
        taps = sum(1 for t in ts if t[4])
        got = judge(rows, ts, unit)
        c = collections.Counter(w for _, w in got)
        sus = sum(c[w] for w in SUSPECT)
        total.update(c)
        total["탭"] += taps
        print(f"{f}: 탭 {taps} · 고를 수 있었던 탭 {could_pick(ts)} · 고름 {len(got)} ({dict(c)}) · 우연 의심 {sus} = 탭 100번에 {100.0 * sus / max(taps, 1):.1f}")
        if a.all:
            for p, w in got:
                print(f"  {p['ms'] / 1000.0:8.1f}초 {w:5} {p['verdict']} 등급 {p['need']:.0f} 옮김 {p['dist']:.0f}px 자리 {p['x']:.0f},{p['y']:.0f}")
    if len(a.files) > 1:
        sus = sum(total[w] for w in SUSPECT)
        print(f"모두: 탭 {total['탭']} · 우연 의심 {sus} = 탭 100번에 {100.0 * sus / max(total['탭'], 1):.1f}")


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    main()
