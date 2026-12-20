"""같은 씨앗 = 같은 판, 별도 프로세스 견주기 (난이도 세션 12-08).
두 실행의 자동 조작 기록(gdunit-scripts 1.txt 등)을 받아 [vs-game] 결과 줄(벽시간 뺌)과 [vs-trace] 줄을 견준다.
같으면 'same N games', 다르면 첫 다른 줄을 찍고 종료코드 1.
  python tools/sim/det_compare.py run_a/1.txt run_b/1.txt
같은 프로세스 견주기는 자동 조작 HH_AP_DETCHECK=1 ([vs-det-check])."""
import re, sys

ANSI = re.compile(r"\x1b\[[0-9;]*m")


def lines(path):
    out = []
    for ln in open(path, encoding="utf-8", errors="ignore"):
        ln = ANSI.sub("", ln).rstrip()
        if ln.startswith("[vs-trace]") or (ln.startswith("[vs-game] ") and " seed " in ln and "start stage" not in ln):
            ln = re.sub(r" \| wall .*$", "", ln)
            out.append(re.sub(r" (build|run)=\S+", "", ln))  # 조건 꼬리의 빌드·런 번호는 실행마다 다르다 (12-20)
    return out


def main(a, b):
    la, lb = lines(a), lines(b)
    for i, (x, y) in enumerate(zip(la, lb)):
        if x != y:
            print(f"DIFF at line {i}\n  A {x[:300]}\n  B {y[:300]}")
            return 1
    if len(la) != len(lb):
        print(f"DIFF length {len(la)} vs {len(lb)}")
        return 1
    games = sum(1 for x in la if x.startswith("[vs-game]"))
    print(f"same {games} games, {len(la)} lines")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1], sys.argv[2]))
