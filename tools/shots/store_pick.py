#!/usr/bin/env python3
"""스토어 화면 그림: store_ap.gd가 남긴 칸에서 볼 만한 것을 추린다 (마지막에 고르는 것은 사람 눈).

  python tools/shots/store_pick.py <결과 폴더(meta.csv, small/, big/)> <장면> [--n 12] [--out pick.jpg]
  python tools/shots/store_pick.py <결과 폴더> <장면> --crop 57 out.jpg     # 고른 칸을 둘에 맞춰 잘라 1080x1920으로

장면 고르는 법 (12-24 메인이 첫 벌을 보고 정함):
  dodge_cut  순신과 시마즈: 내닫아 피한 직후(0.6초 안) 해룡참(톡 기술·반격)이 막 나갔고 대장이 가까이. 둘이 화면 절반을 채우게 자름.
  giant      구루시마: 물살 칼이 지나간 뒤 — 뜬 예고 0, 대장이 치는 중이 아님, 피한 지 0.1~0.9초, 거인과 순신이 떨어져 둘 다 보임.
             새 물살 칼(fix/kurushima-stroke-29)이 든 판에서 찍는다.
  cards      패 고르기: 다 펼쳐진 뒤. 패 자리가 어두우면(밝기 60 아래) 쓰지 않는다. 새 패 화면이 든 판에서 찍는다.
  duo        함께 싸우기: 불려 온 영웅과 나란히(가로로 떨어지고 높이는 비슷), 뜬 예고 둘 이하. 둘이 크게 보이게 자름.
  horde      떼: 화면 안 적이 많고 그 순간 처치가 몰림.
자르기: 진짜 화면의 한 부분을 그대로 (덧그림 없음). 체력 막대·단추가 빠질 수 있다. 두 배까지 자르므로 2160x3840으로 찍는다
  (-f resolution=2160x3840 -f fixed_fps=30, HH_SHOT_NO_COMBO=1 = 연타 글씨가 반쯤 잘리지 않게). 1080 아래로 떨어지는 자르기는 하지 않는다.
띠 글을 얹을 그림은 머리가 위 15% 아래에 있는 칸을 앞세운다.
"""
import argparse
import csv
import os

from PIL import Image, ImageDraw

BAND = 0.15
CARD_LIGHT = 60
OUT = (1080, 1920)
LIKE_CROP = 0.6  # 이보다 더 다가가면 누가 어디서 싸우는지 안 보인다
MIN_CROP = 0.5  # 2160x3840에서 1080x1920까지만


def rows(d):
    with open(os.path.join(d, "meta.csv"), encoding="utf-8") as f:
        return [{k: float(v) for k, v in r.items()} for r in csv.DictReader(f)]


def gap(r, a, b):
    """화면 높이 몫으로 잰 둘 사이 (가로 9 : 세로 16)."""
    if r[a + "_x"] < 0 or r[b + "_x"] < 0:
        return 9.0
    return (((r[a + "_x"] - r[b + "_x"]) * 9 / 16) ** 2 + (r[a + "_y"] - r[b + "_y"]) ** 2) ** 0.5


def inside(r, who, top=BAND + 0.08):
    return 0.08 < r[who + "_x"] < 0.92 and top < r[who + "_y"] < 0.88


def score(scene, r, prev):
    """클수록 좋음, None이면 뺌."""
    if scene == "dodge_cut":
        if not (inside(r, "hero") and inside(r, "boss")) or r["since_evade"] > 0.6 or r["since_skill"] > 0.5 or int(r["slot"]) not in (1, 4):
            return None
        return 3 - abs(r["since_skill"] - 0.2) * 4 - abs(gap(r, "hero", "boss") - 0.14) * 6 - r["tells"] * 0.3
    if scene == "giant":
        if not (inside(r, "hero") and inside(r, "boss", 0.35)) or r["tells"] > 0 or r["boss_state"] == 1 or not 0.1 <= r["since_evade"] <= 0.9:
            return None
        return 3 - abs(gap(r, "hero", "boss") - 0.22) * 6 + (1.0 if r["boss_state"] == 2 else 0.0)
    if scene == "duo":
        if not (inside(r, "hero") and inside(r, "ally")) or r["tells"] > 2:
            return None
        return 3 - abs(gap(r, "hero", "ally") - 0.15) * 8 - abs(r["hero_y"] - r["ally_y"]) * 8 + min(r["on_screen"], 12) * 0.08 - r["since_skill"] * 0.5
    if scene == "horde":
        return r["on_screen"] * 0.2 + (r["kills"] - prev["kills"]) * 1.0 - r["tells"] * 0.05
    return r["i"]  # cards: 나중 칸일수록 다 펼쳐짐


def box(scene, r, w, h):
    """둘이 화면 절반을 채우는 9:16 자리 (그림 px). 영웅 키를 화면 높이 0.085로 본다."""
    other = "ally" if scene == "duo" else "boss"
    tall = 0.085 if scene == "duo" else 0.12
    x0, x1 = sorted((r["hero_x"], r[other + "_x"]))
    y0 = min(r["hero_y"] - 0.085, r[other + "_y"] - tall)
    y1 = max(r["hero_y"], r[other + "_y"])
    need = max((x1 - x0) + 0.16, (y1 - y0) * 1.6)  # 화면 몫 (가로·세로 같은 배율)
    k = min(max(need, LIKE_CROP), 1.0)
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2 - 0.03 * k
    left = min(max(cx - k / 2, 0), 1 - k)
    top = min(max(cy - k / 2, 0), 1 - k)
    return tuple(round(v) for v in (left * w, top * h, (left + k) * w, (top + k) * h))


def picture(d, kind, i):
    return os.path.join(d, kind, ("s" if kind == "big" else "t") + "_%04d.jpg" % i)


def card_light(d, i):
    """패 자리(가운데 가로 띠)의 밝기 0~255."""
    p = picture(d, "small", i)
    if not os.path.exists(p):
        return -1.0
    im = Image.open(p).convert("L")
    im = im.crop((int(im.width * 0.03), int(im.height * 0.28), int(im.width * 0.97), int(im.height * 0.72)))
    return sum(k * n for k, n in enumerate(im.histogram())) / (im.width * im.height)


def main():
    a = argparse.ArgumentParser()
    a.add_argument("dir"), a.add_argument("scene", choices=["dodge_cut", "giant", "cards", "duo", "horde"])
    a.add_argument("--n", type=int, default=12), a.add_argument("--out", default="pick.jpg")
    a.add_argument("--crop", nargs=2, metavar=("칸", "그림"))
    o = a.parse_args()
    rs = rows(o.dir)
    if o.crop:
        r = rs[int(o.crop[0])]
        im = Image.open(picture(o.dir, "big", int(r["i"]))).convert("RGB")
        assert im.width >= OUT[0] / MIN_CROP, "2160x3840으로 찍은 칸만 자른다 (지금 %d)" % im.width
        im.crop(box(o.scene, r, *im.size)).resize(OUT, Image.LANCZOS).save(o.crop[1], quality=95, subsampling=0)
        return
    got, dark = [], []
    for k, r in enumerate(rs):
        s = score(o.scene, r, rs[max(k - 3, 0)])
        if o.scene == "cards":
            light = card_light(o.dir, int(r["i"]))
            if light < CARD_LIGHT:
                dark.append(light)
                s = None
        if s is not None:
            got.append((s, r))
    got.sort(key=lambda x: -x[0])
    best = []
    for s, r in got:  # 붙은 칸끼리는 하나만
        if all(abs(r["i"] - b[1]["i"]) >= 2 for b in best):
            best.append((s, r))
        if len(best) == o.n:
            break
    print("%d칸 가운데 맞는 것 %d" % (len(rs), len(got)))
    if dark and max(dark) >= 0:
        print("어두워서 뺀 칸 %d (가장 밝은 것도 %.0f, 바라는 밝기 %d)" % (sum(v >= 0 for v in dark), max(dark), CARD_LIGHT))
    if not best:
        return
    W = Image.new("RGB", (6 * 274, -(-len(best) // 6) * 486))
    for j, (s, r) in enumerate(best):
        p = picture(o.dir, "small", int(r["i"]))
        im = Image.open(p if os.path.exists(p) else picture(o.dir, "big", int(r["i"]))).convert("RGB")
        d = ImageDraw.Draw(im)
        if o.scene in ("dodge_cut", "duo", "giant"):
            d.rectangle(box("duo" if o.scene == "duo" else o.scene, r, *im.size), outline="yellow", width=3)
        im = im.resize((270, 480))
        ImageDraw.Draw(im).text((6, 6), "%d  %.1f" % (r["i"], s), fill="yellow", stroke_width=2, stroke_fill="black")
        W.paste(im, (j % 6 * 274, j // 6 * 486))
        print("칸 %d 점수 %.2f 피한 뒤 %.2f초 기술 %.2f초 예고 %d" % (r["i"], s, r["since_evade"], r["since_skill"], r["tells"]))
    W.save(o.out, quality=88)


if __name__ == "__main__":
    main()
