"""물결의 숨 짝 표 (12-25): 받은 아티팩트 폴더 둘(켬, 끔)에서 [vs-game]·[vs-tide] 줄을 씨앗으로 짝지어 견준다.
쓰기: python -I tools/sim/tide_table.py <켬 폴더> <끔 폴더> [물결 번호들, 기본 4,5,6]
한 폴더에 같은 씨앗이 다른 내용으로 두 번 있으면 멈춘다."""
import json, os, re, sys

VS = re.compile(r'\[vs-game\] (\S+) miss 0% seed (\d+): (\w+) total ([\d.]+), .*?taken (\d+), level (\d+)')
TD = re.compile(r'\[vs-tide\] \S+ seed (\d+) w(\d+) (\{.*\})')


def load(root):
    games, tides = {}, {}
    for dp, _, fs in os.walk(root):
        for f in fs:
            if not f.endswith('.txt'):
                continue
            for line in open(os.path.join(dp, f), encoding='utf-8', errors='replace'):
                m = VS.search(line)
                if m:
                    g = (m.group(3), float(m.group(4)), int(m.group(5)), int(m.group(6)))
                    if games.setdefault(int(m.group(2)), g) != g:
                        sys.exit("같은 씨앗 두 결과: %s" % line)
                m = TD.search(line)
                if m:
                    tides[(int(m.group(1)), int(m.group(2)))] = json.loads(m.group(3))
    return games, tides


def main():
    waves = [int(x) for x in (sys.argv[3] if len(sys.argv) > 3 else "4,5,6").split(",")]
    arms = [load(p) for p in sys.argv[1:3]]
    seeds = sorted(set(arms[0][0]) & set(arms[1][0]))
    print("짝 %d판 (켬 %d, 끔 %d)" % (len(seeds), len(arms[0][0]), len(arms[1][0])))
    for name, (g, t) in zip(("켬", "끔"), arms):
        win = sum(g[s][0] == 'WIN' for s in seeds)
        print("%s: 이김 %d/%d, 판 %.0f초, 피해 %.0f, 경지 %.2f" % (name, win, len(seeds), *(sum(g[s][k] for s in seeds) / max(len(seeds), 1) for k in (1, 2, 3))))
    a, b = arms[0][0], arms[1][0]
    print("지다→이김 %d, 이기다→짐 %d" % (sum(a[s][0] == 'WIN' != b[s][0] for s in seeds), sum(b[s][0] == 'WIN' != a[s][0] for s in seeds)))
    for w in waves:
        both = [s for s in seeds if (s, w) in arms[0][1] and (s, w) in arms[1][1]]
        for name, (g, t) in zip(("켬", "끔"), arms):
            r = [t[(s, w)] for s in both]
            if not r:
                continue
            secs = sum(x["secs"] for x in r)
            avg = lambda k: sum(x[k] * x["secs"] for x in r) / secs
            come = [c[1] for x in r for c in x["tides"][1:] if c[1] >= 0]
            step = [q[0] - p[0] for x in r for p, q in zip(x["tides"], x["tides"][1:])]
            print("w%d %s (%d판): 길이 %.1f초, 적 %.1f 최대 %d(평균 %.1f), 화면 안 %.1f, 둘 이하 %.1f%%, 5초 넘게 조용 %.1f%%, 가장 긴 틈 %.1f초, 친 수/초 %.1f%s" % (
                w, name, len(r), secs / len(r), avg("alive"), max(x["max"] for x in r), sum(x["max"] for x in r) / len(r), avg("seen"),
                100 * sum(x["low"] for x in r) / secs, 100 * sum(x["quiet"] for x in r) / secs, max(x["gap"] for x in r), sum(x["hits"] for x in r) / secs,
                ", 다음 밀물 닿기 %.1f초 (가장 김 %.1f), 밀물 사이 %.1f초" % (sum(come) / len(come), max(come), sum(step) / len(step)) if come else ""))


main()
