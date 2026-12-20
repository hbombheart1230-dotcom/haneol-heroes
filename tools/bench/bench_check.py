"""폰 측정 판 대조 (12-20 측정 수정): 판 수를 CSV 파일 수로 세지 않는다.
예정 판(전장 묶음 × runs, bench_loop.gd 차례 그대로)과 꺼낸 기본 CSV의 머리 줄(run 번호·전장), done 숫자, 유효 프레임을 맞춰 본다.
빠짐·겹침·전장 어긋남·빈 판·done 없음·앱 꺼짐·시간 초과 중 하나라도 있으면 '미완료'.
"""
from pathlib import Path

SIDE = ("_split.csv", "_drawby.csv")


def plan(stages: str, runs: int) -> list:
    """[(판 번호, 전장)] — bench_loop._run과 같은 차례 (묶음 안 전장 차례, 묶음 runs번)."""
    order = [s for s in stages.split(",") if s]
    return [(i + 1, st) for i, st in enumerate(order * max(runs, 1))]


def main_csvs(names) -> list:
    """기본 판 CSV만 (열 기록 heat.csv·부속 _split/_drawby 빼고)."""
    return sorted(n for n in names if n.endswith(".csv") and n != "heat.csv" and not n.endswith(SIDE))


def check(expected: list, logs: dict, done_text, why: str = "") -> dict:
    """expected = plan(); logs = {파일: parse_log 결과}; done_text = files/bench/done 내용 (없으면 None); why = 기다리다 멈춘 까닭.
    반환: {"ok", "problems", "got" (유효 판 수), "total"}."""
    problems = []
    want = dict(expected)
    seen = {}
    for name, d in sorted(logs.items()):
        m = d.get("meta", {})
        try:
            n = int(m.get("run", ""))
        except ValueError:
            problems.append(f"{name}: run 번호 없음")
            continue
        frames = sum(int(s.get("frames", 0)) for s in d.get("sum", []))
        if n in seen:
            problems.append(f"판 {n} 겹침: {seen[n]} · {name}")
            continue
        seen[n] = name
        if n not in want:
            problems.append(f"판 {n} 예정에 없음 ({name})")
        elif m.get("stage") != want[n]:
            problems.append(f"판 {n} 전장 어긋남: 예정 {want[n]} · 기록 {m.get('stage', '?')}")
        if frames <= 0:
            problems.append(f"판 {n} 유효 프레임 0 ({name})")
    missing = [n for n, _ in expected if n not in seen]
    if missing:
        problems.append("빠진 판: " + ", ".join(f"{n}({want[n]})" for n in missing))
    if done_text is None or str(done_text).strip() == "":
        problems.append("done 없음 (끝까지 안 감)")
    elif str(done_text).strip() != str(len(expected)):
        problems.append(f"done {str(done_text).strip()} ≠ 예정 {len(expected)}")
    if why:
        problems.append(why)
    good = sum(1 for n in seen if n in want and not any(p.startswith(f"판 {n} ") for p in problems))
    return {"ok": not problems, "problems": problems, "got": good, "total": len(expected)}


def status_md(c: dict) -> str:
    if c["ok"]:
        return f"**완료** {c['got']}/{c['total']}판\n\n"
    return f"**미완료** {c['got']}/{c['total']}판 — " + "; ".join(c["problems"]) + "\n\n"


def unique_out(base: Path) -> Path:
    """실행마다 새 폴더: 이미 있고 비어 있지 않으면 _2, _3 … (지난 판 CSV가 섞이지 않게)."""
    if not base.exists() or not any(base.iterdir()):
        return base
    k = 2
    while True:
        p = base.with_name(f"{base.name}_{k}")
        if not p.exists() or not any(p.iterdir()):
            return p
        k += 1
