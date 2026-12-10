"""0.5 가독성 처방 숫자 확인 + 비교 그림 (Godot 없이): floor_grade 셰이더와 구역 wash를 그대로 흉내 내
처방 전·후 바닥에서 (가) 붉은 예고 인주색(seal_bright)과 비슷한 픽셀 비율, (나) 흰·회색 적(밝기 0.75 이상)과 밝기가 비슷한 픽셀 비율을 잰다.
  python tools/art/v05_readability.py <출력 폴더>      (그림: <전장>_<구역>_전후.png, 왼쪽 처방 전 · 오른쪽 처방 후, 붉은 칸·흰 칸 견본 포함)
"""
import os
import re
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
LUMA = np.array([0.2126, 0.7152, 0.0722])
SEAL = np.array([0.72, 0.13, 0.10])
INK = np.array([0.09, 0.09, 0.11])


def parse_look(path: str) -> dict:
    d = {"value_mult": 1.0, "saturation": 1.0, "contrast": 1.0, "pivot": 0.3, "tint_mix": 0.0, "tint_split": 0.3,
         "shadow_tint": [1, 1, 1], "light_tint": [1, 1, 1]}
    for line in open(path, encoding="utf-8"):
        m = re.match(r"(\w+) = (.*)", line.strip())
        if not m or m.group(1) not in d:
            continue
        v = m.group(2)
        d[m.group(1)] = [float(x) for x in re.findall(r"[-\d.]+", v)[:3]] if v.startswith("Color") else float(v)
    return d


def grade(img: np.ndarray, look: dict, wash: tuple = None) -> np.ndarray:
    y = (img * LUMA).sum(-1, keepdims=True)
    c = (y + (img - y) * look["saturation"]) * look["value_mult"]
    c = np.maximum((c - look["pivot"]) * look["contrast"] + look["pivot"], 0.0)
    y2 = (c * LUMA).sum(-1, keepdims=True)
    t = np.clip((y2 - look["tint_split"] * 0.4) / (look["tint_split"] * 1.4), 0, 1)
    t = t * t * (3 - 2 * t)
    tint = np.array(look["shadow_tint"]) * (1 - t) + np.array(look["light_tint"]) * t
    toned = tint * (y2 / np.maximum((tint * LUMA).sum(-1, keepdims=True), 0.02))
    c = c * (1 - look["tint_mix"]) + toned * look["tint_mix"]
    c = np.clip(c, 0, 1)
    if wash:
        a = wash[3]
        c = c * (1 - a) + np.array(wash[:3]) * a
    return c


def lab(rgb: np.ndarray) -> np.ndarray:
    lin = np.where(rgb > 0.04045, ((rgb + 0.055) / 1.055) ** 2.4, rgb / 12.92)
    m = np.array([[0.4124, 0.3576, 0.1805], [0.2126, 0.7152, 0.0722], [0.0193, 0.1192, 0.9505]])
    xyz = lin @ m.T / np.array([0.9505, 1.0, 1.089])
    f = np.where(xyz > 0.008856, np.cbrt(xyz), 7.787 * xyz + 16 / 116)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)


def near_seal(img: np.ndarray) -> float:
    d = np.linalg.norm(lab(img) - lab(SEAL[None, None, :]), axis=-1)
    return float((d < 28.0).mean())


def near_white(img: np.ndarray) -> float:
    y = (img * LUMA).sum(-1)
    return float((y >= 0.68).mean())


def main(out: str) -> None:
    os.makedirs(out, exist_ok=True)
    base = {"value_mult": 1.0, "saturation": 1.0, "contrast": 1.0, "pivot": 0.3, "tint_mix": 0.0, "tint_split": 0.3, "shadow_tint": [1, 1, 1], "light_tint": [1, 1, 1]}
    # (전장, 구역 그림, 처방 look, 처방 wash, 처방 전 look(한산 빌린 것))
    cases = [
        ("noryang", "noryang_burning_deck", "noryang_night", (0.2, 0.34, 0.62, 0.14), "hansan_1592"),
        ("noryang", "noryang_mudflat", "noryang_night", (0.2, 0.34, 0.62, 0.12), "hansan_sekibune"),
        ("noryang", "noryang_stranded_flagship", "noryang_night", (0.22, 0.32, 0.6, 0.14), "hansan_atakebune"),
        ("yodong", "yodong_frozen_river", "yodong_ice", (0.1, 0.18, 0.4, 0.16), "hansan_1592"),
        ("four_garrisons", "four_garrisons_forest", "four_garrisons_leaf", (0.25, 0.38, 0.55, 0.12), "hansan_1592"),
    ]
    print("전장 구역 | 붉은 예고색과 비슷한 픽셀 전→후 | 흰 적과 밝기 비슷한 픽셀 전→후 (원본 그림 / 처방 없음)")
    for stage, zone, look, wash, old in cases:
        im = Image.open(os.path.join(ROOT, "assets/concept/stages/maps", zone + ".png")).convert("RGB")
        im.thumbnail((512, 768))
        a = np.asarray(im, dtype=np.float32) / 255.0
        before = grade(a, parse_look(os.path.join(ROOT, "data/stages/looks", old + ".tres")))
        after = grade(a, parse_look(os.path.join(ROOT, "data/stages/looks", look + ".tres")), wash)
        print("%s %s | seal %.1f%%→%.1f%% (원본 %.1f%%) | white-like %.1f%%→%.1f%% (원본 %.1f%%)" % (
            stage, zone, near_seal(before) * 100, near_seal(after) * 100, near_seal(a) * 100,
            near_white(before) * 100, near_white(after) * 100, near_white(a) * 100))
        w, h = im.size
        sheet = Image.new("RGB", (w * 3 + 40, h + 90), (20, 18, 18))
        d = ImageDraw.Draw(sheet)
        font = ImageFont.truetype("C:/Windows/Fonts/malgun.ttf", 20) if os.path.exists("C:/Windows/Fonts/malgun.ttf") else None
        for k, arr in enumerate((a, before, after)):
            sheet.paste(Image.fromarray((arr * 255).astype(np.uint8)), (k * (w + 20), 60))
            ox = k * (w + 20) + 10
            d.rectangle([ox, h + 66, ox + 50, h + 86], fill=tuple((SEAL * 255).astype(int)))  # 붉은 예고 견본
            d.rectangle([ox + 60, h + 66, ox + 110, h + 86], fill=(230, 230, 235))  # 흰 적 견본
            d.rectangle([ox + 120, h + 66, ox + 170, h + 86], fill=tuple((INK * 255).astype(int)), outline=(200, 200, 200))
        d.text((10, 20), "원본 그림 | 한산 빌린 look (처방 전) | 처방 후 (%s + 구역 wash)  견본: 붉은 예고 · 흰 적 · 먹" % look, fill=(230, 220, 200), font=font)
        sheet.save(os.path.join(out, "%s_%s_전후.png" % (stage, zone)))


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "build", "preview", "v05", "readability"))
