#!/usr/bin/env python3
"""pair_run.gd의 줄을 갈래끼리 짝지어 견준다.  python pair_read.py <gdunit-scripts.txt> [바탕 갈래=base]
만주는 맞은 수 말고 받은 피해로 견준다: 들불이 0.5초마다 2씩 데어 수의 46%, 피해의 11%다 (봇 20 보통 24판, 12-26).
같은 씨앗끼리의 차이(갈래 - 바탕)와 그 95% 어림(씨앗을 다시 뽑기 4000번). 사람 여덟 x 씨앗 셋이라 씨앗은 서로 완전히 따로는 아니다."""
import json, random, re, sys
from collections import defaultdict

GAME = re.compile(r"^\[vs-game\] (\S+) \S+ miss \S+ seed (\d+): (\w+) total ([\d.]+), boss_at (-?[\d.]+).*? hp (-?\d+)/(\d+), taken (\d+).*?hand=(\S+)")


def read(path):
    g = defaultdict(dict)
    for l in open(path, encoding="utf-8", errors="replace"):
        m = GAME.match(l)
        if m:
            g[m[1]].setdefault(int(m[2]), {}).update(win=m[3] == "WIN", total=float(m[4]), boss_at=float(m[5]), hp=int(m[6]), taken=int(m[8]), hand=m[9])
        elif l.startswith("[bot] ") and " | {" in l:
            arm, seed = re.match(r"\[bot\] (\S+) .*?seed (\d+):", l).groups()
            j = json.loads(l[l.index(" | {") + 3:])
            r = g[arm].setdefault(int(seed), {})
            r["focus"], r["hits"] = j.get("focus", {}), j["hits"]
            r["target"] = j.get("target", {})
            r["why"] = {}
            for w in j["why"].values():
                for k, v in w.items():
                    r["why"][k] = r["why"].get(k, 0) + v[0]
        elif l.startswith("[vs-rec] "):
            arm, seed, rest = re.match(r"\[vs-rec\] (\S+) .*?seed (\d+): (.*)", l).groups()
            g[arm].setdefault(int(seed), {}).setdefault("rec", []).append(rest)
    return g


def boot(v):
    r = random.Random(1)
    m = sorted(sum(r.choice(v) for _ in v) / len(v) for _ in range(4000))
    return "%+.2f (%+.2f ~ %+.2f)" % (sum(v) / len(v), m[100], m[3899])


def same_until(a, b):
    """두 판의 기록이 처음 갈라지는 줄 번호, 끝까지 같으면 None."""
    for i, (x, y) in enumerate(zip(a, b)):
        if x != y:
            return i
    return None if len(a) == len(b) else min(len(a), len(b))


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    g, base = read(sys.argv[1]), (sys.argv[2:] or ["base"])[0]
    per_min = lambda r, x: x / r["total"] * 60
    late = lambda r, i=0: r["focus"]["late"][i]
    for arm, rs in g.items():
        ok = [r for r in rs.values() if "focus" in r and "total" in r]
        s = lambda f: sum(f(r) for r in ok)
        t = s(lambda r: r["total"])
        print("%s: %d판, 이김 %d, 맞음 %d (분마다 %.2f), 피해 분마다 %.1f" % (arm, len(ok), s(lambda r: r["win"]), s(lambda r: r["hits"]), s(lambda r: r["hits"]) / t * 60, s(lambda r: r["taken"]) / t * 60))
        print("  맞을 예고 %d, 겹쳐 뜸 %d, 앞 판단이 안 끝남 %d, 한 판단 %d, 밀림 %d, 밀린 시간 %.1f초" % tuple(s(lambda r, k=k: r["focus"][k]) for k in ("threat", "over", "open", "one", "queued", "wait_s")))
        print("  알아채기 전 맞음 [모두, 겹쳐 뜸, 한 판단, 밀린 것, 안 밀렸으면 알아챘을 것]:", [s(lambda r, i=i: late(r, i)) for i in range(5)], "피해", [s(lambda r, i=i: r["focus"]["late_dmg"][i]) for i in range(5)])
        n = s(lambda r: r["target"].get("picks", 0))
        for part in ("wave", "boss"):
            rows = [r["target"].get("room", {}).get(part, {}) for r in ok]
            q = lambda k: sum(x.get(k, 0) for x in rows)
            if q("looks"):
                print("  자리 셈 %s: 본 수 %d, 둘 넘게 %d, 센 적 보임 %d (이미 가장 가까움 %d), 셋 무리 %d | 다른 적을 골랐을 것: 무리 먼저 %.0f%% (더 걸음 평균 %.0fpx), 센 적 먼저 %.0f%% (%.0fpx)" % (
                    part, q("looks"), q("two"), q("tough"), q("on_tough"), q("pack"), 100 * q("crowd") / q("looks"), q("crowd_px") / max(q("crowd"), 1), 100 * q("strong") / q("looks"), q("strong_px") / max(q("strong"), 1)))
        if n:
            print("  누구에게: 다시 정함 %d, 가장 가까운 적이 아님 %d (%.0f%%), 대장 대신 무리 %d" % (n, s(lambda r: r["target"]["far"]), 100.0 * s(lambda r: r["target"]["far"]) / n, s(lambda r: r["target"]["adds"])))
    for arm in g:
        if arm == base:
            continue
        ks = [k for k in sorted(g[base]) if k in g[arm] and all("focus" in x[k] and "total" in x[k] for x in (g[base], g[arm]))]
        p = [(g[base][k], g[arm][k]) for k in ks]
        print("\n%s - %s, 짝 %d" % (arm, base, len(p)))
        print("  이김: 잃음 %d, 얻음 %d" % (sum(a["win"] and not b["win"] for a, b in p), sum(b["win"] and not a["win"] for a, b in p)))
        for name, f in (("알아채기 전/분", lambda r: per_min(r, late(r))), ("겹친 것의 알아채기 전/분", lambda r: per_min(r, late(r, 1))), ("안 겹친 것의 알아채기 전/분", lambda r: per_min(r, late(r) - late(r, 1))), ("맞음/분", lambda r: per_min(r, r["hits"])), ("피해/분", lambda r: per_min(r, r["taken"]))):
            v = [f(b) - f(a) for a, b in p]
            print("  %s: %s, 늘어난 짝 %d · 준 짝 %d" % (name, boot(v), sum(x > 0 for x in v), sum(x < 0 for x in v)))
        both = [b["boss_at"] - a["boss_at"] for a, b in p if a["boss_at"] > 0 and b["boss_at"] > 0]
        print("  대장까지 (초, 둘 다 만난 짝 %d): %s" % (len(both), boot(both) if both else "-"))
        early, same = [], 0
        for k, (a, b) in zip(ks, p):
            ra, rb = ([x for x in r.get("rec", []) if x[:1].isdigit()] for r in (a, b))  # 모은 파일은 정렬돼 머리줄이 뒤로 간다 → 빼고 센다
            t, first = same_until(ra, rb), b["focus"]["first_n"]
            first -= (len(b.get("rec", [])) - len(rb)) if first >= 0 else 0
            same += t is None
            if t is not None and (first < 0 or t < first):
                early.append((k, t, first))
        print("  끝까지 같은 판 %d, 첫 밀림보다 먼저 갈라진 판 %s" % (same, early))


if __name__ == "__main__":
    main()
