"""끝없는 싸움 버틴 시간 표 (tools/sim/surv_sim.gd의 [vs-surv] 줄): python surv_report.py <로그·txt 폴더나 파일>...
영웅마다 판 수, 버틴 시간 중앙값·사분위, 5~8분(300~480초) 안 몫, 처치 중앙값, 시간 끝(TIMEOUT) 수."""
import re, sys, statistics, pathlib

PAT = re.compile(r"\[vs-surv\] hero (\S+) seed (\d+) miss (\d+) result (\S+) survived ([\d.]+) killed (-?\d+)")


def rows(paths):
    seen = set()
    for a in paths:
        p = pathlib.Path(a)
        files = [f for f in p.rglob("*") if f.is_file()] if p.is_dir() else [p]
        for f in files:
            for line in f.read_text(encoding="utf-8", errors="ignore").splitlines():
                m = PAT.search(line)
                if m and m.group(0) not in seen:
                    seen.add(m.group(0))
                    yield m.group(1), m.group(4), float(m.group(5)), int(m.group(6))


def main():
    by = {}
    for hero, res, t, k in rows(sys.argv[1:]):
        by.setdefault(hero, []).append((res, t, k))
    print("| 영웅 | 판 | 중앙값 | 25%~75% | 5~8분 안 | 처치 중앙값 | 시간 끝 |")
    print("|---|---|---|---|---|---|---|")
    for hero, xs in sorted(by.items()):
        ts = sorted(t for _, t, _ in xs)
        q = statistics.quantiles(ts, n=4) if len(ts) > 1 else [ts[0]] * 3
        inside = sum(1 for t in ts if 300 <= t <= 480)
        mm = lambda s: "%d:%02d" % (int(s) // 60, int(s) % 60)
        print("| %s | %d | %s | %s~%s | %d/%d | %d | %d |" % (hero, len(ts), mm(statistics.median(ts)), mm(q[0]), mm(q[2]),
              inside, len(ts), statistics.median(k for _, _, k in xs), sum(1 for r, _, _ in xs if r == "TIMEOUT")))


if __name__ == "__main__":
    main()
