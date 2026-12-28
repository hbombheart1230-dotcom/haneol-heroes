#!/usr/bin/env python3
"""열두 전장 × 난이도의 표와 판정 (player_panel.md 40·43절의 선). 난이도마다 기록 묶음을 준다.
  python -X utf8 tools/sim/panel_read.py <갈래> normal=a.txt,b.txt hard=c.txt hell=d.txt
폭은 모두 사람 단위 95% (t). 봇의 판이지 이용자의 승률이 아니다."""
import json, os, re, sys
from collections import Counter, defaultdict
from statistics import mean

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import people_read as p
import wave_read as w

MODES = {"normal": "보통", "hard": "어려움", "hell": "지옥"}
W6 = w.WAVES[:6]
ALL = lambda g: True


def ci(v):
    return p.ci(v) if len(v) > 2 else (mean(v) if v else 0.0, float("-inf"), float("inf"))


def show(c, f="%+.0f"):
    return (f + " (" + f + "~" + f + ")") % c


def real(c):
    return c[1] > 0 or c[2] < 0


def people(gs, f, keep=ALL):
    """사람마다의 평균 (None은 뺀다)."""
    by = defaultdict(list)
    for k, g in gs.items():
        v = f(g) if keep(k) else None
        if v is not None:
            by[g["who"]].append(v)
    return {x: mean(v) for x, v in by.items()}


def win(g):
    return 100.0 * g["win"]


def lost(g, wave):
    return g["w"].get(wave, {"lost": 0.0})["lost"]


def load(paths, arm):
    games, errs = w.load(paths)
    gs = games[arm]
    for path in paths:
        for l in open(path, encoding="utf-8", errors="replace"):
            m = re.match(r"\[bot\] (\S+) (\w+)/(\w+) miss \d+ seed (\d+): ", l)
            g = gs.get((m[2], m[3], int(m[4]))) if m and m[1] == arm else None
            if g:
                d = json.loads(l[l.index(" | {") + 3:])
                g["fz"] = [d["s_pre"], d["hits_pre"], d["s_fz"], d["hits_fz"]]
                g["att"] = d["by_attack"]
    return gs, errs


def stages(gs):
    names = sorted({k[0] for k in gs})
    print("\n### 전장마다\n| 전장 | 이김 | 이긴 몫 %% (95%%) | 서툰·보통·능숙 | 판 점수 | 피해/분 | 다른 전장 평균과의 차 %%p | 판정 |\n|---|---|---|---|---|---|---|---|" .replace("%%", "%"))
    for s in names:
        v = [g for k, g in gs.items() if k[0] == s]
        mine, rest = people(gs, win, lambda k: k[0] == s), people(gs, win, lambda k: k[0] != s)
        c = ci(list(mine.values()))
        d = ci([mine[x] - rest[x] for x in mine if x in rest])
        q = [sum(g["win"] for g in v if g["group"] == i) for i in range(3)]
        mark = ("어려운 쪽 후보" if d[0] < 0 else "쉬운 쪽 후보") if abs(d[0]) > 15 and real(d) else ("" if d[2] - d[1] <= 30 else "모름")
        print("| %s | %d/%d | %s | %d·%d·%d | %s | %s | %s | %s |" % (s, sum(g["win"] for g in v), len(v), show(c, "%.0f"), *q,
            show(ci(list(people(gs, lambda g: g["score"], lambda k: k[0] == s).values())), "%.2f"),
            show(ci(list(people(gs, lambda g: g["dpm"], lambda k: k[0] == s).values())), "%.0f"), show(d), mark))
    print("| **모두** | %d/%d | %s |" % (sum(g["win"] for g in gs.values()), len(gs), show(ci(list(people(gs, win).values())), "%.0f")))
    for i, n in enumerate(p.NAMES):
        print("  %s 사람들의 이긴 몫 %s" % (n, show(ci([v for v in people({k: g for k, g in gs.items() if g["group"] == i}, win).values()]), "%.0f")))


def waves(gs):
    print("\n### 물결마다 (모든 전장)\n| 물결 | 들어온 판 | 시작한 판 가운데 진 몫 % | 피해 ÷ 최대 체력 % | 걸린 초 | 들어올 때 체력 % |\n|---|---|---|---|---|---|")
    for x in w.WAVES:
        row = [show(ci(list(people(gs, lambda g: lost(g, x)).values())), "%.1f")]
        row += [show(ci(list(people(gs, lambda g: g["w"][x][q] if x in g["w"] else None).values())), "%.0f") for q in ("dmg", "sec", "hp")]
        print("| %s | %d | %s |" % (x, sum(x in g["w"] for g in gs.values()), " | ".join(row)))
    for a, near in (("w3", ("w2", "w4")), ("w4", ("w3", "w5"))):
        c = ci(list(people(gs, lambda g: lost(g, a) - mean(lost(g, n) for n in near)).values()))
        print("  %s 진 몫 − %s 평균 %s %s" % (a, "·".join(near), show(c, "%+.1f"), "솟음" if c[0] > 10 and real(c) else "선 안"))
    c = ci(list(people(gs, lambda g: lost(g, "w4") - lost(g, "boss")).values()))
    print("  넷째 − 대장 진 몫 %s %s" % (show(c, "%+.1f"), "고칠 곳" if c[1] > 0 else ("대장이 더 어려움" if c[2] < 0 else "모름")))
    print("\n| 전장 | 중장 물결 | 물결마다 진 판 w1~w6, 대장 | 넷째 진 몫 % | 넷째 피해 % | 넷째 진 몫 − 셋째·다섯째 | 대장 진 몫 % | 대장 피해 % | 후보 |\n|---|---|---|---|---|---|---|---|---|")
    for s in sorted({k[0] for k in gs}):
        on = lambda k: k[0] == s
        n = sum(k[0] == s for k in gs)
        bad = []
        for x in W6:
            d = ci(list(people(gs, lambda g: lost(g, x) - mean(lost(g, y) for y in W6 if y != x), on).values()))
            if sum(lost(g, x) > 0 for k, g in gs.items() if on(k)) >= 0.25 * n and d[1] > 0:
                bad.append(x)
        f = lambda q, x: show(ci(list(people(gs, lambda g: (lost(g, x) if q == "lost" else (g["w"][x][q] if x in g["w"] else None)), on).values())), "%.0f")
        print("| %s | %s | %s | %s | %s | %s | %s | %s | %s |" % (s, w.mid_wave(gs, s), " ".join(str(sum(lost(g, x) > 0 for k, g in gs.items() if on(k))) for x in w.WAVES),
            f("lost", "w4"), f("dmg", "w4"), show(ci(list(people(gs, lambda g: lost(g, "w4") - (lost(g, "w3") + lost(g, "w5")) / 2, on).values()))), f("lost", "boss"), f("dmg", "boss"), ",".join(bad)))


def frenzy(gs):
    print("\n### 대장전: 광폭 앞과 뒤\n| 전장 | 대장까지 | 광폭을 본 판 | 광폭 전에 짐 | 광폭 뒤에 짐 | 광폭 앞 맞음/분 | 광폭 뒤 맞음/분 | 뒤 − 앞 (같은 판) |\n|---|---|---|---|---|---|---|---|")
    for s in sorted({k[0] for k in gs}) + ["모두"]:
        gg = {k: g for k, g in gs.items() if s in (k[0], "모두") and "boss" in g["w"]}
        saw = {k: g for k, g in gg.items() if g["fz"][2] >= 3}
        pre, post = (lambda g: 60 * g["fz"][1] / max(g["fz"][0], 1)), (lambda g: 60 * g["fz"][3] / g["fz"][2])
        print("| %s | %d | %d | %d | %d | %s | %s | %s |" % (s, len(gg), len(saw), sum(not g["win"] and g["fz"][2] <= 0 for g in gg.values()), sum(not g["win"] and g["fz"][2] > 0 for g in gg.values()),
            *(show(ci(list(people(saw, f).values())), "%.1f") for f in (pre, post)), show(ci(list(people(saw, lambda g: post(g) - pre(g)).values())), "%+.1f")))


def top(gs):
    print("\n전장마다 많이 아픈 공격 셋 (피해 몫 %, 번)")
    for s in sorted({k[0] for k in gs}):
        c, n = Counter(), Counter()
        for k, g in gs.items():
            for a, v in g["att"].items() if k[0] == s else ():
                c[a] += v["dmg"]
                n[a] += v["hit"]
        print("  %s: %s" % (s, ", ".join("%s %.0f%% %d번" % (a, 100 * d / max(1, sum(c.values())), n[a]) for a, d in c.most_common(5))))


def order(by):
    names = [m for m in MODES if m in by]
    for a, b in zip(names, names[1:]):
        print("\n### %s − %s (같은 사람의 판 점수)" % (MODES[a], MODES[b]))
        for s in sorted({k[0] for k in by[a]} & {k[0] for k in by[b]}) + ["모두"]:
            f = lambda gs: people(gs, lambda g: g["score"], lambda k: s in (k[0], "모두"))
            x, y = f(by[a]), f(by[b])
            c = ci([x[q] - y[q] for q in x if q in y])
            print("  %s %s %s" % (s, show(c, "%+.2f"), "내려감" if c[1] > 0 else ("거꾸로" if c[2] < 0 else "모름")))


if __name__ == "__main__":
    arm, by = sys.argv[1], {}
    for a in sys.argv[2:]:
        m, fs = a.split("=")
        by[m], errs = load(fs.split(","), arm)
        gs = by[m]
        print("\n## %s: 판 %d, 오류 %d, 손이 다른 판 %d, 사람 %d, 피해 합이 안 맞는 판 %d" % (MODES[m], len(gs), len(errs), sum(not g["ok"] for g in gs.values()), len({g["who"] for g in gs.values()}), sum(not g["same"] for g in gs.values())))
        stages(gs)
        waves(gs)
        frenzy(gs)
        top(gs)
    order(by)
