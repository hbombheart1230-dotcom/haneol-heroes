"""회복 견줌 표 (12-24 메인): 봇 판의 [vs-heals] 줄과 사람 기록 (hitlog csv, row=heal)을 같은 칸으로.
쓰기: python -I -X utf8 tools/sim/heal_compare.py --bot <시뮬 출력 txt...> --human <run_*.csv...> [--stage 이름]
칸: 구간 (물결들·대장전)마다 판당 회복 건수·합·출처별 합·채우기 직전 잃어 있던 체력 (가운데값), 대장전은 초당도.
사람 기록에는 체력 칸이 없어 '잃어 있던 체력'은 그 판의 맞음 합 − 회복 합으로 셈한다 (둘 다 실제로 바뀐 양).
봇은 최대 체력 − 채운 뒤 체력 + 찬 양. 사람 기록은 읽기만 하고 공개 저장소에 올리지 않는다.
이 표는 난이도 결정에는 아직 쓰지 않는다.
"""
import argparse, glob, json, re, statistics as st
from collections import defaultdict

SRC = ["potion", "level", "rally", "plum", "other"]


def seg(wave):
    return "boss" if wave == "boss" else "waves"


def bot_games(paths, stage):
    out = {}
    for pat in paths:
        for f in glob.glob(pat, recursive=True):
            for l in open(f, encoding="utf-8", errors="replace"):
                m = re.match(r"\[vs-(heals|game)\] (?:game )?(\S+) miss \d+% seed (\d+): (.*)", l)
                if not m or (stage and stage not in m.group(2)):
                    continue
                g = out.setdefault((f, m.group(2), m.group(3)), {"heals": [], "boss_s": 0.0})
                if m.group(1) == "heals":
                    for t, w, n, src, hp, mx in json.loads(m.group(4)):
                        g["heals"].append((t, seg(w), n, src, mx - hp + n))
                else:
                    b = re.search(r"boss ([\d.]+),", m.group(4))
                    g["boss_s"] = float(b.group(1)) if b else 0.0
    return list(out.values())


def human_games(paths, stage):
    out = []
    for pat in paths:
        for f in glob.glob(pat, recursive=True):
            ls = open(f, encoding="utf-8", errors="replace").read().splitlines()
            if len(ls) < 3 or (stage and stage not in ls[0]):
                continue
            col = ls[1].split(",")
            g, lost, bt = {"heals": [], "boss_s": 0.0}, 0.0, []
            for l in ls[2:]:
                r = dict(zip(col, l.split(",")))
                row, w = r.get("row", ""), r.get("wave", "")
                if w == "boss" and r.get("t"):
                    bt.append(float(r["t"]))
                if row == "heal":
                    n = float(r["dmg"] or 0)
                    g["heals"].append((float(r["t"]), seg(w), n, r.get("tag", "other"), lost))
                    lost = max(0.0, lost - n)
                elif row in ("", "hit") and r.get("dmg"):
                    lost += float(r["dmg"])
            g["boss_s"] = max(bt) - min(bt) if len(bt) > 1 else 0.0
            out.append(g)
    return out


def table(name, games):
    print("\n%s: %d판 (난이도 결정에는 아직 쓰지 않음)" % (name, len(games)))
    if not games:
        return
    print("| 구간 | 판당 건수 | 판당 회복 합 | " + " | ".join(SRC) + " | 채우기 전 잃어 있던 체력 (가운데) | 초당 |")
    print("|---|---|---|" + "---|" * (len(SRC) + 2))
    for s in ("waves", "boss"):
        hs = [[h for h in g["heals"] if h[1] == s] for g in games]
        by = defaultdict(float)
        for g in hs:
            for h in g:
                by[h[3] if h[3] in SRC else "other"] += h[2]
        lost = [h[4] for g in hs for h in g]
        secs = sum(g["boss_s"] for g in games)
        tot = sum(by.values())
        print("| %s | %.1f | %.1f | %s | %s | %s |" % (
            "대장전" if s == "boss" else "물결", sum(len(g) for g in hs) / len(games), tot / len(games),
            " | ".join("%.1f" % (by[k] / len(games)) for k in SRC),
            "%.0f" % st.median(lost) if lost else "-",
            "%.2f" % (tot / secs) if s == "boss" and secs > 0 else "-"))


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--bot", nargs="*", default=[])
    ap.add_argument("--human", nargs="*", default=[])
    ap.add_argument("--stage", default="")
    a = ap.parse_args()
    table("봇", bot_games(a.bot, a.stage))
    table("사람", human_games(a.human, a.stage))
