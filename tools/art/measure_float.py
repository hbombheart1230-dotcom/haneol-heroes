"""'떠 보임' 재기 (12-28 사용자 '이동할때 떠보이는거 다 바꿔 찾아서'): 아군 장면의 말·군사와 적 졸병·중장의 발 미끄럼·자세 수·들썩임·그림자 틈.
그림에서 디딘 발이 칸마다 뒤로 가는 거리와, 게임 코드와 같은 셈으로 낸 몸이 나아간 거리를 견준다. 고치지 않고 재기만 한다.
python tools/art/measure_float.py ally [폭 높이]  /  python tools/art/measure_float.py enemy [적 id ...]   (폭·높이 = 화면이 보는 월드 px)
"""
import os
import re
import statistics as st
import sys

from PIL import Image, ImageChops

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import measure_contact_stride as mc  # noqa: E402
import measure_stride as ms  # noqa: E402

LOOP_SAME = 0.9  # 윤곽이 이만큼 겹치면 같은 자세


def txt(p):
    return open(ms.res(p), encoding="utf-8").read()


def num(t, key, default):
    m = re.search(r"^" + key + r" = ([-\d.]+)", t, re.M)
    return float(m.group(1)) if m else default


def vec(t, key, default):
    m = re.search(r"^" + key + r" = Vector2\(([-\d.]+), ([-\d.]+)\)", t, re.M)
    return (float(m.group(1)), float(m.group(2))) if m else default


def low_mask(c):
    return c.getchannel("A").point(lambda a: 255 if a > 96 else 0)


def poses(cells):
    """서로 다른 자세 수: 다리 쪽(아래 45%) 윤곽이 이미 센 칸과 LOOP_SAME 넘게 겹치면 되풀이."""
    kept, twin = [], []
    for i, c in enumerate(cells):
        m = low_mask(c)
        b = m.getbbox()
        m = m.crop((0, int(b[1] + (b[3] - b[1]) * 0.55), c.width, c.height)) if b else m
        full = Image.new("L", c.size)
        full.paste(m, (0, c.height - m.height))
        hit = None
        for j, k in kept:
            both = ImageChops.darker(full, k).histogram()[255]
            any_ = ImageChops.lighter(full, k).histogram()[255]
            if any_ and both / any_ > LOOP_SAME:
                hit = j
                break
        if hit is None:
            kept.append((i, full))
        else:
            twin.append((i, hit))
    return len(kept), twin


def tops(cells):
    return [low_mask(c).getbbox()[1] for c in cells]


def lows(cells):
    return [mc.lowest(c) for c in cells]


def planted(cells, sign, band):
    """[디딘 발이 한 칸에 뒤로 간 거리들(칸 px)], 땅 줄, 발이 땅에 닿은 칸 수."""
    g = max(lows(cells))
    fs = [mc.feet_at(c, g, band) for c in cells]
    n = len(cells)
    dx = []
    for f in range(n):
        for x in fs[f]:
            nxt = fs[(f + 1) % n]
            if nxt:
                v = (min(nxt, key=lambda y: abs(y - x)) - x) * sign
                if 0.0 < v < cells[0].width * 0.3:
                    dx.append(v)
    return dx, g, sum(1 for x in fs if x)


def row(*a):
    print("\t".join(str(round(x, 1)) if isinstance(x, float) else str(x) for x in a))


def grid(path, cols, rows, r, first, n):
    img = Image.open(ms.res(path)).convert("RGBA")
    w, h = img.width // cols, img.height // rows
    return [img.crop(((first + f) * w, r * h, (first + f + 1) * w, (r + 1) * h)) for f in range(n)]


def show(name, cells, scale, adv, sign, foot_y, shadow_dy, hop, band=4, known=0.0, steps=2):
    """adv = 한 칸 동안 몸이 나아간 px, known = 이미 아는 칸당 발 이동(칸 px), steps = 한 바퀴 디딤 수."""
    dx, g, on = planted(cells, sign, band)
    foot = (known if known else (st.median(dx) if dx else 0.0)) * scale
    n = len(cells)
    uniq, twin = poses(cells)
    per = max(on / steps, 1.0)  # 한 걸음 동안 발이 땅에 닿아 있는 칸 수
    t = tops(cells)
    lo = lows(cells)
    row(name, "칸 %d 자세 %d" % (n, uniq), "칸당 몸 %.1f 발 %.1f" % (adv, foot), "걸음당 미끄럼 %.0f" % (abs(adv - foot) * per),
        "비율 %.2f" % (adv / foot if foot else 99), "디딘 칸 %.1f" % per, "그림 들썩 %.0f + 코드 %.0f" % ((max(t) - min(t)) * scale, hop),
        "발-그림자 %.0f~%.0f" % (shadow_dy - (max(lo) + 1 - foot_y) * scale, shadow_dy - (min(lo) + 1 - foot_y) * scale + hop), twin)


def ally(w, h):
    print("화면 %d x %d (월드 px)" % (w, h))
    # 만주 기병: 획 -0.2 → 1.2 화면 폭, 1.8초. 보폭은 굽기 작업 stride_m
    cav = [grid("res://assets/sprites/ally_goguryeo_cav/run.png", 12, 3, r, 0, 12) for r in range(3)]
    k = 383.0 / 288.0
    v = 1.4 * w / 1.8
    show("만주 기병 (%.0f px/s)" % v, cav[0], k, v / 20.6, -1.0, 0.78 * 288, 6.0, 6.0, 6, 1.677 * 100.0 / 12.0, 1)
    # 신라 보병: 위로 걷는 뒷모습. 디딘 발은 화면 아래(+y)로 간다 → 90도 돌려 x로 잰다
    inf = grid("res://assets/sprites/ally_goguryeo_inf/run.png", 12, 1, 0, 0, 12)
    k = 230.0 / 192.0
    dist = 1.55 * h
    lo = lows(inf)
    go = 1.4 * 0.7
    print("신라 보병: 간 거리 %.0f px, 16바퀴 → 한 바퀴 %.0f px, 움직이는 동안 초당 칸 평균 %.0f (끝 %.0f), 초당 걸음 %.1f, 가장 빠를 때 %.0f px/s" % (
        dist, dist / 16, 16 * 12 / go, 16 * 12 / go * 1.6, 32 / go, dist / go * 1.6))
    print("  발 맨 아래 y(칸 px)", lo, "→ 디딘 발이 화면 아래로 간 폭 %.0f px / 반 바퀴, 몸은 %.0f px" % ((max(lo) - min(lo)) * k, dist / 32))
    uniq, twin = poses(inf)
    t = tops(inf)
    print("  자세 %d 되풀이 %s 그림 들썩 %.0f + 코드 4, 발-그림자 가운데 %.0f~%.0f" % (uniq, twin, (max(t) - min(t)) * k,
          4 - (max(lo) + 1 - 0.88 * 192) * k, 4 - (min(lo) + 1 - 0.88 * 192) * k + 4))
    # 4군 매복
    k = 212.0 / 256.0
    for r, nm in enumerate(["칼", "창", "큰 칼"]):
        for first, what, sp in ((0, "달려나옴", 0.0), (8, "돌아감", 820.0)):
            c = grid("res://assets/sprites/ally_joseon_ambush/raiders.png", 12, 3, r, first, 4)
            s = sp or (0.35 * w + 110.0) / 0.55
            show("4군 %s %s (%.0f px/s)" % (nm, what, s), c, k, s / 13.0, -1.0, 0.93 * 200, 2.0, 0.0, 5)
    # 대마도 목책: 제자리 찌르기 (걷지 않고 말뚝 뒤에서 70px를 미끄러져 나온다)
    print("대마도 목책: 찌르기 4칸, 발이 stab_back 70 px를 0.084초에 미끄러져 나오고 0.14초에 들어감, 그림자 없음(코드에 그리기 없음)")


def enemy(ids):
    d = {k: float(v) for k, v in re.findall(r"@export var (\w+): float = ([\d.]+)", txt("res://scripts/data/enemy_motion_data.gd"))}
    tb = txt("res://data/feel/stride_table.tres")

    def table(key):
        m = re.search(key + r" = \{(.*?)\}", tb, re.S)
        return {a: float(b) for a, b in re.findall(r'"([^"]+)": ([-\d.]+)', m.group(1))} if m else {}
    run, con = table("run_stride"), table("contact_stride")
    live = {f[:-5] for f in os.listdir(ms.res("res://data/live3d"))}
    for i in ids:
        t = txt("res://data/enemies/%s.tres" % i)
        m = re.search(r'path="(res://assets/sprites/[^"]+\.tres)"', t)
        if not m:
            continue
        sheet = m.group(1)
        s = ms.parse_sheet(ms.res(sheet))
        if not s:
            continue
        a = s["names"].index("run")
        img = Image.open(ms.res(s["textures"][a])).convert("RGBA")
        n, fps = s["counts"][a], s["fps"][a]
        cell = ms.cell_size(s, a, img)
        look = num(t, "art_scale", 1.0)
        k = num(t, "sprite_scale", 1.0) * look
        sp = num(t, "move_speed", 100.0)
        loop = n / fps
        way = "디딘 발"
        if con.get(sheet, 0) > 0:
            rate = sp * loop / (con[sheet] * k)
        elif 0.25 * cell <= run.get(sheet, 0) <= 1.8 * cell:
            rate, way = min(max(sp * loop / (run[sheet] * k), 0.4), 4.0), "예전 합"
        else:
            ratio = sp * loop / (s["frame"] * k * 0.8)
            rate, way = min(max(ratio / min(max(ratio, 0.55), 1.15), 0.4), 4.0), "띠"
        adv = sp / (rate * fps)
        off = vec(t, "sprite_offset", (0, 0))[1] * look
        for dr, sign in ((0, -1.0), (s["dirs"] // 2, 1.0)):
            cells = [ms.cell_image(s, a, dr, f, img)[0] for f in range(n)]
            shadow = num(t, "body_radius", 20.0) * 0.7 - off
            show("%s%s %s [%s, 초당 %.0f칸]" % (i, " (3D로 보임)" if i in live else "", "오른쪽" if dr == 0 else "왼쪽", way, rate * fps), cells, k, adv, sign, cell / 2.0, shadow, 1.2)


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    if sys.argv[1] == "ally":
        ally(*(float(x) for x in (sys.argv[2:4] or (660, 1468))))
    else:
        enemy(sys.argv[2:])
