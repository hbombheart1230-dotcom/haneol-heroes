"""붓 입자 그림 아틀라스: 기술·내닫기 입자(VfxBrushParts)가 쓰는 붓 그림을 원본 해상도 그대로 한 장에 모은다.
그림마다 따로면 입자가 섞일 때 그림 수만큼 그리기 호출이 든다 (성좌진 +4, 2026-12-03). 한 장이면 묶인다.
칸 사이 PAD px, 가장자리 화소를 EXTRUDE px 늘여 (선형 필터가 이웃 칸·빈칸을 섞지 않게). 손실 압축 없음 (png).
python tools/art/pack_brush_atlas.py  → assets/vfx/brush_parts_atlas.png, 칸 자리를 출력 (data/vfx/brush_parts.tres에 적는다).
"""
from PIL import Image

SRC = ["star_burst", "brush_line", "brush_splat", "brush_crescent", "brush_dot"]
PAD = 4
EXTRUDE = 2
SIZE = 1024
DIR = "assets/vfx/"


def extrude(atlas, im, x, y):
    w, h = im.size
    atlas.paste(im, (x, y))
    for i in range(1, EXTRUDE + 1):  # 위·아래·왼·오른 한 줄씩 늘임
        atlas.paste(im.crop((0, 0, w, 1)), (x, y - i))
        atlas.paste(im.crop((0, h - 1, w, h)), (x, y + h - 1 + i))
        atlas.paste(im.crop((0, 0, 1, h)), (x - i, y))
        atlas.paste(im.crop((w - 1, 0, w, h)), (x + w - 1 + i, y))


def main():
    ims = {n: Image.open(DIR + n + ".png").convert("RGBA") for n in SRC}
    atlas = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    x, y, shelf = PAD, PAD, 0
    regions = {}
    for n in SRC:
        w, h = ims[n].size
        if x + w + PAD > SIZE:
            x, y, shelf = PAD, y + shelf + PAD, 0
        assert y + h + PAD <= SIZE, "아틀라스가 작다"
        extrude(atlas, ims[n], x, y)
        regions[n] = (x, y, w, h)
        x += w + PAD
        shelf = max(shelf, h)
    atlas.save(DIR + "brush_parts_atlas.png", optimize=True)
    for n, r in regions.items():
        print(n, "Rect2(%d, %d, %d, %d)" % r)


if __name__ == "__main__":
    main()
