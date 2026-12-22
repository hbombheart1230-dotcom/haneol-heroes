"""적 걷기·달리기 보폭 재기 (12-13 사용자 '발 모양이 안 맞고 미끄러져 다닌다'): 구운 run 동작의 칸마다 '가장 낮은 발'의 자리를 찾아,
디딘 발이 몸 뒤로 밀려나는 거리를 한 바퀴 더해 보폭(칸 px)을 낸다. 오른쪽(방향 0)·왼쪽(반대 방향) 평균.
python tools/art/measure_stride.py [--write]   → 표(stdout, tsv) + --write면 data/feel/stride_table.tres (시트 경로 → 한 바퀴 보폭 칸 px)
비율 = 보폭(세상 px) × 바퀴/초 ÷ 이동 속도 (1.0 = 발과 몸이 같이 감, <1 = 몸이 발보다 빨라 미끄러짐, >1 = 제자리 뜀).
"""
import fnmatch
import glob
import os
import re
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def res(p):
    return os.path.join(ROOT, p.replace("res://", "").replace("/", os.sep))


def arr(text, key, kind):
    m = re.search(key + r" = " + kind + r"\(([^)]*)\)", text)
    if not m:
        return []
    return [x.strip().strip('"') for x in m.group(1).split(",") if x.strip()]


def parse_sheet(path):
    t = open(path, encoding="utf-8").read()
    names = arr(t, "anim_names", "PackedStringArray")
    if "run" not in names:
        return None
    dm = re.search(r"directions = (\d+)", t)
    fm = re.search(r"frame_size = (\d+)", t)
    s = {
        "names": names,
        "textures": arr(t, "texture_paths", "PackedStringArray"),
        "counts": [int(x) for x in arr(t, "frame_counts", "PackedInt32Array")],
        "fps": [float(x) for x in arr(t, "fps", "PackedFloat32Array")],
        "cells": [int(x) for x in arr(t, "cell_sizes", "PackedInt32Array")],
        "dirs": int(dm.group(1)) if dm else 8,
        "frame": int(fm.group(1)) if fm else 192,
        "packed": [],
    }
    m = re.search(r"packed_regions = Array\[PackedInt32Array\]\(\[(.*?)\]\)\n", t, re.S)
    if m:
        for part in re.findall(r"PackedInt32Array\(([^)]*)\)", m.group(1)):
            s["packed"].append([int(x) for x in part.split(",") if x.strip()])
    return s


def cell_size(s, i, img):
    if i < len(s["cells"]) and s["cells"][i] > 0:
        return s["cells"][i]
    return max(s["frame"], img.height // max(s["dirs"], 1))


def cell_image(s, i, d, f, img):
    cell = cell_size(s, i, img)
    r = s["packed"][i] if i < len(s["packed"]) else []
    if r:
        k = (d * s["counts"][i] + f) * 6
        x, y, w, h, ox, oy = r[k:k + 6]
        c = Image.new("RGBA", (cell, cell), (0, 0, 0, 0))
        c.paste(img.crop((x, y, x + w, y + h)), (ox, oy))
        return c, cell
    return img.crop((f * cell, d * cell, (f + 1) * cell, (d + 1) * cell)), cell


def foot_x(c):
    a = c.getchannel("A")
    w, h = a.size
    px = a.load()
    low = -1
    for y in range(h - 1, -1, -1):
        if any(px[x, y] > 96 for x in range(w)):
            low = y
            break
    if low < 0:
        return None
    xs = [x for y in range(max(low - 3, 0), low + 1) for x in range(w) if px[x, y] > 96]
    return sum(xs) / len(xs) if xs else None


def feet(s, d):
    i = s["names"].index("run")
    img = Image.open(res(s["textures"][i])).convert("RGBA")
    return [foot_x(cell_image(s, i, d, f, img)[0]) for f in range(s["counts"][i])], cell_size(s, i, img)


def stride(s):
    i = s["names"].index("run")
    out = []
    for d, sign in ((0, -1.0), (s["dirs"] // 2, 1.0)):  # 오른쪽으로 가면 디딘 발은 왼쪽(−)으로 밀린다
        xs, cell = feet(s, d)
        if any(x is None for x in xs):
            continue
        tot = 0.0
        for a, b in zip(xs, xs[1:] + xs[:1]):
            dx = (b - a) * sign
            if 0.0 < dx < cell * 0.3:  # 디딘 발이 뒤로 밀린 만큼만 (발 바뀜의 앞으로 튐은 뺀다)
                tot += dx
        out.append(tot)
    return (sum(out) / len(out) if out else 0.0), s["counts"][i], s["fps"][i]


def enemy_rows(table):
    ai = open(res("res://data/enemies/enemy_ai.tres"), encoding="utf-8").read()

    def num(key, text, default):
        m = re.search(r"^" + key + r" = ([\d.]+)", text, re.M)
        return float(m.group(1)) if m else default
    boss_k = num("boss_size_mult", ai, 1.0)
    mid_k = num("mid_boss_size_mult", ai, 1.0)
    rows = []
    for f in sorted(glob.glob(res("res://data/enemies/*.tres"))):
        t = open(f, encoding="utf-8").read()
        m = re.search(r'path="(res://assets/sprites/[^"]+\.tres)" id="([^"]+)"', t)
        if not m or ('sprite_sheet = ExtResource("%s")' % m.group(2)) not in t:
            continue
        sheet = m.group(1)
        if sheet not in table:
            continue
        sp = num("move_speed", t, 100.0)
        sc = num("sprite_scale", t, 1.0)
        k = boss_k if "is_boss = true" in t else (mid_k if "boss_feel =" in t else 1.0)
        st, n, fps = table[sheet]
        world = st * sc * k
        ratio = world * fps / n / sp if sp > 0 and n > 0 else 0.0
        rows.append((os.path.basename(f)[:-5], sp, round(world, 1), fps, n, round(ratio, 2), sheet))
    return rows


def export_excluded():
    """내보내기에서 빠지는 경로 무늬 (export_presets.cfg exclude_filter): 그 시트는 표에 넣지 않는다 (test_export_excludes)."""
    pats = set()
    with open(res("res://export_presets.cfg"), encoding="utf-8") as fh:
        for line in fh:
            if line.startswith("exclude_filter="):
                pats.update(x.strip() for x in line.split("=", 1)[1].strip().strip('"').split(","))
    return [x for x in pats if x]


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    table = {}
    skip = export_excluded()
    for p in sorted(glob.glob(res("res://assets/sprites/*/*.tres"))):
        try:
            s = parse_sheet(p)
            if not s:
                continue
            st, n, fps = stride(s)
        except (OSError, ValueError, IndexError, AttributeError):
            continue
        rel = "res://" + os.path.relpath(p, ROOT).replace(os.sep, "/")
        if any(fnmatch.fnmatch(rel[len("res://"):], x) for x in skip):
            continue
        table[rel] = (st, n, fps)
    rows = enemy_rows(table)
    print("적\t이동px/s\t보폭px(세상)\tfps\t칸\t비율")
    for r in rows:
        print("\t".join(str(x) for x in r[:6]))
    if "--write" in sys.argv:
        old = open(res("res://data/feel/stride_table.tres"), encoding="utf-8").read()
        keep = "".join(x + "\n" for x in old.splitlines() if x.startswith(("contact_stride = ", "air_frame = ", "foot_line = ")))  # measure_contact_stride.py·measure_foot_line.py 몫은 그대로
        body = ", ".join('"%s": %.1f' % (k, v[0]) for k, v in sorted(table.items()) if v[0] > 0.0)
        with open(res("res://data/feel/stride_table.tres"), "w", encoding="utf-8", newline="\n") as fh:
            fh.write('[gd_resource type="Resource" script_class="StrideTable" format=3]\n\n'
                     '[ext_resource type="Script" path="res://scripts/data/stride_table.gd" id="1_st"]\n\n'
                     '[resource]\nscript = ExtResource("1_st")\nrun_stride = {%s}\n' % body + keep)
        print("wrote data/feel/stride_table.tres", len(table), "sheets", file=sys.stderr)


if __name__ == "__main__":
    main()
