"""기마 적 발굽 바닥선 재기 (12-22 발밑 도깨비불이 말 배 높이에 뜸): 구운 idle(없으면 run) 동작의 모든 방향·칸에서
가장 낮은 불투명 줄(알파 > 96)을 찾아 가운데 값을 낸다. 값 = 칸 가운데에서 아래로 칸 px (스프라이트는 가운데 맞춤).
GhostFire가 기마(EnemyMotionData.mount_ids) 발밑 불을 sprite_offset + 이 값 × 그림 배율 자리에 그린다.
python tools/art/measure_foot_line.py [--write]   → 표(stdout) + --write면 data/feel/stride_table.tres의 foot_line 줄만 바꾼다.
시트 읽기는 measure_stride.py 것을 그대로 쓴다.
"""
import os
import re
import statistics
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from measure_stride import ROOT, cell_image, parse_sheet, res  # noqa: E402


def mount_ids():
    t = open(res("res://scripts/data/enemy_motion_data.gd"), encoding="utf-8").read()
    m = re.search(r"var mount_ids: PackedStringArray = PackedStringArray\(\[([^\]]*)\]\)", t)
    return [x.strip().strip('"') for x in m.group(1).split(",")] if m else []


def sheet_of(enemy_id):
    t = open(res("res://data/enemies/%s.tres" % enemy_id), encoding="utf-8").read()
    m = re.search(r'path="(res://assets/sprites/[^"]+\.tres)" id="([^"]+)"', t)
    if not m or ('sprite_sheet = ExtResource("%s")' % m.group(2)) not in t:
        return None
    return m.group(1)


def lowest(c):
    a = c.getchannel("A")
    w, h = a.size
    px = a.load()
    for y in range(h - 1, -1, -1):
        if any(px[x, y] > 96 for x in range(w)):
            return y
    return None


def foot_line(sheet_res):
    s = parse_sheet(res(sheet_res))
    if not s:
        return None
    anim = "idle" if "idle" in s["names"] else "run"
    i = s["names"].index(anim)
    img = Image.open(res(s["textures"][i])).convert("RGBA")
    lows = []
    for d in range(s["dirs"]):
        for f in range(s["counts"][i]):
            c, cell = cell_image(s, i, d, f, img)
            y = lowest(c)
            if y is not None:
                lows.append(y - cell / 2.0)
    return statistics.median(lows) if lows else None


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    table = {}
    for eid in mount_ids():
        sh = sheet_of(eid)
        v = foot_line(sh) if sh else None
        print("%s\t%s\t%s" % (eid, sh, "-" if v is None else "%.1f" % v))
        if v is not None:
            table[sh] = v
    if "--write" in sys.argv:
        p = res("res://data/feel/stride_table.tres")
        lines = [x for x in open(p, encoding="utf-8").read().splitlines() if not x.startswith("foot_line = ")]
        body = ", ".join('"%s": %.1f' % (k, v) for k, v in sorted(table.items()))
        lines.append("foot_line = {%s}" % body)
        with open(p, "w", encoding="utf-8", newline="\n") as fh:
            fh.write("\n".join(lines) + "\n")
        print("wrote foot_line", len(table), "sheets", file=sys.stderr)


if __name__ == "__main__":
    main()
