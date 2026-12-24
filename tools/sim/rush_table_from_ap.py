"""대장 바로 표 만들기 (12-15 메인: '실제 판과 맞게'): 진짜 게임 자동 조작(game_autopilot, HH_AP_STATE=1)의
우두머리가 나오는 순간 상태 줄([rush-state] real ...)로 data/runs/boss_rush_table.tres를 쓴다.

줄 = 영웅/전장마다 대장까지 간 판들의
  level: 경지 평균 (반올림, Godot roundi와 같게 0.5는 올림)
  stacks: 패 단계 수가 판들 평균에 가장 가까운 판의 한 벌 (같으면 경지가 평균에 가까운 판) — BossRushTable.summarize와 같은 규칙
  seeds: 쓴 판 수
  cards: 대장 앞에서 가진 패 장 수의 평균 (반올림) — 패가 바뀌어 표에서 지우기만 하면 stacks의 합이 이것보다 모자라 시험이 빨개진다
    (12-26: 새 패 때 세종만 7~8장이 빈 채로 남았다, test_boss_rush)

쓰기: python tools/sim/rush_table_from_ap.py <자동 조작 결과 txt 또는 폴더>... [--write]
  (클라우드 gdunit.yml scripts 결과: gh run download <id> → gdunit-scripts-s*/1.txt)
  --write 없으면 줄만 찍는다.
"""
import glob
import json
import math
import os
import re
import sys

STATE = re.compile(r"\[rush-state\] (\w+) seed (\d+): (\{.*\})")
GAME = re.compile(r"\[vs-game\] (\w+)/(\w+) miss (\d+)% seed (\d+): (\w+) total [\d.]+, boss_at ([-\d.]+)")
START = re.compile(r"\[vs-game\] start stage \S+ hero \S+ .*difficulty (\w+) learned (\w+)")
TABLE = os.path.join(os.path.dirname(__file__), "..", "..", "data", "runs", "boss_rush_table.tres")


def files(args):
    for a in args:
        if os.path.isdir(a):
            yield from glob.glob(os.path.join(a, "**", "*.txt"), recursive=True)
        else:
            yield a


def collect(paths):
    """(영웅, 전장) → {(miss, seed): (경지, 패)} — 대장까지 간 실제 판만."""
    got = {}
    for f in paths:
        pending = None
        ok = True  # 보통·배우는 봇 판만 (다른 조건 줄이 섞이지 않게)
        for line in open(f, encoding="utf-8", errors="replace"):
            s = START.search(line)
            if s:
                ok = s.group(1) == "normal" and s.group(2) == "true"
                if not ok:
                    print("skip %s: difficulty %s learned %s" % (f, s.group(1), s.group(2)))
                continue
            m = STATE.search(line)
            if m:
                pending = (m.group(1), int(m.group(2)), json.loads(m.group(3)))
                continue
            g = GAME.search(line)
            if not g or "[vs-det-check]" in line:
                continue
            stage, hero, miss, seed, boss_at = g.group(1), g.group(2), int(g.group(3)), int(g.group(4)), float(g.group(6))
            if ok and pending and pending[0] == "real" and pending[1] == seed and boss_at >= 0.0:
                st = pending[2]
                got.setdefault((hero, stage), {})[(miss, seed)] = (int(st["level"]), {k: int(v) for k, v in st["stacks"].items()})
            pending = None
    return got


def roundi(x):
    return int(math.floor(x + 0.5))


def summarize(runs):
    n = len(runs)
    avg = sum(r[0] for r in runs) / n
    mean = {}
    for r in runs:
        for k, v in r[1].items():
            mean[k] = mean.get(k, 0.0) + v / n
    best, best_d = runs[0], math.inf
    for r in runs:
        d = sum(abs(r[1].get(k, 0) - mean[k]) for k in mean)
        if d < best_d - 1e-4 or (abs(d - best_d) <= 1e-4 and abs(r[0] - avg) < abs(best[0] - avg)):
            best, best_d = r, d
    return {"level": roundi(avg), "seeds": n, "cards": roundi(sum(sum(r[1].values()) for r in runs) / n), "stacks": dict(best[1])}


def dump(d, ind=0):
    p = " " * (ind + 1)
    if isinstance(d, dict):
        if not d:
            return "{}"
        return "{\n" + ",\n".join('%s"%s": %s' % (p, k, dump(d[k], ind + 1)) for k in sorted(d)) + "\n" + " " * ind + "}"
    return str(int(d))


def main(argv):
    write = "--write" in argv
    got = collect(files([a for a in argv if a != "--write"]))
    rows = {}
    for (hero, stage), runs in sorted(got.items()):
        keys = sorted(runs)
        rows["%s/%s" % (hero, stage)] = summarize([runs[k] for k in keys])
        r = rows["%s/%s" % (hero, stage)]
        print("[rush-row-ap] %s/%s runs %d level %d cards %d/%d stacks %s" % (hero, stage, len(keys), r["level"], sum(r["stacks"].values()), r["cards"], json.dumps(r["stacks"], sort_keys=True)))
    if write:
        txt = open(TABLE, encoding="utf-8").read()
        head = txt[: txt.index("rows = {")]
        open(TABLE, "w", encoding="utf-8", newline="\n").write(head + "rows = " + dump(rows) + "\n")
        print("wrote %d rows to %s" % (len(rows), os.path.normpath(TABLE)))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
