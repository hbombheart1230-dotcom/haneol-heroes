"""아군 지원 모습 시험 (12-16) 지금 ↔ 새 모습 비교 영상.

ally_show_shot.gd 가 on / proto 로 찍은 프레임 (2프레임마다 = 30fps) 두 폴더를 나란히 붙여
<out>.mp4 (원래 빠르기), <out>_slow.mp4 (0.5배속), <out>.gif (그림 검사용, 작게) 를 만든다.
python tools/shots/ally_look_compare.py <지금 폴더> <새 폴더> <out 경로(확장자 없이)> [x0 y0 x1 y1 확대] [시작 프레임] [끝 프레임]
"""
import os
import sys

import imageio.v2 as imageio
import numpy as np
from PIL import Image, ImageDraw, ImageFont

FONT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "fonts", "DeogonPrincess.ttf")


def frames(d):
    return sorted(f for f in os.listdir(d) if f.startswith("f_") and f.endswith(".png"))


def panel(path, box, zoom, label, font):
    im = Image.open(path).convert("RGB")
    if box:
        im = im.crop(box)
    if zoom != 1.0:
        im = im.resize((int(im.width * zoom), int(im.height * zoom)), Image.LANCZOS)
    dr = ImageDraw.Draw(im)
    dr.rectangle((0, 0, 150, 44), fill=(20, 22, 30))
    dr.text((10, 4), label, font=font, fill=(235, 230, 215))
    return im


def main():
    a, b, out = sys.argv[1], sys.argv[2], sys.argv[3]
    box = tuple(int(v) for v in sys.argv[4:8]) if len(sys.argv) > 8 else None
    zoom = float(sys.argv[8]) if len(sys.argv) > 8 else 1.0
    start = int(sys.argv[9]) if len(sys.argv) > 9 else 0
    fa, fb = frames(a), frames(b)
    end = int(sys.argv[10]) if len(sys.argv) > 10 else min(len(fa), len(fb))
    font = ImageFont.truetype(FONT, 30)
    rows = []
    for i in range(start, end):
        pa = panel(os.path.join(a, fa[i]), box, zoom, "지금", font)
        pb = panel(os.path.join(b, fb[i]), box, zoom, "새 모습", font)
        w = pa.width + pb.width + 8
        h = max(pa.height, pb.height)
        w += w % 2
        h += h % 2
        im = Image.new("RGB", (w, h), (12, 12, 16))
        im.paste(pa, (0, 0))
        im.paste(pb, (pa.width + 8, 0))
        rows.append(np.asarray(im))
    imageio.mimsave(out + ".mp4", rows, fps=30, macro_block_size=1, quality=8)
    slow = [r for r in rows for _ in (0, 1)]
    imageio.mimsave(out + "_slow.mp4", slow, fps=30, macro_block_size=1, quality=8)
    small = [Image.fromarray(r).resize((r.shape[1] // 2, r.shape[0] // 2)) for r in rows[::2]]
    small[0].save(out + ".gif", save_all=True, append_images=small[1:], duration=133, loop=0)
    print("frames", len(rows), "->", out)


if __name__ == "__main__":
    main()
