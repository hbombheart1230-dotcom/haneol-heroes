"""광개토 기술 그림 색 점검 (12-16): 광개토 데이터가 닿는 .tres를 따라가며 Color(...)마다 색상(°)·채도·명도를 찍고
파랑·보라(180~300°), 무력화 금 근처(36~48°, 채도 0.4+), 예고 빨강(<18°·>335°, 채도 0.35+)을 표시한다.
python tools/probe/gw_colour_audit.py [hero.tres=data/heroes/gwanggaeto.tres]"""
import colorsys, re, sys
from pathlib import Path

ROOT = Path(".")
SKIP = ("res://data/voice", "res://data/campaigns", "res://data/intro", "res://data/upgrades", "res://data/stages", "res://data/enemies")


def refs(p):
    s = p.read_text(encoding="utf-8")
    return [m for m in re.findall(r'path="(res://[^"]+\.tres)"', s) if not m.startswith(SKIP)]


def walk(start):
    seen, todo = [], [start]
    while todo:
        r = todo.pop()
        if r in seen:
            continue
        seen.append(r)
        p = ROOT / r.replace("res://", "")
        if p.exists():
            todo += refs(p)
    return seen


def flag(h, s, v):
    hd = h * 360
    if s < 0.15 or v < 0.12:
        return ""
    if 180 <= hd <= 300:
        return "BLUE/PURPLE"
    if 36 <= hd <= 48 and s >= 0.4:
        return "near-gold"
    if (hd < 18 or hd > 335) and s >= 0.35 and v > 0.25:
        return "RED"
    return ""


def main():
    start = "res://" + (sys.argv[1] if len(sys.argv) > 1 else "data/heroes/gwanggaeto.tres")
    for r in walk(start):
        p = ROOT / r.replace("res://", "")
        if not p.exists():
            continue
        for n, line in enumerate(p.read_text(encoding="utf-8").splitlines(), 1):
            if line.startswith(";"):
                continue
            for m in re.finditer(r"(\w+) = (?:Packed)?Color(?:Array)?\(([^)]*)\)", line):
                vals = [float(x) for x in m.group(2).split(",") if x.strip()]
                for i in range(0, len(vals) - 2, 4 if "Array" in line else 99):
                    h, s, v = colorsys.rgb_to_hsv(*vals[i:i + 3])
                    f = flag(h, s, v)
                    if f:
                        print(f"{f:12s} {r.replace('res://','')}:{n} {m.group(1)} ({vals[i]:.2f},{vals[i+1]:.2f},{vals[i+2]:.2f}) h={h*360:.0f} s={s:.2f} v={v:.2f}")


if __name__ == "__main__":
    main()
