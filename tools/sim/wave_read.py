#!/usr/bin/env python3
"""물결마다 얼마나 어려운가 (player_panel.md 41절). pair_run.gd의 gdunit-scripts.txt를 준다.
  python -I -X utf8 tools/sim/wave_read.py table <갈래> <기록...>            전장 × 물결 표, 중장 물결이 앞뒤보다 튀는가
  python -I -X utf8 tools/sim/wave_read.py cmp <바탕 갈래> <새 갈래> <기록...>  같은 판끼리: 지금의 중장 물결과 새 쪽 물결들
때: 물결 시작은 [vs-waves], 깬 때는 그 물결에서 첫 패를 고른 때 (물결을 깰 때마다 적어도 한 장), 못 깼으면 판 끝.
피해 = 그 사이 맞은 피해 ÷ 최대 체력 (회복은 빼지 않는다). 들어올 때 체력 = 최대 − 그때까지 피해 + 그때까지 찬 양.
중장이 나온 때 = 대장전 앞에서 기록의 물결 칸이 'boss'인 첫 줄 (중장도 대장 무리로 센다). 줄이 촘촘하지 않아 조금 늦게 잡힌다.
진 몫의 분모는 그 물결에 들어온 판, 견줌은 사람마다 평균한 뒤 95% (t)."""
import re, sys
from collections import defaultdict
from statistics import mean, median

sys.path.insert(0, __file__.replace("\\", "/").rsplit("/", 1)[0])
import people_read as p

COLS = ("t wave dmg cause enemy rank kind tag ctr wind floor sfx vis0 vis hid behind state multi dist lv near tells row").split()
WAVES = ["w1", "w2", "w3", "w4", "w5", "w6", "boss"]
REC = re.compile(r"\[vs-rec\] (\S+) (\w+)/(\w+?)_miss_\d+ seed (\d+): ([\d.]+,.*)")
START = re.compile(r"\[vs-waves\] (\S+) game (\w+)/(\w+) miss \d+% seed (\d+): (.*)")


def load(paths):
    games, errs = p.load(paths)
    rows, start = defaultdict(list), {}
    for path in paths:
        for l in open(path, encoding="utf-8", errors="replace"):
            m = REC.match(l)
            if m:
                rows[m[1], m[2], m[3], int(m[4])].append(dict(zip(COLS, m[5].split(","))))
            m = START.match(l)
            if m:
                start[m[1], m[2], m[3], int(m[4])] = {a.split()[0]: float(a.split()[1]) for a in m[5].strip().split(", ")}
    for arm, gs in games.items():
        for k, g in gs.items():
            g["w"] = waves(g, rows[(arm, *k)], start.get((arm, *k), {}))
    return games, errs


def waves(g, rows, start):
    """{물결: {dmg, sec, hp, cards, lost, mid_t, mid_cards}} 들어온 물결만."""
    out, names = {}, [w for w in WAVES if w in start]
    hits = [(float(r["t"]), int(r["dmg"])) for r in rows if r["row"] == "hit"]
    heals = [(float(r["t"]), int(r["dmg"])) for r in rows if r["row"] == "heal"]
    picks = [float(r["t"]) for r in rows if r["row"] == "card"]
    g["same"] = sum(d for _, d in hits) == g["taken"]
    for i, w in enumerate(names):
        a, b = start[w], start[names[i + 1]] if i + 1 < len(names) else g["sec"] + 1
        if i == 0:
            a = 0.0
        done = next((t for t in picks if a < t < b), None) if w != "boss" else None
        end = done if done else min(b, g["sec"])
        o = {"dmg": 100.0 * sum(d for t, d in hits if a <= t < b) / g["hp_max"], "sec": end - a, "cards": sum(t < a for t in picks),
            "hp": 100.0 * min(1.0, (g["hp_max"] - sum(d for t, d in hits if t < a) + sum(d for t, d in heals if t < a)) / g["hp_max"]),
            "lost": 100.0 * (not g["win"] and w == names[-1])}
        mid = [float(r["t"]) for r in rows if r["wave"] == "boss" and a <= float(r["t"]) < b] if w != "boss" else []
        if mid:
            o["mid_t"], o["mid_cards"] = end - mid[0], sum(t < mid[0] for t in picks)
        out[w] = o
    return out


def per(gs, stage, f):
    """사람마다 평균 {누구: 값}. f가 None을 주는 판은 뺀다."""
    by = defaultdict(list)
    for k, g in gs.items():
        if k[0] == stage and "who" in g:
            v = f(g)
            if v is not None:
                by[g["who"]].append(v)
    return {w: mean(v) for w, v in by.items()}


def say(label, d):
    if len(d) < 3:
        return print("  %s: 셀 수 있는 사람 %d" % (label, len(d)))
    c = p.ci(d)
    print("  %s %+.1f (%+.1f~%+.1f) %s, %d명" % (label, *c, "가림" if c[1] > 0 or c[2] < 0 else "모름", len(d)))


def mid_wave(gs, stage):
    n = defaultdict(float)
    for k, g in gs.items():
        for w, o in g["w"].items():
            n[w] += o.get("mid_t", 0.0) if k[0] == stage else 0.0
    return max(n, key=n.get) if n and max(n.values()) > 0 else None


def table(arm, games, errs):
    gs = games[arm]
    print("판 %d, 오류 %d, 피해 합이 안 맞는 판 %d" % (len(gs), len(errs), sum(not g["same"] for g in gs.values())))
    for s in sorted({k[0] for k in gs}):
        mw = mid_wave(gs, s)
        print("\n[%s] 중장 물결 %s\n| 물결 | 들어옴 | 진 판 (몫) | 피해 ÷ 최대 체력 | 걸린 초 | 들어올 때 체력 | 모은 패 |\n|---|---|---|---|---|---|---|" % (s, mw))
        for w in WAVES:
            v = [g["w"][w] for k, g in gs.items() if k[0] == s and w in g["w"]]
            if not v:
                continue
            m = lambda q: mean(o[q] for o in v)
            lost = sum(o["lost"] > 0 for o in v)
            print("| %s%s | %d | %d (%.0f%%) | %.0f%% (%.0f~%.0f) | %.0f | %.0f%% | %.1f |" % (w, " 중장" if w == mw else "", len(v), lost, 100.0 * lost / len(v),
                *p.ci(list(per(gs, s, lambda g: g["w"][w]["dmg"] if w in g["w"] else None).values())), m("sec"), m("hp"), m("cards")))
        if mw is None:
            continue
        i, mids = WAVES.index(mw), [g["w"][mw] for k, g in gs.items() if k[0] == s and "mid_t" in g["w"].get(mw, {})]
        won = [o["mid_t"] for o in mids if not o["lost"]]
        print("  중장이 나온 판 %d, 다 쓰러뜨린 판 %d: 걸린 초 가운데 %.0f, 평균 %.0f | 나올 때 패 %.1f" % (len(mids), len(won), median(won), mean(won), mean(o["mid_cards"] for o in mids)))
        a, b = WAVES[i - 1], WAVES[i + 1]
        for q, name in (("dmg", "피해 %p"), ("sec", "초")):
            for o in (a, b):
                say("%s: %s − %s" % (name, mw, o), list(per(gs, s, lambda g: g["w"][mw][q] - g["w"][o][q] if mw in g["w"] and o in g["w"] else None).values()))
        lost = lambda g, w: g["w"].get(w, {"lost": 0.0})["lost"]
        say("진 몫 %%p (시작한 판 가운데): %s − %s와 %s의 평균" % (mw, a, b), list(per(gs, s, lambda g: lost(g, mw) - (lost(g, a) + lost(g, b)) / 2).values()))


def cmp(a, b, games, errs):
    A, B = games[a], games[b]
    B = {k: g for k, g in B.items() if k in A}
    A = {k: g for k, g in A.items() if k in B}
    print("짝 %d, 오류 %d, 사람이 다른 짝 %d" % (len(A), len(errs), sum(A[k]["who"] != B[k]["who"] for k in A)))
    old, new = ({s: mid_wave(gs, s) for s in {k[0] for k in A}} for gs in (A, B))
    lost = lambda g, w: g["w"].get(w, {"lost": 0.0})["lost"]
    get = lambda g, w, q: g["w"].get(w, {}).get(q)
    for s in sorted(old) + ["모두"]:
        ks = [k for k in A if s in (k[0], "모두")]

        def diff(f):
            by = defaultdict(list)
            for k in ks:
                x, y = f(k)
                if x is not None and y is not None:
                    by[A[k]["who"]].append(y - x)
            return [mean(v) for v in by.values()]
        print("\n[%s] 중장 %s → %s, 이김 %d → %d / %d" % (s, old.get(s, "-"), new.get(s, "-"), sum(A[k]["win"] for k in ks), sum(B[k]["win"] for k in ks), len(ks)))
        say("이긴 몫 %p", diff(lambda k: (100.0 * A[k]["win"], 100.0 * B[k]["win"])))
        for w in ("w3", "w4"):
            say("탈의 선: 새 %s의 진 몫 − 지금 중장 물결의 진 몫 %%p" % w, diff(lambda k: (lost(A[k], old[k[0]]), lost(B[k], w))))
        for w in WAVES:
            say("%s 피해 %%p" % w, diff(lambda k: (get(A[k], w, "dmg"), get(B[k], w, "dmg"))))
        say("다섯째: 새 w5의 진 몫 − 지금 w5의 진 몫 %p", diff(lambda k: (lost(A[k], "w5"), lost(B[k], "w5"))))
        for name, gs in (("지금", A), ("새 쪽", B)):  # 물결 모양: 여섯 물결을 다 깬 판끼리만 (진 판이 빠지는 치우침을 줄인다)
            full = [gs[k] for k in ks if all("boss" in x[k]["w"] for x in (A, B))]
            if full:
                print("  %s 물결마다 피해 %% (둘 다 대장까지 간 판 %d):" % (name, len(full)), " · ".join("%s %.0f" % (w, mean(g["w"][w]["dmg"] for g in full)) for w in WAVES))
        say("중장이 나온 때부터 다 쓰러질 때까지 초", diff(lambda k: (get(A[k], old[k[0]], "mid_t"), get(B[k], new[k[0]], "mid_t"))))
        say("중장이 나올 때 패", diff(lambda k: (get(A[k], old[k[0]], "mid_cards"), get(B[k], new[k[0]], "mid_cards"))))


if __name__ == "__main__":
    if sys.argv[1] == "cmp":
        cmp(sys.argv[2], sys.argv[3], *load(sys.argv[4:]))
    else:
        table(sys.argv[2], *load(sys.argv[3:]))
