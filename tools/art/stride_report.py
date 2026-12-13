"""발 미끄럼 표 + 발 궤적 그림 (12-13): 적마다 '발이 땅에서 가는 빠르기 ÷ 몸 빠르기' (1.0 = 땅에 붙음) — 19.2d(재생 1배)와 지금(EnemyMotion.run_rate).
python tools/art/stride_report.py <표 tsv> <궤적 png> [적 id ...]
궤적: 몸이 제 빠르기로 1.2초 갈 때 가장 낮은 발의 땅 위 자리 (가로 시간, 세로 앞으로). 회색 = 몸. 땅에 붙으면 발이 계단(평평 → 한 걸음),
미끄러지면 몸 선을 따라 비스듬히 흐른다. 왼쪽 = 19.2d, 오른쪽 = 지금. 값은 data/feel/enemy_motion.tres·enemy_motion_data.gd 기본값을 읽는다.
"""
import glob
import os
import re
import sys

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
_src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "measure_stride.py"), encoding="utf-8").read()
MS = {"__file__": os.path.join(os.path.dirname(os.path.abspath(__file__)), "measure_stride.py")}
exec(_src.replace("\nmain()\n", "\n"), MS)


def motion_defaults():
    src = open(os.path.join(ROOT, "scripts", "data", "enemy_motion_data.gd"), encoding="utf-8").read()
    d = {k: float(v) for k, v in re.findall(r"@export var (\w+): float = ([\d.]+)", src)}
    tres = open(os.path.join(ROOT, "data", "feel", "enemy_motion.tres"), encoding="utf-8").read()
    d.update({k: float(v) for k, v in re.findall(r"^(\w+) = ([\d.]+)$", tres, re.M)})
    return d


def rate_now(d, st, cell, fs, n, fps, sp, sc, k):
    loop = n / fps
    if cell * d["stride_min_share"] <= st <= cell * d["stride_max_share"]:
        return min(max(sp * loop / max(st * sc * k, 1.0), d["rate_min"]), d["rate_max"]), "잰 보폭"
    h = sp * loop / (fs * sc * k * d["body_fill"])
    fix = h / min(max(h, d["stride_lo"]), d["stride_hi"])
    return min(max(fix, d["rate_min"]), d["rate_max"]), "띠"


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    out_tsv, out_png = sys.argv[1], sys.argv[2]
    pick = sys.argv[3:]
    d = motion_defaults()
    sheets = {}
    for p in sorted(glob.glob(os.path.join(ROOT, "assets", "sprites", "*", "*.tres"))):
        try:
            s = MS["parse_sheet"](p)
            if not s:
                continue
            st, n, fps = MS["stride"](s)
            i = s["names"].index("run")
            img = Image.open(MS["res"](s["textures"][i])).convert("RGBA")
            cell = MS["cell_size"](s, i, img)
            xs = [MS["foot_x"](MS["cell_image"](s, i, 0, f, img)[0]) for f in range(n)]
            sheets["res://" + os.path.relpath(p, ROOT).replace(os.sep, "/")] = (st, n, fps, cell, s["frame"], xs)
        except (OSError, ValueError, IndexError, AttributeError):
            continue
    ai = open(os.path.join(ROOT, "data", "enemies", "enemy_ai.tres"), encoding="utf-8").read()

    def num(key, text, default):
        m = re.search(r"^" + key + r" = ([\d.]+)", text, re.M)
        return float(m.group(1)) if m else default
    bk, mk = num("boss_size_mult", ai, 1.0), num("mid_boss_size_mult", ai, 1.0)
    rows = []
    for f in sorted(glob.glob(os.path.join(ROOT, "data", "enemies", "*.tres"))):
        t = open(f, encoding="utf-8").read()
        m = re.search(r'path="(res://assets/sprites/[^"]+\.tres)" id="([^"]+)"', t)
        if not m or ('sprite_sheet = ExtResource("%s")' % m.group(2)) not in t or m.group(1) not in sheets:
            continue
        sp, sc = num("move_speed", t, 100.0), num("sprite_scale", t, 1.0)
        if sp <= 0:
            continue
        k = bk if "is_boss = true" in t else (mk if "boss_feel =" in t else 1.0)
        st, n, fps, cell, fs, xs = sheets[m.group(1)]
        rate, how = rate_now(d, st, cell, fs, n, fps, sp, sc, k)
        world = st * sc * k
        rows.append(dict(id=os.path.basename(f)[:-5], sp=sp, world=world, fps=fps, n=n, sc=sc * k, cell=cell, xs=xs,
                         before=world * fps / n / sp, after=world * fps / n * rate / sp, rate=rate, how=how))
    with open(out_tsv, "w", encoding="utf-8", newline="\n") as fh:
        fh.write("적\t이동px/s\t보폭px(세상)\tfps\t칸\t19.2d 비율\t지금 비율\t재생 배율\t방식\n")
        for r in rows:
            fh.write("%s\t%g\t%.0f\t%g\t%d\t%.2f\t%.2f\t%.2f\t%s\n" % (r["id"], r["sp"], r["world"], r["fps"], r["n"], r["before"], r["after"], r["rate"], r["how"]))
    sel = [r for r in rows if r["id"] in pick] if pick else sorted(rows, key=lambda r: r["before"])[:6]
    try:
        font = ImageFont.truetype(r"C:\Windows\Fonts\malgun.ttf", 14)
    except OSError:
        font = ImageFont.load_default()
    W, H, pad = 460, 230, 36  # 칸 하나: 가로 = 시간 0~1.2초, 세로 = 땅 위 자리 (아래 → 위로 앞으로)
    im = Image.new("RGB", (W * 2, H * len(sel)), (245, 238, 222))
    dr = ImageDraw.Draw(im)
    for ri, r in enumerate(sel):
        for ci, (label, rate, col) in enumerate((("19.2d", 1.0, (190, 60, 50)), ("지금", r["rate"], (40, 110, 60)))):
            ox, oy = ci * W, ri * H
            ratio = r["world"] * r["fps"] / r["n"] * rate / r["sp"]
            dr.rectangle((ox + 2, oy + 2, ox + W - 2, oy + H - 2), outline=(200, 190, 170))
            dr.text((ox + 8, oy + 6), "%s %s  발/몸 %.2f" % (r["id"], label, ratio), font=font, fill=(30, 30, 30))
            span = r["sp"] * 1.2 + r["cell"] * r["sc"]
            to_xy = lambda t, gx: (ox + pad + t / 1.2 * (W - 2 * pad), oy + H - pad - (gx / span) * (H - 2 * pad - 20))
            dr.line([to_xy(0, 0), to_xy(1.2, r["sp"] * 1.2)], fill=(170, 170, 170), width=1)  # 몸
            pts = []
            t = 0.0
            while t <= 1.2:
                fr = int(t * r["fps"] * rate) % r["n"]
                fx = r["xs"][fr]
                if fx is not None:
                    pts.append(to_xy(t, r["sp"] * t + (fx - r["cell"] / 2.0) * r["sc"] + r["cell"] * r["sc"] / 2.0))
                t += 1.0 / 60.0
            for p0, p1 in zip(pts, pts[1:]):
                if p1[1] >= p0[1] - (H - 2 * pad) * 0.25:  # 발 바뀜(크게 튐)은 잇지 않는다
                    dr.line([p0, p1], fill=col, width=2)
    im.save(out_png)
    inside = lambda v: 0.85 <= v <= 1.15
    print("적 %d | 19.2d 0.85~1.15 안 %d | 지금 안 %d" % (len(rows), sum(inside(r["before"]) for r in rows), sum(inside(r["after"]) for r in rows)))


main()
