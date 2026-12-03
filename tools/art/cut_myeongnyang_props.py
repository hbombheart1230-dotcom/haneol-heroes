"""명량 지도 원본(assets/concept/stages/maps)에서 소품을 윤곽대로 오려 assets/props/myeongnyang/ 에 투명 PNG로.

바탕이 흰 종이가 아니라 흙·갑판이라 cut_props.py(흰 배경 자동 분리)를 못 써서, 윤곽을 손으로 딴 다각형으로 자른다.
새 모델·새 그림 없이 지도 그림 조각을 그대로 쓴다. 쓰기: python tools/art/cut_myeongnyang_props.py
"""
import os

from PIL import Image, ImageDraw, ImageFilter

OUT = "assets/props/myeongnyang"
MAP = "assets/concept/stages/maps/myeongnyang_%s.png"  # 다른 전장 도구가 OUT·MAP·PROPS를 바꿔 쓴다
SIDE = 220  # 긴 변 (지도에 그려진 같은 물건과 화면 크기가 비슷하게)
SS = 4  # 윤곽 부드럽게: 이 배로 키워 그린 뒤 줄인다
IMPORT = ('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\n'
          "compress/mode=1\ncompress/lossy_quality=0.7\nmipmaps/generate=false\n")

# 이름: (지도, 원본 상자, 상자를 긴 변 500으로 키운 그림 위의 윤곽 점, 뚫린 구멍 점)
PROPS = {
    "rope_coil": ("shore", (60, 1185, 210, 1295),
                  [(25, 185), (30, 130), (60, 90), (110, 60), (180, 42), (260, 40), (330, 55), (390, 80), (435, 125),
                   (455, 175), (450, 215), (420, 255), (370, 290), (300, 315), (230, 328), (160, 310), (90, 285), (45, 245)],
                  [(132, 150), (172, 117), (240, 102), (308, 112), (338, 136), (318, 164), (250, 183), (182, 183), (142, 168)]),
    "jar": ("shore", (845, 885, 955, 1005),
            [(125, 90), (170, 60), (260, 52), (340, 62), (378, 92), (380, 140), (405, 165), (398, 188), (420, 230),
             (428, 290), (415, 350), (380, 400), (355, 425), (345, 448), (300, 464), (190, 464), (132, 448), (115, 420),
             (80, 375), (58, 310), (56, 240), (72, 195), (95, 170), (86, 145), (122, 130)], []),
    "crate": ("shore", (55, 1105, 180, 1205),
              [(45, 99), (238, 34), (268, 34), (444, 138), (447, 214), (431, 230), (427, 362), (360, 366), (322, 364),
               (215, 383), (140, 361), (48, 316), (43, 170)], []),
    "oar": ("wreck", (80, 1000, 300, 1190),
            [(40, 38), (60, 28), (205, 162), (258, 196), (292, 222), (342, 235), (474, 350), (470, 362), (455, 356),
             (450, 374), (432, 368), (420, 390), (398, 392), (300, 320), (256, 270), (230, 222), (190, 184), (44, 55)], []),
    "oar_broken": ("wreck", (790, 880, 990, 1080),
                   [(48, 274), (56, 260), (160, 172), (213, 139), (250, 108), (370, 10), (394, 4), (386, 24), (272, 128),
                    (246, 170), (196, 230), (136, 304), (122, 298), (112, 310), (96, 294), (80, 298), (70, 284)], []),
}


def cut(name: str) -> tuple:
    stage, box, outline, hole = PROPS[name]
    src = Image.open(MAP % stage).convert("RGB").crop(box)
    k = max(src.size) / 500.0 * SS
    mask = Image.new("L", (src.width * SS, src.height * SS), 0)
    draw = ImageDraw.Draw(mask)
    draw.polygon([(x * k, y * k) for x, y in outline], fill=255)
    if hole:
        draw.polygon([(x * k, y * k) for x, y in hole], fill=0)
    im = src.resize(mask.size, Image.LANCZOS).convert("RGBA")
    im.putalpha(mask.filter(ImageFilter.GaussianBlur(SS * 0.6)))
    im = im.crop(mask.getbbox())
    f = SIDE / max(im.size)
    im = im.resize((round(im.width * f), round(im.height * f)), Image.LANCZOS)
    os.makedirs(OUT, exist_ok=True)
    path = "%s/%s.png" % (OUT, name)
    im.save(path, optimize=True)
    if not os.path.exists(path + ".import"):
        with open(path + ".import", "w", encoding="utf-8", newline="\n") as fh:
            fh.write(IMPORT)
    return im.size


if __name__ == "__main__":
    for n in PROPS:
        print(n, cut(n))
