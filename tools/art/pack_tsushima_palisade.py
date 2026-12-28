"""대마도 목책 그림(Codex image_gen, 초록 바탕 3x2) → 투명 시트. python pack_tsushima_palisade.py <원본.png> <나갈.png>
초록을 빼고 가장자리의 초록 물을 걷어낸 뒤, 토막마다 밑동을 같은 줄에 맞춰 담는다."""
import sys
import numpy as np
from PIL import Image

CELL = (256, 224)  # 칸 (px)
FOOT = 212  # 칸 안 밑동 줄
SCALE = 0.5


def keyed(img):
    a = np.asarray(img.convert("RGB")).astype(np.float32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    over = g - np.maximum(r, b)  # 초록이 넘치는 몫
    alpha = np.clip(1.0 - (over - 12.0) / 150.0, 0.0, 1.0)
    g2 = np.minimum(g, np.maximum(r, b))  # 초록 물 걷기
    out = np.dstack([r, g2, b])
    safe = np.maximum(alpha, 0.05)[..., None]
    out = np.where(alpha[..., None] < 1.0, np.clip(out / safe, 0, 255), out)
    out[alpha < 1.0] *= 0.55  # 둘레는 먹 테 쪽으로
    return Image.fromarray(np.dstack([out, alpha * 255.0]).astype(np.uint8), "RGBA")


def main(src, dst):
    im = keyed(Image.open(src))
    w, h = im.width // 3, im.height // 2
    sheet = Image.new("RGBA", (CELL[0] * 3, CELL[1] * 2))
    for n in range(6):
        cell = im.crop((n % 3 * w, n // 3 * h, (n % 3 + 1) * w, (n // 3 + 1) * h))
        box = cell.getchannel("A").point(lambda v: 255 if v > 24 else 0).getbbox()
        cut = cell.crop(box)
        cut = cut.resize((round(cut.width * SCALE), round(cut.height * SCALE)), Image.LANCZOS)
        assert cut.width <= CELL[0] and cut.height <= FOOT, (n, cut.size)
        sheet.paste(cut, (n % 3 * CELL[0] + (CELL[0] - cut.width) // 2, n // 3 * CELL[1] + FOOT - cut.height))
        print(n, cut.size)
    sheet.save(dst, optimize=True)


main(*sys.argv[1:3])
