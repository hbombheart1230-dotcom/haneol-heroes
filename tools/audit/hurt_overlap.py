#!/usr/bin/env python3
"""맞은 순간 앞뒤에 내 공격 신호가 얼마나 겹치나 (hurt_overlap_trace.gd의 [ho] 줄을 센다).

  python tools/audit/hurt_overlap.py <로그…> [--win 120] [--gap 120] [--quiet 0]

- 겹침 = 맞은 때 ±win ms 안에 내 진동 부탁·멈춤·흔들림·적 맞은 번쩍이 하나라도 있는 비율.
- 진동은 게임과 같은 간격 규칙(Haptics.passes_gap: gap ms, 더 세면 50ms)을 판 시각으로 다시 돌려, 맞음 진동이 삼켜진 비율을 센다.
  --quiet N: 고친 뒤 규칙 (맞음은 늘 나가고, 그 뒤 N ms 동안 내 진동은 쉼).
- 큰 순간(moment:*) 진동은 시뮬에서 안 나오므로 data/audio/big_moments.tres의 hap을 읽어 같이 넣는다.
"""
import argparse
import re
import sys

sys.stdout.reconfigure(encoding="utf-8")


def moments(path="data/audio/big_moments.tres"):
    t = open(path, encoding="utf-8").read()
    out = {}
    for m in re.finditer(r'&"(\w+)": \{(.*?)\n\}', t, re.S):
        h = re.search(r'"hap": \[(\d+), ([\d.]+)\]', m.group(2))
        if h:
            out[m.group(1)] = (int(h.group(1)), float(h.group(2)))
    return out


def games(paths):
    out = []
    for p in paths:
        cur = None
        for line in open(p, encoding="utf-8", errors="replace"):
            m = re.match(r"\[ho\] (\d+) (\w+) ?(.*)", line)
            if not m:
                continue
            t, k, rest = int(m.group(1)), m.group(2), m.group(3).split()
            if k == "game":
                cur = []
                out.append((rest[0], cur))
            elif cur is not None:
                cur.append((t, k, rest))
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("logs", nargs="+")
    ap.add_argument("--win", type=int, default=120)
    ap.add_argument("--gap", type=int, default=120)
    ap.add_argument("--quiet", type=int, default=0)
    a = ap.parse_args()
    bm = moments()
    n = 0
    over = {"진동": 0, "멈춤": 0, "흔들림": 0, "번쩍": 0, "하나라도": 0, "셋 이상": 0}
    swallowed = weaker = light = light_lost = 0
    amounts, before, after, snds = [], 0, 0, 0
    attack = re.compile(r"^(slash|hit|thud|mat_|w_|confirm|counter|skill_drum|gugak)")
    for _, ev in games(a.logs):
        haps = []
        for t, k, r in ev:
            if k == "hap":
                haps.append((t, r[0], int(r[1]) * float(r[2])))
            elif k == "snd" and r[0].startswith("moment:") and r[0][7:] in bm:
                ms, amp = bm[r[0][7:]]
                haps.append((t, "moment", ms * amp))
        last_t, last_p, quiet, fate = -10**9, 0.0, -10**9, {}
        for t, who, p in sorted(haps, key=lambda x: x[0]):
            if a.quiet and who == "hurt":
                ok, quiet = True, t + a.quiet
            elif a.quiet and t < quiet and who != "moment":
                ok = False
            else:
                ok = t - last_t >= a.gap or (p > last_p and t - last_t >= 50)
            if who in ("hurt", "light"):
                fate[(t, who)] = ok
            if ok:
                last_t, last_p = t, p
        for t, k, r in ev:
            if k == "light":
                light += 1
                light_lost += not fate.get((t, "light"), True)
            if k != "hurt":
                continue
            n += 1
            amounts.append(int(r[0]) / max(int(r[1]), 1))
            near = [(x, y, z) for x, y, z in ev if abs(x - t) <= a.win]
            h = [x for x, who, p in haps if who in ("mine", "moment") and abs(x - t) <= a.win]
            strong = [p for x, who, p in haps if who in ("mine", "moment") and abs(x - t) <= a.win and p >= 18]
            st = [x for x, y, z in near if y == "stop" and z[-1] != "hero_hurt"]
            sh = [x for x, y, z in near if y == "shake" and not (x - t in (0, 16, 17) and float(z[0]) >= 0.35)]
            fl = [x for x, y, z in near if y == "flash"]
            over["진동"] += bool(h)
            over["멈춤"] += bool(st)
            over["흔들림"] += bool(sh)
            over["번쩍"] += bool(fl)
            c = bool(h) + bool(st) + bool(sh) + bool(fl)
            over["하나라도"] += c > 0
            over["셋 이상"] += c > 2
            weaker += bool(strong)
            before += any(x < t for x in fl)
            after += any(x > t for x in fl)
            snds += sum(1 for x, y, z in near if y == "snd" and attack.match(z[0]))
            swallowed += not fate.get((t, "hurt"), True)
    if n == 0:
        sys.exit("맞은 것이 없다")
    print("맞음 %d번 (판 %d), 가벼운 맞음 %d번" % (n, len(games(a.logs)), light))
    for k, v in over.items():
        print("  ±%dms %s 겹침 %d (%.0f%%)" % (a.win, k, v, 100.0 * v / n))
    print("  맞음 진동(18)보다 세거나 같은 내 진동이 곁에 %d (%.0f%%)" % (weaker, 100.0 * weaker / n))
    print("  맞음 진동이 삼켜짐 %d (%.0f%%) · 가벼운 맞음 진동이 삼켜짐 %d/%d" % (swallowed, 100.0 * swallowed / n, light_lost, light))
    print("  곁의 내 공격 소리 부탁 평균 %.1f개" % (snds / n))
    s = sorted(amounts)
    print("  잃은 몫: 가운데 %.0f%%, 위 사분위 %.0f%%, 최대 %.0f%%, 18%% 이상 %d번" % (100 * s[n // 2], 100 * s[n * 3 // 4], 100 * s[-1], sum(x >= 0.18 for x in s)))


if __name__ == "__main__":
    main()
