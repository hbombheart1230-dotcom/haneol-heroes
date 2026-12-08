"""붉은 갑옷 적 시트 다시 칠하기 (사용자 12-08: 다홍·인주 쪽 빨강 → 자주. 처음 석간주·주황은 빛바래 보여 바꿈).
값은 tools/art/recolor_sheets.json. 원본(구운 그대로)은 assets/sprites_src/<시트>/ 에 두고(.gdignore — 가져오기·내보내기 안 함),
다시 칠한 것을 게임이 읽는 assets/sprites/<시트>/ 에 쓴다. 시트 하위 폴더(예: 구루시마 deck/)는 건드리지 않는다.

  python -I tools/art/recolor_sheets.py              # 값대로 모든 시트를 원본에서 다시 만든다 (몇 번 돌려도 같은 결과)
  python -I tools/art/recolor_sheets.py --rebaked 이름 # 다시 구운 뒤: assets/sprites/<이름>/*.png를 원본으로 옮기고 다시 칠함
  python -I tools/art/recolor_sheets.py --check       # 원본에서 다시 만든 것과 지금 시트가 같은지만 본다 (바꾸지 않음)

색 계산 (CIELAB, D65): 색상각 h가 hue_lo보다 작거나 hue_hi보다 큰(붉은 쪽) 화소 가운데 채도 C*가 c_min 넘는 것을
c_min~c_min+ramp 사이에서 부드럽게 골라, 색상각을 가까운 쪽으로 돌려 target_h로, 채도를 min(C×gain, c_max)로 옮긴다. 밝기 L*·알파는 그대로.
"""
import json
import os
import shutil
import sys

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CONF = os.path.join(ROOT, "tools", "art", "recolor_sheets.json")
SRC = os.path.join(ROOT, "assets", "sprites_src")
DST = os.path.join(ROOT, "assets", "sprites")
M = np.array([[0.4124, 0.3576, 0.1805], [0.2126, 0.7152, 0.0722], [0.0193, 0.1192, 0.9505]])
W = np.array([0.9505, 1.0, 1.089])


def recolor(rgba: np.ndarray, p: dict) -> np.ndarray:
    a = rgba.astype(np.float64) / 255.0
    rgb = a[..., :3]
    lin = np.where(rgb > 0.04045, ((rgb + 0.055) / 1.055) ** 2.4, rgb / 12.92)
    xyz = lin @ M.T / W
    f = np.where(xyz > 0.008856, np.cbrt(xyz), 7.787 * xyz + 16 / 116)
    L = 116 * f[..., 1] - 16
    A = 500 * (f[..., 0] - f[..., 1])
    B = 200 * (f[..., 1] - f[..., 2])
    C = np.hypot(A, B)
    h = (np.degrees(np.arctan2(B, A)) + 360) % 360
    sel = ((h < p["hue_lo"]) | (h > p["hue_hi"])) & (C > p["c_min"])
    w = np.clip((C - p["c_min"]) / p["ramp"], 0, 1) * sel
    dh = (p["target_h"] - h + 180) % 360 - 180  # 가까운 쪽으로 돈다 (목표가 0/360 너머여도)
    hh = np.radians(h + dh * w)
    cc = C + (np.minimum(C * p["gain"], p["c_max"]) - C) * w
    fy = (L + 16) / 116
    fx = fy + cc * np.cos(hh) / 500
    fz = fy - cc * np.sin(hh) / 200

    def inv(t):
        return np.where(t ** 3 > 0.008856, t ** 3, (t - 16 / 116) / 7.787)

    lin2 = np.clip((np.stack([inv(fx), inv(fy), inv(fz)], -1) * W) @ np.linalg.inv(M).T, 0, 1)
    s2 = np.where(lin2 > 0.0031308, 1.055 * lin2 ** (1 / 2.4) - 0.055, 12.92 * lin2)
    out = np.concatenate([s2, a[..., 3:]], -1)
    return (out * 255 + 0.5).astype(np.uint8)


def pngs(d: str) -> list:
    return sorted(f for f in os.listdir(d) if f.endswith(".png") and os.path.isfile(os.path.join(d, f)))


def adopt(name: str) -> None:
    """지금 게임 시트(구운 그대로)를 원본 자리로 옮긴다."""
    src, dst = os.path.join(SRC, name), os.path.join(DST, name)
    os.makedirs(src, exist_ok=True)
    for f in set(pngs(src)) - set(pngs(dst)):  # 다시 구우며 빠진 동작의 옛 원본은 지운다
        os.remove(os.path.join(src, f))
    for f in pngs(dst):
        shutil.copy2(os.path.join(dst, f), os.path.join(src, f))


def build(name: str, p: dict, check: bool) -> bool:
    src, dst = os.path.join(SRC, name), os.path.join(DST, name)
    same = pngs(src) == pngs(dst) if check else True  # 원본 없는 게임 시트(새로 구운 동작)도 다름
    for f in pngs(src):
        im = Image.open(os.path.join(src, f)).convert("RGBA")
        out = Image.fromarray(recolor(np.asarray(im), p), "RGBA")
        target = os.path.join(dst, f)
        if check:
            same &= os.path.exists(target) and np.array_equal(np.asarray(Image.open(target).convert("RGBA")), np.asarray(out))
        else:
            out.save(target, optimize=True)
    return same


def main(argv: list) -> None:
    conf_path = CONF  # --conf <파일>: 다른 값으로 칠해 보기. --check 없이 쓰면 게임 시트를 덮으니, 보고 나서 --conf 없이 다시 돌린다
    if "--conf" in argv:
        i = argv.index("--conf")
        if i + 1 >= len(argv) or argv[i + 1].startswith("--"):
            sys.exit("--conf 뒤에 값 파일 경로")
        conf_path = argv[i + 1]
    conf = json.load(open(conf_path, encoding="utf-8"))
    check = "--check" in argv
    rebaked = None
    if "--rebaked" in argv:
        i = argv.index("--rebaked")
        if check or i + 1 >= len(argv) or argv[i + 1] not in conf["sheets"]:
            sys.exit("--rebaked 뒤에 recolor_sheets.json의 시트 이름 하나 (--check와 함께 쓰지 않음)")
        rebaked = argv[i + 1]
        if os.path.isdir(os.path.join(SRC, rebaked)) and build(rebaked, dict(conf["defaults"], **conf["sheets"][rebaked]), True):
            sys.exit(rebaked + ": 지금 시트가 이미 다시 칠한 것과 같다 — 다시 굽지 않았으면 --rebaked 없이 돌린다 (두 번 칠함 막음)")
    if not check:
        os.makedirs(SRC, exist_ok=True)
        open(os.path.join(SRC, ".gdignore"), "w").close()
    bad = []
    for name, extra in conf["sheets"].items():
        p = dict(conf["defaults"], **extra)
        if name == rebaked or not os.path.isdir(os.path.join(SRC, name)):
            if check:
                bad.append(name + " (원본 없음)")
                continue
            adopt(name)
        if not build(name, p, check):
            bad.append(name)
        print(("확인 " if check else "칠함 ") + name)
    if bad:
        sys.exit("다름: " + ", ".join(bad))


if __name__ == "__main__":
    main(sys.argv[1:])
