#!/usr/bin/env python3
"""끊김 측정의 모든 프레임 기록(NN_<전장>_frames.csv) → 전장별 p95·p99와, 끊긴 프레임에 겹친 일.

  python tools/bench/bench_frames_report.py <꺼낸 폴더> [--md 파일]
'겹친 일'의 비율은 끊긴 프레임과 모든 프레임을 함께 적는다 (모든 프레임보다 높아야 그 일과 이어진 것).
"""
import argparse
import sys
from pathlib import Path

COLS = "t_s ms wave boss alive spawned died draws skill since_skill hop time_scale".split()
SKIP_S = 2.0       # 판 시작
HITCH_MS = 25.0    # 60Hz 화면을 한 번 넘게 놓침
BIG_MS = 50.0
SKILL_S = 1.0      # 기술을 쓴 뒤 이 안
NEAR_S = 0.2       # 죽음·생성 뒤 이 안


def parse(text: str) -> list:
    rows = []
    last_die = last_spawn = -99.0
    for line in text.splitlines():
        v = line.split(",")
        if line.startswith("#") or len(v) != len(COLS):
            continue
        r = {k: (x if k == "skill" else float(x)) for k, x in zip(COLS, v)}
        if r["died"] > 0:
            last_die = r["t_s"]
        if r["spawned"] > 0:
            last_spawn = r["t_s"]
        r["die_near"] = r["t_s"] - last_die <= NEAR_S
        r["spawn_near"] = r["t_s"] - last_spawn <= NEAR_S
        if r["t_s"] > SKIP_S:
            rows.append(r)
    return rows


def pct(values: list, q: float) -> float:
    s = sorted(values)
    return s[min(int(len(s) * q), len(s) - 1)] if s else 0.0


def skill_is(r: dict, name: str) -> bool:
    return r["skill"].endswith(":" + name) and r["since_skill"] <= SKILL_S


EVENTS = [
    ("해일검기 1초 안", lambda r: skill_is(r, "haeil")),
    ("반격 1초 안", lambda r: skill_is(r, "counter")),
    ("해룡 1초 안", lambda r: skill_is(r, "haeryong")),
    ("적 죽음 0.2초 안", lambda r: r["die_near"]),
    ("적 생성 0.2초 안", lambda r: r["spawn_near"]),
    ("우두머리", lambda r: r["boss"] > 0),
    ("적 12 이상", lambda r: r["alive"] >= 12),
    ("그리기 300 이상", lambda r: r["draws"] >= 300),
    ("느린 장면(멈칫)", lambda r: r["time_scale"] < 0.99),
    ("구역 넘기", lambda r: r["hop"] > 0),
]


def share(rows: list, f) -> float:
    return 100.0 * sum(1 for r in rows if f(r)) / len(rows) if rows else 0.0


def stats(rows: list) -> str:
    ms = [r["ms"] for r in rows]
    minutes = sum(ms) / 60000.0
    hitch = sum(m > HITCH_MS for m in ms)
    return (f"{len(ms)} | {pct(ms, .5):.1f} | {pct(ms, .95):.1f} | {pct(ms, .99):.1f} | {max(ms, default=0):.0f} | "
            f"{share(rows, lambda r: r['ms'] > 20.0):.1f}% | {hitch} ({hitch / minutes if minutes else 0:.0f}) | "
            f"{sum(m > BIG_MS for m in ms)}")


def report(runs: dict) -> str:
    stages = {}
    for name, rows in runs.items():
        stages.setdefault(name.split("_", 1)[1].rsplit("_frames", 1)[0], []).extend(rows)
    everything = [r for rows in stages.values() for r in rows]
    if not everything:
        return "프레임 기록 없음\n"
    head = "프레임 | p50 | p95 | p99 | 최악 | 20ms 넘음 | 25ms 넘음 (분당) | 50ms 넘음"
    md = ["# 폰 프레임 (모든 프레임, 판 시작 2초 뺌)", "", "## 전장별", f"| 전장 | {head} |", "|" + "---|" * 9]
    md += [f"| {s} | {stats(rows)} |" for s, rows in stages.items()] + [f"| 전체 | {stats(everything)} |"]
    md += ["", "## 판마다 (앞 → 뒤, 발열)", f"| 판 | {head} |", "|" + "---|" * 9]
    md += [f"| {n} | {stats(rows)} |" for n, rows in runs.items() if rows]
    md += ["", "## 그 일이 있을 때의 프레임", f"| 때 | {head} |", "|" + "---|" * 9]
    quiet = [r for r in everything if r["since_skill"] > SKILL_S and not r["die_near"]]
    md.append(f"| 기술·죽음 없음 | {stats(quiet)} |")
    for label, f in EVENTS:
        rows = [r for r in everything if f(r)]
        if rows:
            md.append(f"| {label} | {stats(rows)} |")
    hitch = [r for r in everything if r["ms"] > HITCH_MS]
    big = [r for r in everything if r["ms"] > BIG_MS]
    md += ["", "## 끊긴 프레임에 겹친 일 (비율)", "| 때 | 모든 프레임 | 25ms 넘음 | 50ms 넘음 |", "|---|---|---|---|"]
    md += [f"| {label} | {share(everything, f):.0f}% | {share(hitch, f):.0f}% | {share(big, f):.0f}% |" for label, f in EVENTS]
    return "\n".join(md) + "\n"


def main() -> None:
    sys.stdout.reconfigure(encoding="utf-8")
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("folder")
    ap.add_argument("--md")
    a = ap.parse_args()
    runs = {p.stem: parse(p.read_text(encoding="utf-8")) for p in sorted(Path(a.folder).glob("*_frames.csv"))}
    text = report(runs)
    Path(a.md or Path(a.folder) / "frames_report.md").write_text(text, encoding="utf-8")
    print(text)


if __name__ == "__main__":
    main()
