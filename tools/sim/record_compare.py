"""사람과 봇을 물결마다 같은 자로 (12-24 메인): 사용자 폰의 맞은 기록 (hitlog run_*.csv)과 봇 판의 [vs-rec] 줄 (같은 게임 코드가 적은 같은 칸).
쓰기: python -I -X utf8 tools/sim/record_compare.py --bot <시뮬 출력 txt...> --human <run_*.csv...> [--stage 이름] [--diff 0]
칸 (구간 = w1~w6·boss, 그 구간에 닿은 판의 평균):
  초 = 그 구간의 첫 줄~마지막 줄 (사람도 봇도 같은 방법이라 실제보다 조금 짧다) · 맞음 · 피해 · 피해/분 · 한 방 = 피해 ÷ 맞음
  졸병·정예·대장·그밖 % = 누가 준 피해인가 (rank 칸, 중장은 정예에 든다 → 아래 '많이 준 적'의 이름으로 가른다) · 화면 밖 % = 맞을 때 친 적이 안 보임 (vis 0)
  회복 = heal 줄 합 (탕약 몫) · 내닫기/분 · 빈칸 % = 내닫을 때 남은 칸이 1 이하
중장 물결 (w3)은 기록에 boss로 적히므로 되돌려 w3에 넣는다 (relabel).
대장 바로로 연 기록 (w1~w5 줄이 없음)은 물결 구간에 안 든다. 사람 기록은 읽기만, 공개 저장소에 올리지 않는다. 사람 판이 적으면 표는 참고만.
27.1까지의 기록에는 heal 줄이 없다 → 회복 칸은 '-'.
"""
import argparse, csv, glob, os, re, sys
from collections import Counter, defaultdict

SEGS = ["w1", "w2", "w3", "w4", "w5", "w6", "boss"]
REC = re.compile(r"\[vs-rec\] (\S+) seed (\d+): (.*)$")


def old_sound(head, rows):
    """옛 기록 (머리줄 rec 없음)의 sfx 0은 '소리 없음'이 아니라 '없음이거나 공통 예고음' → 빈칸(모름)으로 (12-25). rec=2부터 0 없음 · 1 제 소리 · 2 공통음."""
    if int(head.get("rec", 1)) < 2:
        for r in rows:
            if r.get("sfx") == "0":
                r["sfx"] = ""
    return rows


def game(lines):
    head = dict(kv.split("=", 1) for kv in lines[0].lstrip("# ").split(" ") if "=" in kv)
    return {"head": head, "rows": old_sound(head, list(csv.DictReader(lines[1:])))}


def humans(paths):
    return [game(ls) for p in paths for f in sorted(glob.glob(p)) for ls in [open(f, encoding="utf-8", errors="replace").read().splitlines()] if len(ls) > 2]


def bots(paths):
    out = defaultdict(list)
    for p in paths:
        for f in sorted(glob.glob(p, recursive=True)):
            for l in open(f, encoding="utf-8", errors="replace"):
                m = REC.match(l.rstrip("\n"))
                if m:
                    out[(f, m[1], m[2])].append(m[3])
    return [game(v) for v in out.values() if len(v) > 2]


def num(v):
    try:
        return float(v)
    except (TypeError, ValueError):
        return 0.0


def relabel(rows):
    """게임은 중장이 살아 있어도 wave=boss로 적는다 (HitRecordLog._wave = 우두머리 무리가 있나). 뒤에 더 큰 물결이 또 오면 그 줄은 중장 물결 (w3)이다."""
    later, last = [0] * len(rows), 0
    for i in range(len(rows) - 1, -1, -1):
        later[i] = last
        m = re.fullmatch(r"w(\d+)", rows[i]["wave"])
        last = max(last, int(m[1]) if m else 0)
    now = 0
    for i, r in enumerate(rows):
        m = re.fullmatch(r"w(\d+)", r["wave"])
        if m:
            now = int(m[1])
        elif r["wave"] == "boss" and later[i] > now > 0:
            r["wave"] = "w%d" % now
    return rows


def segments(g):
    out = {}
    relabel(g["rows"])
    for s in SEGS:
        rs = [r for r in g["rows"] if r["wave"] == s]
        if not rs:
            continue
        ts = [num(r["t"]) for r in rs]
        hit = [r for r in rs if r["row"] in ("hit", "")]
        heal = [r for r in rs if r["row"] == "heal"]
        dash = [r for r in rs if r["row"] == "dash"]
        by = Counter()
        foe = Counter()
        for r in hit:
            by[r["rank"] if r["rank"] in ("grunt", "elite", "boss") else "other"] += num(r["dmg"])
            foe[r["enemy"] or r["cause"] or "?"] += num(r["dmg"])
        out[s] = {"s": max(ts) - min(ts), "n": len(hit), "dmg": sum(num(r["dmg"]) for r in hit), "by": by, "foe": foe,
                  "off": sum(1 for r in hit if r["vis"] == "0"), "heal": sum(num(r["dmg"]) for r in heal),
                  "pot": sum(num(r["dmg"]) for r in heal if r["tag"] == "potion"), "dash": len(dash),
                  "dry": sum(1 for r in dash if num(r["ch_before"]) <= 1)}
    if not any(s in out for s in SEGS[:5]):  # 대장 바로: w6 이름으로 적힌 등장 앞 몇 줄은 물결이 아니다
        out.pop("w6", None)
    return out


def table(name, games):
    has_heal = any(r["row"] == "heal" for g in games for r in g["rows"])
    print("\n%s: %d판" % (name, len(games)))
    print("| 구간 | 판 | 초 | 맞음 | 피해 | 피해/분 | 한 방 | 졸병·정예·대장·그밖 % | 화면 밖 % | 회복 (탕약) | 내닫기/분 | 빈칸 % | 많이 준 적 |")
    print("|---|---|---|---|---|---|---|---|---|---|---|---|---|")
    segs = [segments(g) for g in games]
    for s in SEGS:
        v = [x[s] for x in segs if s in x]
        if not v:
            continue
        k = len(v)
        t = lambda key: sum(x[key] for x in v)
        dmg, sec, by, foe = t("dmg"), t("s"), Counter(), Counter()
        for x in v:
            by.update(x["by"])
            foe.update(x["foe"])
        pct = lambda a, b: "%.0f" % (100.0 * a / b) if b else "-"
        print("| %s | %d | %.0f | %.1f | %.0f | %s | %s | %s | %s | %s | %s | %s | %s |" % (
            s, k, sec / k, t("n") / k, dmg / k, "%.0f" % (60 * dmg / sec) if sec else "-", "%.1f" % (dmg / t("n")) if t("n") else "-",
            "·".join(pct(by[r], dmg) for r in ("grunt", "elite", "boss", "other")), pct(t("off"), t("n")),
            "%.0f (%.0f)" % (t("heal") / k, t("pot") / k) if has_heal else "-", "%.0f" % (60 * t("dash") / sec) if sec else "-",
            pct(t("dry"), t("dash")), ", ".join("%s %.0f" % (e, d / k) for e, d in foe.most_common(3))))


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--bot", nargs="*", default=[])
    ap.add_argument("--human", nargs="*", default=[])
    ap.add_argument("--stage", default="")
    ap.add_argument("--diff", default="")
    ap.add_argument("--score", nargs="*", default=[], help="판 점수 짝 차이 (첫 파일 = 바탕, tools/sim/run_score.py)")
    a = ap.parse_args()
    if a.score:
        sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
        import run_score
        run_score.report(a.score)
        sys.exit(0)
    ok = lambda g: a.stage in g["head"].get("stage", "") and (not a.diff or g["head"].get("difficulty") == a.diff)
    table("사람", [g for g in humans(a.human) if ok(g)])
    table("봇", [g for g in bots(a.bot) if ok(g)])
