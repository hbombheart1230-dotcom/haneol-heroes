"""사람 판이 봇 여덟 손의 폭 안에 드나 (12-25, 봇 18). record_compare.py는 평균을, 이것은 버릇의 폭을 본다.
쓰기: python -I -X utf8 tools/sim/record_rank.py --bot <gdunit-merged/gdunit-scripts.txt ...> --human <run_*.csv ...> [--per 3]
  손마다 판을 모아 버릇을 하나씩 내고 (사람 = 기준 여덟의 차례, 씨앗 11 + 7k를 per개씩), 사람의 값이 여덟의 가장 작은 값~가장 큰 값 안인지 적는다.
  피해·시간은 이긴 판·진 판을 섞으면 어긋난다 (이긴 사람을 진 봇까지 넣은 가운데 값과 견주면 봇이 못해 보인다) → 물결 표는 이긴 판끼리·그 물결에서 진 판끼리.
gdunit-merged는 줄을 가나다차례로 섞으므로 시간으로 다시 줄 세운다. 물결 이름도 고친다: 중장 물결은 게임이 boss로 적고, 대장이 쓰러진 뒤는 다시 w6으로 적는다.
사람 기록은 읽기만, 공개 저장소에 올리지 않는다.
"""
import argparse, csv, glob, json, re
from collections import Counter, defaultdict

COLS = ("t,wave,dmg,cause,enemy,rank,kind,tag,ctr,wind,floor,sfx,vis0,vis,hid,behind,state,multi,dist,lv,near,tells,"
        "row,hero,ch,ch_max,ch_before,tell_s,tell_rank,tell_dist,insides,ang").split(",")
REC = re.compile(r"\[vs-rec\] (\S+) seed (\d+): (.*)$")
BOT = re.compile(r"\[bot\] (\S+) miss 0 seed (\d+): bot=(\S+) .*? \| (\{.*\})\s*$")
WAVES = ["w1", "w2", "w3", "w4", "w5", "w6", "boss"]


def num(v):
    try:
        return float(v)
    except (TypeError, ValueError):
        return 0.0


def game(head, rows):
    if int(head.get("rec", 1)) < 2:  # 옛 기록의 sfx 0 = 없음이거나 공통 예고음 → 모름 (record_compare.old_sound와 같은 규칙, 12-25)
        for r in rows:
            r["sfx"] = "" if r.get("sfx") == "0" else r.get("sfx", "")
    rows.sort(key=lambda r: num(r["t"]))
    last = max([int(r["wave"][1:]) for r in rows if re.fullmatch(r"w\d+", r["wave"])], default=0)
    now, later = 0, [0] * len(rows)
    for i in range(len(rows) - 1, -1, -1):
        later[i] = now
        if re.fullmatch(r"w\d+", rows[i]["wave"]):
            now = max(now, int(rows[i]["wave"][1:]))
    now = 0
    for i, r in enumerate(rows):
        if re.fullmatch(r"w\d+", r["wave"]):
            now = int(r["wave"][1:])
        elif r["wave"] == "boss" and (later[i] > now or 0 < last < 6):
            r["wave"] = "w%d" % max(now, 1)
    boss = [i for i, r in enumerate(rows) if r["wave"] == "boss"]
    if boss:
        rows = rows[:boss[-1] + 1]
    return {"win": head.get("result") == "이김", "head": head, "rows": rows, "at": rows[-1]["wave"] if rows else ""}


def head_of(line):
    return dict(kv.split("=", 1) for kv in line.lstrip("# ").split(" ") if "=" in kv)


def humans(paths):
    out = []
    for p in paths:
        for f in sorted(glob.glob(p)):
            ls = open(f, encoding="utf-8", errors="replace").read().splitlines()
            if len(ls) > 2:
                out.append(game(head_of(ls[0]), list(csv.DictReader(ls[1:]))))
    return out


def bots(paths):
    recs, stat = defaultdict(list), {}
    for p in paths:
        for f in sorted(glob.glob(p, recursive=True)):
            for l in open(f, encoding="utf-8", errors="replace"):
                m = REC.match(l.rstrip("\n"))
                if m:
                    recs[(f, m[1], int(m[2]))].append(m[3])
                    continue
                m = BOT.match(l)
                if m:
                    stat[(f, m[1], int(m[2]))] = json.loads(m[4])
    out = []
    for k, ls in recs.items():
        head = [l for l in ls if l.startswith("#")]
        if head:
            g = game(head_of(head[0]), [dict(zip(COLS, l.split(","))) for l in ls if l[0] not in "#t"])
            g.update(seed=k[2], stat=stat.get(k, {}))
            out.append(g)
    return out


def share(a, b):
    return 100.0 * a / b if b else None


## 내닫기마다 까닭 표시 (12-25 사용자: 예고 없이 내닫는 때는 '탕약 먹을 때, 지도 넘어갈 때'):
##  move = 적이 하나도 없음 (거리 칸이 비어 있다: 물결 사이·구역 넘기·그때의 탕약), potion = 예고 없이 내닫고 POTION초 안에 탕약을 먹음, fight = 나머지.
POTION = 1.5


def mark(g):
    ate = [num(r["t"]) for r in g["rows"] if r["row"] == "heal" and r["tag"] == "potion"]
    for r in g["rows"]:
        if r["row"] == "dash":
            t = num(r["t"])
            r["why"] = "move" if r["dist"] == "" else ("potion" if r["tell_s"] == "" and any(0 <= x - t <= POTION for x in ate) else "fight")


## 버릇 한 벌: 판 여럿을 모아서. '싸움 중' = 적이 있고 탕약 가는 길이 아님 (그 밖의 줄도 모두 싸움 중만).
def habits(games):
    for g in games:
        mark(g)
    every = [r for g in games for r in g["rows"] if r["row"] == "dash"]
    d = [r for r in every if r["why"] == "fight"]
    entry = [r for g in games for r in first_dashes(g)]
    quiet = [r for r in d if r["tell_s"] == ""]
    dist = [num(r["dist"]) for r in d if r["dist"] != ""]
    hit = after = 0
    sec = 0.0
    for g in games:
        ts = [num(r["t"]) for r in g["rows"] if r["row"] == "dash"]
        if g["rows"]:
            sec += num(g["rows"][-1]["t"]) - num(g["rows"][0]["t"])
        for r in g["rows"]:
            if r["row"] == "hit":
                hit += 1
                after += any(0 <= x - num(r["t"]) < 1.0 for x in ts)
    q = [num(r["dist"]) for r in quiet if r["dist"] != ""]
    out = {"내닫기/분 (모두)": 60 * len(every) / sec if sec else None,
           "물결 사이 내닫기 % (모두 가운데)": share(sum(r["why"] == "move" for r in every), len(every)),
           "탕약 가는 내닫기 % (모두 가운데)": share(sum(r["why"] == "potion" for r in every), len(every)),
           "물결 첫 내닫기의 남은 칸": sum(num(r["ch_before"]) / max(num(r["ch_max"]), 1) for r in entry) / len(entry) if entry else None,
           "마지막 칸으로 %": share(sum(num(r["ch_before"]) <= 1 for r in d), len(d)),
           "가득일 때 %": share(sum(r["ch_before"] == r["ch_max"] for r in d), len(d)),
           "싸움 중 예고 없이 %": share(len(quiet), len(d)),
           "예고 없이·130px 안 %": share(sum(x < 130 for x in q), len(d)),
           "예고 없이·320px 밖 %": share(sum(x > 320 for x in q), len(d)),
           "맞고 1초 안 내닫기 %": share(after, hit),
           "맞을 때 빈칸 %": share(sum(num(r["ch"]) <= 0 for g in games for r in g["rows"] if r["row"] == "hit"), hit),
           "내닫을 때 150px 안 적": sum(num(r["near"]) for r in d) / len(d) if d else None,
           "내닫을 때 가까운 적 (가운데 px)": sorted(dist)[len(dist) // 2] if dist else None}
    s = [g["stat"] for g in games if g.get("stat")]
    if s:
        rej = sum(x.get("dash_rej", 0) + x.get("dash_habit", {}).get("blocked", 0) for x in s)
        out["빈칸에 누름 %"] = share(rej, rej + sum(x.get("dash_all", 0) for x in s))
    return out


## 물결마다 적이 처음 있을 때의 내닫기 (첫 물결은 뺌): 그때 칸이 얼마나 차 있었나.
def first_dashes(g):
    out, idle = [], False
    for r in g["rows"]:
        if r["row"] == "dash":
            if r["why"] != "move" and idle:
                out.append(r)
            idle = r["why"] == "move"
    return out


def fmt(v):
    return "-" if v is None else ("%.1f" % v if abs(v) < 10 else "%.0f" % v)


def wave_row(games, w):
    dmg = sec = hits = n = 0
    for g in games:
        rs = [r for r in g["rows"] if r["wave"] == w]
        t = num(rs[-1]["t"]) - num(rs[0]["t"]) if rs else 0
        if t < 3:
            continue
        n += 1
        sec += t
        h = [r for r in rs if r["row"] == "hit"]
        hits += len(h)
        dmg += sum(num(r["dmg"]) for r in h)
    return "%d판 %.0f초 맞음/분 %.1f 피해/분 %.0f" % (n, sec / n, 60 * hits / sec, 60 * dmg / sec) if n and sec else "-"


## [bot] 줄의 why·crowd (봇 18과 함께 들어간 셈)를 물결 하나에서 모은다.
def reasons(games, w):
    why, cr = Counter(), [0.0] * 8
    for g in games:
        for k, v in g.get("stat", {}).get("why", {}).get(w, {}).items():
            why[k] += v[1]
        for i, v in enumerate(g.get("stat", {}).get("crowd", {}).get(w, [])):
            cr[i] += v
    t = sum(why.values())
    a = ", ".join("%s %.0f%%" % (k, 100 * v / t) for k, v in why.most_common()) if t else "-"
    if cr[0] <= 0:
        return a
    n = max(cr[3], 1)
    return a + " | 정예 둘 이상 %.0f초, 둘 넘게 250px 안 %.0f%%, 바꿈/분 %.0f, 가장 가까운 %.0fpx, 내닫기 가운데로 %.0f%% 밖으로 %.0f%% 옆 %.0f%%" % (
        cr[0], 100 * cr[1] / cr[0], 60 * cr[2] / cr[0], cr[7] / cr[0], 100 * cr[4] / n, 100 * cr[5] / n, 100 * cr[6] / n)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--bot", nargs="+", required=True)
    ap.add_argument("--human", nargs="*", default=[])
    ap.add_argument("--per", type=int, default=3)
    a = ap.parse_args()
    hs, bs = humans(a.human), bots(a.bot)
    who = defaultdict(list)
    for g in bs:
        who[(g["seed"] - 11) // (7 * a.per)].append(g)
    rows = {k: habits(v) for k, v in sorted(who.items())}
    print("봇 %d판, 이김 %d, 진 곳 %s | 사람 %s" % (len(bs), sum(g["win"] for g in bs), dict(Counter(g["at"] for g in bs if not g["win"])),
                                           ["이김" if g["win"] else "짐 " + g["at"] for g in hs]))
    print("| 버릇 | 사람 | 봇 여덟 손 (작은 차례) | 안에 드나 |\n|---|---|---|---|")
    hh = habits(hs) if hs else {}
    for k in habits(bs):
        v = sorted(r[k] for r in rows.values() if r.get(k) is not None)
        x = hh.get(k)
        ok = "-" if x is None or not v else ("예" if v[0] <= x <= v[-1] else "아니오")
        print("| %s | %s | %s | %s |" % (k, fmt(x), " ".join(fmt(y) for y in v), ok))
    print("| 물결 | 이긴 사람 | 이긴 봇 | 거기서 진 사람 | 거기서 진 봇 |\n|---|---|---|---|---|")
    for w in WAVES:
        print("| %s | %s |" % (w, " | ".join(wave_row([g for g in src if (g["win"] if win else not g["win"] and g["at"] == w)], w)
                                          for win in (True, False) for src in (hs, bs))))
    for w in ("w3", "boss"):
        print("%s 맞은 까닭 (피해 몫) 이긴 판: %s" % (w, reasons([g for g in bs if g["win"]], w)))
        print("%s 맞은 까닭 (피해 몫) 거기서 진 판: %s" % (w, reasons([g for g in bs if not g["win"] and g["at"] == w], w)))


if __name__ == "__main__":
    main()
