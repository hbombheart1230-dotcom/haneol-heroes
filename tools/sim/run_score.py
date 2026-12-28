"""판 점수와 짝 차이 (12-26, docs/design/player_panel.md 28절): 난이도 판단은 이김 수가 아니라 이 점수와 95% 폭으로 한다.
판 점수: 이기면 1 + 끝 체력 몫. 지면 대장 전이면 0.5 × 깬 물결 몫, 대장전이면 0.5 + 0.5 × 대장 체력을 깎은 몫.
쓰기: python -I -X utf8 tools/sim/record_compare.py --score <바탕.txt> <바꾼 것.txt ...>
  (한 파일에 갈래가 여럿인 tools/sim/ap/pair_run.gd 출력은 갈래끼리 견준다: 첫 갈래 = 바탕)
24판은 예고 20% 급의 큰 바뀜만 가린다. 폭이 0을 품으면 '차이 없음'이 아니라 '모름'이다.
"""
import json, os, random, re
from statistics import mean, pstdev

WAVES = 6
GAME = re.compile(r"^\[vs-game\] (?:([\w-]+) )?([a-z0-9_]+)/([a-z_]+) miss \d+% seed (\d+): (WIN|LOSE) total ([\d.]+), boss_at (-?[\d.]+), boss -?[\d.]+, hp (-?\d+)/(\d+), taken (\d+), level (\d+).*?died ([a-z0-9]*)")
BOT = re.compile(r"^\[bot\] (?:([\w-]+) )?([a-z0-9_]+)/([a-z_]+) .*?seed (\d+)\b")


def score(win, hp, hp_max, boss_at, boss_left, died):
    """순수: 한 판의 점수 0~2. 어디서 졌는지 모르면 None."""
    if win:
        return 1.0 + max(hp, 0) / max(hp_max, 1)
    if boss_at >= 0:
        return 0.5 + 0.5 * (1.0 - min(max(boss_left, 0.0), 1.0))
    m = re.match(r"w(\d+)", died or "")
    return 0.5 * (int(m[1]) - 1) / WAVES if m else None


def _tail(line):
    i = line.find(' | {"')  # 손 값 칸 뒤의 셈 (열쇠 차례에 기대지 않는다)
    try:
        return json.JSONDecoder().raw_decode(line[i + 3:])[0] if i >= 0 else {}
    except ValueError:
        return {}


def read(lines):
    """{갈래: {(전장, 영웅, 씨앗): 판}}. 갈래 이름이 없으면 ''."""
    raw = {}
    for l in lines:
        m = GAME.match(l)
        if m:
            raw.setdefault((m[1] or "", (m[2], m[3], int(m[4]))), {}).update(win=m[5] == "WIN", sec=float(m[6]), boss_at=float(m[7]),
                hp=int(m[8]), hp_max=int(m[9]), taken=int(m[10]), level=int(m[11]), died=m[12])
            continue
        m = BOT.match(l)
        if m:
            d = _tail(l)
            who = re.search(r"persona(\d+)", l)
            if who:
                raw.setdefault((m[1] or "", (m[2], m[3], int(m[4]))), {})["who"] = int(who[1])
            if d.get("boss_hp_max", 0) > 0:
                raw.setdefault((m[1] or "", (m[2], m[3], int(m[4]))), {})["left"] = d.get("boss_hp_left", 0) / d["boss_hp_max"]
    out = {}
    for (arm, key), g in raw.items():
        if "win" not in g:
            continue
        g["score"] = score(g["win"], g["hp"], g["hp_max"], g["boss_at"], g.get("left", 1.0), g["died"])
        g["dpm"] = 60.0 * g["taken"] / max(g["sec"], 1.0)
        if g["score"] is not None:
            out.setdefault(arm, {})[key] = g
    return out


def width(xs, n=3000):
    """평균의 95% 폭 (짝 차이를 다시 뽑아). 늘 같은 답이 나오게 난수 씨앗은 고정."""
    rng = random.Random(1)
    m = sorted(mean(rng.choices(xs, k=len(xs))) for _ in range(n))
    return m[int(0.025 * n)], m[int(0.975 * n)]


def width_by(xs, who, n=3000):
    """사람을 먼저 뽑고 그 사람의 판을 뽑은 95% 폭: 여덟 사람에게 기댄 만큼 넓어진다."""
    rng, by = random.Random(1), {}
    for x, w in zip(xs, who):
        by.setdefault(w, []).append(x)
    names = sorted(by)
    m = sorted(mean(x for w in rng.choices(names, k=len(names)) for x in rng.choices(by[w], k=len(by[w]))) for _ in range(n))
    return m[int(0.025 * n)], m[int(0.975 * n)]


def without_one(xs, who):
    """한 사람씩 뺀 평균의 (가장 작은 값, 가장 큰 값): 부호가 바뀌면 한 사람이 만든 결론이다."""
    m = [mean(x for x, w in zip(xs, who) if w != out) for out in sorted(set(who))]
    return min(m), max(m)


def people(a, b, name):
    """사람으로 묶은 줄 (사람을 모르거나 둘이 안 되면 빈 말)."""
    keys = [k for k in sorted(a) if k in b]
    who = [a[k].get("who") for k in keys]
    if None in who or len(set(who)) < 2:
        return []
    out = []
    for key, label, form in (("score", "판 점수", "%+.2f"), ("dpm", "분당 피해", "%+.1f")):
        d = pairs(a, b, key)
        lo, hi = width_by(d, who)
        out.append(("%s 사람 %d명으로 묶은 %s 차이 " + form + " (" + form + "~" + form + ") %s, 한 사람씩 빼면 " + form + "~" + form)
            % (name, len(set(who)), label, mean(d), lo, hi, verdict(lo, hi), *without_one(d, who)))
    return out


def pairs(a, b, key):
    return [b[k][key] - a[k][key] for k in sorted(a) if k in b]


def verdict(lo, hi):
    return "가림" if lo > 0 or hi < 0 else "모름"


def compare(name, a, b):
    """전장마다와 모두의 줄. a = 바탕."""
    rows = ["| %s | 짝 | 이김 | 판 점수 | 차이 (95%% 폭) | | 분당 피해 차이 (95%% 폭) | |" % name, "|---|---|---|---|---|---|---|---|"]
    stages = sorted({k[0] for k in a if k in b})
    for st in stages + ([None] if len(stages) > 1 else []):
        x = {k: g for k, g in a.items() if k in b and st in (None, k[0])}
        y = {k: b[k] for k in x}
        d, p = pairs(x, y, "score"), pairs(x, y, "dpm")
        if len(d) < 2:
            continue
        dl, dh = width(d)
        pl, ph = width(p)
        rows.append("| %s | %d | %d→%d | %.2f→%.2f | %+.2f (%+.2f~%+.2f) | %s | %+.1f (%+.1f~%+.1f) | %s |" % (st or "모두", len(d),
            sum(g["win"] for g in x.values()), sum(g["win"] for g in y.values()), mean(g["score"] for g in x.values()), mean(g["score"] for g in y.values()),
            mean(d), dl, dh, verdict(dl, dh), mean(p), pl, ph, verdict(pl, ph)))
    return rows


def report(paths):
    arms = []
    for p in paths:
        short = os.path.basename(os.path.dirname(os.path.abspath(p)))  # 내려받은 폴더 이름 = 갈래나 런 번호
        with open(p, encoding="utf-8", errors="replace") as f:
            for arm, games in read(f).items():
                arms.append((("%s:%s" % (short, arm)) if arm else short, games))
    if not arms:
        print("판이 없습니다.")
        return
    name, base = arms[0]
    print("바탕 %s: %d판, 이김 %d, 판 점수 %.2f (판끼리 폭 %.2f)" % (name, len(base), sum(g["win"] for g in base.values()),
        mean(g["score"] for g in base.values()), pstdev([g["score"] for g in base.values()])))
    for other, games in arms[1:]:
        print("\n" + "\n".join(compare(other, base, games) + [""] + people(base, games, other)))
