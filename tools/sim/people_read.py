#!/usr/bin/env python3
"""봇 25 기록을 사람 단위로 읽는다 (player_panel.md 37절). pair_run.gd의 gdunit-scripts.txt 여럿을 한꺼번에 준다.
  python -I -X utf8 tools/sim/people_read.py pair <바탕 갈래> <바꾼 갈래> <기록...>   같은 사람 짝 차이, 맞은 것의 갈래, 진 판의 마지막
  python -I -X utf8 tools/sim/people_read.py stage <갈래> <기록...>                    전장마다·무리마다 이긴 몫 (윌슨 95% 폭)
  python -I -X utf8 tools/sim/people_read.py cross <갈래> <영웅 둘,> <전장 둘,> <기록...>   영웅 × 전장 네 칸: 영웅 몫 · 전장 몫 · 어울림 (둘째 − 첫째)
폭은 사람마다의 값 하나씩으로 셈한 95% (t). 스물네 사람은 봇의 버릇 묶음이지 이용자의 표본이 아니다."""
import json, math, os, re, sys
from collections import Counter, defaultdict
from statistics import mean, stdev

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import run_score

T = [0, 12.71, 4.30, 3.18, 2.78, 2.57, 2.45, 2.36, 2.31, 2.26, 2.23, 2.20, 2.18, 2.16, 2.14, 2.13, 2.12, 2.11, 2.10, 2.09, 2.09, 2.08, 2.07, 2.07]
NAMES = ["서툰", "보통", "능숙"]
SHORT = 0.3  # 예고가 이보다 짧게 보였으면 바로 알아채도 못 피한다 (단순 반응 0.2 + 손짓 0.1초)
WIDE = 30.0  # 이긴 몫의 폭이 이보다 넓으면 '모름' (%p)


def ci(v):
    m = mean(v)
    h = T[min(len(v) - 1, 23)] * stdev(v) / math.sqrt(len(v)) if len(v) > 1 else float("inf")
    return m, m - h, m + h


def wilson(k, n, z=1.96):
    p, d = k / n, 1 + z * z / n
    c, h = (p + z * z / 2 / n) / d, z * math.sqrt(p * (1 - p) / n + z * z / 4 / n / n) / d
    return 100 * (c - h), 100 * (c + h)


def load(paths):
    lines = [l.rstrip("\n") for p in paths for l in open(p, encoding="utf-8", errors="replace")]
    games, cpu, errs = run_score.read(lines), {}, [l for l in lines if l.startswith("[pair-err]") or "SCRIPT ERROR" in l]
    for l in lines:
        m = re.match(r"\[pair\] (\S+) seed (\d+) (\S+?)-\S*: 판 (\d+), 오류 (\d+), \d+초, CPU (.*)", l)
        if m:
            cpu[m[1], m[3], int(m[2])] = m[6].strip()
        m = run_score.BOT.match(l)
        g = games.get(m[1] or "", {}).get((m[2], m[3], int(m[4]))) if m else None
        if g is None:
            continue
        d = run_score._tail(l)
        w, p, t = d["window"], d["lift"]["people"], d["window"]["tell"]
        n, mins = max(t["n"], 1), g["sec"] / 60.0
        g.update(who=p["who"], group=p["group"], ok=p["ok"], hits=w["hits"], block=w["block"], tell=t, hpm=len(w["hits"]) / mins,
            fullpm=w["full"][1] / mins, full=w["full"][1], full_all=w["full"][0], see=t["see"] / n, free=t["free"] / n, act=t["act"] / n,
            late=t["late"] / n, react=re.search(r"react=\[([^\]]*)\]", l)[1], over=re.search(r"over=([^\s|]*)", l)[1])
    for arm, gs in games.items():
        for k, g in gs.items():
            g["cpu"] = cpu.get((arm, k[0], k[2]), "?")
    return games, errs


def why(r):
    """맞은 것의 갈래. 틈없음은 예고가 짧았나, 봇의 손이 묶여 있었나로 나눈다."""
    return ("짧은 예고" if r[5] < SHORT else "손이 묶임") if r[4] == "틈없음" else r[4]


def pair(a, b, games, errs):
    A, B = games[a], games[b]
    ks = [k for k in sorted(A) if k in B and "who" in A[k] and "who" in B[k]]
    print("판 %d + %d, 짝 %d, 오류 %d, 손이 다른 판 %d, 사람이 다른 짝 %d, CPU가 다른 짝 %d" % (len(A), len(B), len(ks), len(errs),
        sum(not g["ok"] for x in (A, B) for g in x.values() if "who" in g), sum(A[k]["who"] != B[k]["who"] for k in ks), sum(A[k]["cpu"] != B[k]["cpu"] for k in ks)))
    print("CPU", dict(Counter(A[k]["cpu"] for k in ks)), "| 갈래 표시", Counter(B[k]["over"] for k in ks).most_common(2))
    print("| 볼 것 | %s | %s | 짝 차이 (95%% 폭) | 바탕의 몇 %% | |\n|---|---|---|---|---|---|" % (a, b))
    for q, name in (("late", "알아챌 때까지 (초, 예고마다)"), ("free", "내닫을 수 있던 시간 free (초)"), ("act", "그 가운데 알아챈 뒤 act (초)"), ("fullpm", "가득 찬 채 맞음/분"),
            ("hpm", "맞음/분"), ("dpm", "피해/분"), ("score", "판 점수")):
        x, y = [A[k][q] for k in ks], [B[k][q] for k in ks]
        d = ci([v - u for u, v in zip(x, y)])
        print("| %s | %.2f | %.2f | %+.2f (%+.2f~%+.2f) | %+.0f%% | %s |" % (name, mean(x), mean(y), *d, 100 * d[0] / max(mean(x), 1e-9), "가림" if d[1] > 0 or d[2] < 0 else "모름"))
    print("이김 %d → %d (얻음 %d, 잃음 %d)" % (sum(A[k]["win"] for k in ks), sum(B[k]["win"] for k in ks), sum(B[k]["win"] and not A[k]["win"] for k in ks), sum(A[k]["win"] and not B[k]["win"] for k in ks)))
    for q, name in (("dpm", "피해/분"), ("fullpm", "가득 찬 채/분"), ("score", "판 점수")):
        for g in range(3):
            v = [B[k][q] - A[k][q] for k in ks if A[k]["group"] == g]
            if len(v) > 1:
                print("  %s %s: %+.2f (%+.2f~%+.2f)" % (NAMES[g], name, *ci(v)))
    for arm, gs in ((a, A), (b, B)):
        t, h = Counter(), [r for k in ks for r in gs[k]["hits"]]
        for k in ks:
            t.update(gs[k]["tell"])
        full = [r for r in h if r[9] == r[10]]
        print("\n[%s] 맞을 자리에 든 예고 %d, 틈없음 %.0f%%, act 짧음 %.0f%% | 가득 찬 채 맞은 적의 공격 %d, 모두 %d" % (arm, t["n"], 100 * t["no_free"] / t["n"], 100 * t["no_act"] / t["n"], sum(gs[k]["full"] for k in ks), sum(gs[k]["full_all"] for k in ks)))
        for name, rows in (("맞음", h), ("가득 찬 채 맞음", full)):
            c, m = Counter(why(r) for r in rows), sum(r[4] != "-" for r in rows)
            print("  %s %d, 틈을 잰 %d:" % (name, len(rows), m), ", ".join("%s %d (%.0f%%)" % (x, c[x], 100 * c[x] / max(m, 1)) for x in ("짧은 예고", "손이 묶임", "늦음", "판단")), "| 까닭", Counter(r[3] for r in rows).most_common(7))
        bl = Counter()
        for k in ks:
            bl.update(gs[k]["block"])
        s = sum(bl.values()) or 1
        print("  못 내닫던 까닭 (초의 몫):", ", ".join("%s %.0f%%" % (x, 100 * v / s) for x, v in bl.most_common()))
        lost = [gs[k] for k in ks if not gs[k]["win"] and gs[k]["hits"]]
        z = [g["hits"][-1] for g in lost]
        print("  진 판 %d, 진 자리" % len(lost), dict(Counter(g["died"] for g in lost)), "| 마지막에 맞은 것", dict(Counter(why(r) for r in z)), "가득 %d, 남음 %d, 없음 %d" % (
            sum(r[9] == r[10] for r in z), sum(0 < r[9] < r[10] for r in z), sum(r[9] == 0 for r in z)), "|", Counter(r[2] for r in z).most_common(5))
        dm = Counter()
        for r in h:
            dm[r[2]] += r[11]
        print("  피해 큰 공격", [(x, v) for x, v in dm.most_common(6)])


def stage(arm, games, errs):
    G = games[arm]
    V = [g for g in G.values() if "who" in g]
    print("판 %d, 오류 %d, 손이 다른 판 %d, CPU %s" % (len(G), len(errs), sum(not g["ok"] for g in V), dict(Counter(g["cpu"] for g in V))))
    sts = sorted({k[0] for k in G})
    print("| 전장 | 무리 | 이김 | 이긴 몫 95% 폭 | | 판 점수 | 맞음/분 | 피해/분 |\n|---|---|---|---|---|---|---|---|")
    for s in sts + ["모두"]:
        for g in (0, 1, 2, None):
            v = [x for k, x in G.items() if s in (k[0], "모두") and g in (x.get("group"), None)]
            if len(v) < 2:
                continue
            w = sum(x["win"] for x in v)
            by = defaultdict(list)
            for x in v:
                by[x["who"]].append(x)
            per = lambda q: ci([mean(float(x[q]) for x in xs) for xs in by.values()])
            if s == "모두" or len(v) > len(by):  # 한 사람이 여러 판: 사람 단위 폭
                m, lo, hi = (100 * z for z in per("win"))
                lo, hi = max(lo, 0), min(hi, 100)
            else:
                lo, hi = wilson(w, len(v))
            print("| %s | %s | %d/%d | %.0f%% (%.0f~%.0f) | %s | %.2f (%.2f~%.2f) | %.1f (%.1f~%.1f) | %.0f (%.0f~%.0f) |" % (s, NAMES[g] if g is not None else "**모두**", w, len(v), 100 * w / len(v), lo, hi,
                "모름" if hi - lo > WIDE else "", *per("score"), *per("hpm"), *per("dpm")))
    print("\n가장 많이 맞은 공격 셋 (번, 피해, 맞은 사람 수)")
    for s in sts:
        n, dm, who = Counter(), Counter(), defaultdict(set)
        for k, x in G.items():
            for r in x["hits"] if k[0] == s else []:
                name = r[2] if r[2] != "-" else "예고 정보 없음 (%s)" % r[3]
                n[name] += 1
                dm[name] += r[11]
                who[name].add(x["who"])
        print("  %s (모두 %d번, 피해 %d):" % (s, sum(n.values()), sum(dm.values())), " · ".join("%s %d번 %d, %d명" % (a, c, dm[a], len(who[a])) for a, c in n.most_common(5)))
    print("\n같은 사람의 다른 전장 평균과의 차이 (사람마다 그 전장 평균 − 다른 전장들의 평균)")
    for s in sts:
        for q, name, z in (("score", "판 점수", 1), ("win", "이긴 몫 %p", 100), ("dpm", "피해/분", 1)):
            cell = defaultdict(lambda: defaultdict(list))
            for k, x in G.items():
                cell[x["who"]][k[0]].append(z * float(x[q]))
            d = [mean(v[s]) - mean(mean(v[o]) for o in v if o != s) for v in cell.values() if s in v and len(v) > 1]
            if len(d) > 1:
                c, loo = ci(d), [mean(d[:i] + d[i + 1:]) for i in range(len(d))]
                print("  %s %s %+.2f (%+.2f~%+.2f) %s, 한 사람 빼면 %+.2f~%+.2f" % (s, name, *c, "가림" if c[1] > 0 or c[2] < 0 else "모름", min(loo), max(loo)))
    for s in sts:
        lost = [x for k, x in G.items() if k[0] == s and not x["win"]]
        print("  %s 진 판 %d, 진 자리 %s, 사람 %s" % (s, len(lost), dict(Counter(x["died"] for x in lost)), sorted((NAMES[x["group"]], x["who"]) for x in lost)))


def cross(arm, heroes, stages, games, errs):
    cell = {(h, s): {x["who"]: x for k, x in games[arm].items() if k[1] == h and k[0] == s} for h in heroes for s in stages}
    who = sorted(set.intersection(*[set(v) for v in cell.values()]))
    print("오류 %d, 네 칸을 다 한 사람 %d" % (len(errs), len(who)))
    print("| 영웅 | 전장 | 이김 | 판 점수 | 피해/분 |\n|---|---|---|---|---|")
    for (h, s), v in cell.items():
        print("| %s | %s | %d/%d | %.2f (%.2f~%.2f) | %.0f (%.0f~%.0f) |" % (h, s, sum(x["win"] for x in v.values()), len(v), *ci([x["score"] for x in v.values()]), *ci([x["dpm"] for x in v.values()])))
    (a, b), (p, q) = heroes, stages
    for m, name in (("score", "판 점수"), ("dpm", "피해/분")):
        g = lambda h, s, w: cell[h, s][w][m]
        for label, f in (("영웅 몫", lambda w: (g(b, p, w) - g(a, p, w) + g(b, q, w) - g(a, q, w)) / 2), ("전장 몫", lambda w: (g(a, q, w) - g(a, p, w) + g(b, q, w) - g(b, p, w)) / 2),
                ("어울림", lambda w: g(b, q, w) - g(a, q, w) - g(b, p, w) + g(a, p, w))):
            d = [f(w) for w in who]
            c, loo = ci(d), [mean(d[:i] + d[i + 1:]) for i in range(len(d))]
            print("  %s %s %+.2f (%+.2f~%+.2f) %s, 한 사람 빼면 %+.2f~%+.2f" % (name, label, *c, "가림" if c[1] > 0 or c[2] < 0 else "모름", min(loo), max(loo)))


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    if sys.argv[1] == "pair":
        pair(sys.argv[2], sys.argv[3], *load(sys.argv[4:]))
    elif sys.argv[1] == "cross":
        cross(sys.argv[2], sys.argv[3].split(","), sys.argv[4].split(","), *load(sys.argv[5:]))
    else:
        stage(sys.argv[2], *load(sys.argv[3:]))
