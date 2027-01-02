#!/usr/bin/env python3
"""bench_split 기록(NN_<전장>_split.csv, _drawby.csv)을 표로: 적이 적을 때·몰릴 때·끊길 때 어느 칸이 늘어나는지.
  python tools/bench/bench_split_report.py <폴더> [--md 파일]
"""
import argparse
import sys
from pathlib import Path

CROWD, CALM = 12, 6
SCRIPT = [("물리: 봇의 생각(사람 판에는 없음)", ["bot"]), ("물리: 그 밖(영웅·판)", ["ph_other"]), ("물리: 적·전투", ["ph_combat"]), ("물리: 투사체·장판", ["ph_shot"]),
          ("물리: 서버·뒷정리", ["ph_server"]), ("_process: 그 밖", ["pr_other"]), ("_process: 적·전투", ["pr_combat"]),
          ("_process: 효과", ["pr_fx"]), ("미룬 호출·트윈", ["flush"]), ("_draw: 효과", ["draw_fx"]),
          ("_draw: 적·전투", ["draw_combat"]), ("_draw: 세계(막대·바닥)", ["draw_world"]), ("_draw: 화면 글·단추", ["draw_ui"]),
          ("_draw: 영웅", ["draw_hero"])]
WAIT = [("그리기 제출 CPU(잰 값)", ["rcpu"]), ("그리기 구간(제출+화면 기다림)", ["render"]), ("나머지(입력·소리·기다림)", ["rest"])]
COUNTS = ["alive", "steps", "draws", "objects", "prims", "nodes", "fx_rec", "impacts", "kill_rec"]


def load(folder: Path):
    rows = []
    for p in sorted(folder.glob("*_split.csv")):
        lines = p.read_text(encoding="utf-8").splitlines()
        cols = lines[1][2:].split(",")
        got = [dict(zip(cols, map(float, line.split(",")))) for line in lines[2:] if line]
        rows += [r for r in got if r["t_s"] > 2.0]
    return rows


def mean(rows, keys):
    return sum(sum(r[k] for k in keys if k in r) for r in rows) / max(len(rows), 1)


def report(folder: Path) -> str:
    rows = load(folder)
    groups = [(f"적 {CALM} 미만", [r for r in rows if r["alive"] < CALM]),
              (f"적 {CROWD} 이상", [r for r in rows if r["alive"] >= CROWD]),
              (f"몰림+25ms 넘음", [r for r in rows if r["alive"] >= CROWD and r["ms"] > 25]),
              (f"몰림+50ms 넘음", [r for r in rows if r["ms"] > 50 and r["alive"] >= CROWD])]
    md = ["# 몰릴 때 시간 나눠 보기 (프레임 평균, ms)", "", "| 칸 | " + " | ".join(n for n, _ in groups) + " | 몰림−한산 |",
          "|---|" + "---|" * (len(groups) + 1)]

    def line(name, keys, fmt="%.2f"):
        v = [mean(g, keys) for _, g in groups]
        md.append(f"| {name} | " + " | ".join(fmt % x for x in v) + f" | {fmt % (v[1] - v[0])} |")

    md.append("| 프레임 수 | " + " | ".join(str(len(g)) for _, g in groups) + " | |")
    line("프레임 길이", ["ms"])
    line("스크립트·물리 합 (아래 14칸)", [k for _, ks in SCRIPT for k in ks])
    for name, keys in SCRIPT:
        line(name, keys)
    for name, keys in WAIT:
        line(name, keys)
    line("GPU(잰 값, 0이면 못 잼)", ["rgpu"])
    for c in COUNTS:
        line(c, [c], "%.1f")
    md += ["", "## _draw가 비싼 스크립트 (프레임당 ms)", "", "| 스크립트 | 몰릴 때 | 몰릴 때 호출/프레임 | 그 밖 |", "|---|---|---|---|"]
    total, crowd_n, calm_n = {}, 0, 0
    for p in sorted(folder.glob("*_drawby.csv")):
        lines = p.read_text(encoding="utf-8").splitlines()
        head = dict(x.split("=") for x in lines[0].split() if "=" in x)
        crowd_n += int(head["crowd_frames"])
        calm_n += int(head["calm_frames"])
        for line_ in lines[2:]:
            key, *v = line_.split(",")
            t = total.setdefault(key, [0, 0, 0, 0])
            for i in range(4):
                t[i] += int(v[i])
    for key, v in sorted(total.items(), key=lambda kv: -kv[1][0])[:14]:
        md.append(f"| {key} | {v[0] / 1000 / max(crowd_n, 1):.2f} | {v[1] / max(crowd_n, 1):.1f} | {v[2] / 1000 / max(calm_n, 1):.2f} |")
    return "\n".join(md) + "\n"


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("folder")
    ap.add_argument("--md")
    a = ap.parse_args()
    text = report(Path(a.folder))
    if a.md:
        Path(a.md).write_text(text, encoding="utf-8")
    sys.stdout.reconfigure(encoding="utf-8")
    print(text)


if __name__ == "__main__":
    main()
