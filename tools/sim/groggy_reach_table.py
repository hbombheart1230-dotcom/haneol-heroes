"""groggy_reach.gd의 [gr] 줄 → 대장마다 표. python -I tools/sim/groggy_reach_table.py <artifact 폴더> [영웅별]
칸: 푼 수/건 수 · 풀었는데 그로기가 안 열린 수 · 열릴 때 영웅과 대장 사이 (가운데 / 가장 먼 것) · 닿는 초 (걸어서 / 내달아 한 번 + 걸어서)
 · 첫 타까지 (가운데 / 가장 늦은 것) · 그로기 길이 · 때릴 수 있는 몫 = (길이 - 첫 타) / 길이의 가운데."""
import os, re, statistics, sys

DASH_S = 0.18  # 내닫기 한 번에 걸리는 시간 (어림)


def rows(folder):
    out = []
    for root, _, files in os.walk(folder):
        for f in files:
            if not f.endswith(('.txt', '.log')):
                continue
            for line in open(os.path.join(root, f), encoding='utf-8', errors='replace'):
                line = re.sub(r'\x1b\[[0-9;]*m', '', line)
                i = line.find('[gr] ')
                if i < 0:
                    continue
                w = line[i + 5:].split()
                out.append({w[k]: w[k + 1] for k in range(0, len(w) - 1, 2)})
    return out


def med(v):
    return statistics.median(v) if v else float('nan')


def line(name, rs):
    n = len(rs)
    ok = [r for r in rs if r['solved'] == '1']
    shut = [r for r in ok if float(r['open']) < 0 or r['groggy'] != '1']
    op = [r for r in ok if float(r['open']) >= 0]
    dist = [float(r['dist_open']) for r in op]
    walk = [max(float(r['dist_open']) - float(r['reach']), 0) / float(r['speed']) for r in op]
    dash = [DASH_S + max(float(r['dist_open']) - float(r['reach']) - float(r['dash']), 0) / float(r['speed']) for r in op]
    first = [float(r['first']) if float(r['first']) >= 0 else float(r['len']) for r in op]
    share = [max(float(r['len']) - f, 0) / max(float(r['len']), 0.01) for r, f in zip(op, first)]
    never = sum(1 for r in op if float(r['first']) < 0)
    return "| %s | %d/%d | %d | %.0f / %.0f | %.2f / %.2f | %.2f / %.2f | %d | %.1f | %.0f%% |" % (
        name, len(ok), n, len(shut), med(dist), max(dist or [0]), med(walk), med(dash), med(first), max(first or [0]), never, med([float(r['len']) for r in op]), 100 * med(share))


def main():
    rs = rows(sys.argv[1])
    by_hero = len(sys.argv) > 2
    keys = []
    for r in rs:
        k = (r['boss'], r['hero']) if by_hero else (r['boss'],)
        if k not in keys:
            keys.append(k)
    print("| 대장 | 푼 수 | 풀었는데 그로기 안 열림 | 열릴 때 거리 가운데 / 최대 | 닿는 초 걸어서 / 내달아 | 첫 타까지 가운데 / 최대 | 끝까지 못 침 | 그로기 길이 | 때릴 수 있는 몫 |")
    print("|---|---|---|---|---|---|---|---|---|")
    for k in keys:
        print(line(" ".join(k), [r for r in rs if ((r['boss'], r['hero']) if by_hero else (r['boss'],)) == k]))


main()
