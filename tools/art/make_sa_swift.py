"""사임당 '걸음' 패의 안쪽 그림 (12-28): 새 그림 없이 있는 그림 셋을 겹친다.
바탕 = 발묵 기술 그림을 흐린 먹, 사람 = 영웅 고르기 그림(assets/ui/heroes/shin_saimdang_chosen.png)의 치맛자락과 내딛는 발, 지나온 먹 = 내닫기 붓 자국.
  python tools/art/make_sa_swift.py   # assets/concept/upgrade_icons/shin_saimdang/swift.png, 이어서 패 그림 둘 (걸음·빠른 기 모으기)
"""
import os
import sys

from PIL import Image, ImageEnhance, ImageFilter

sys.path.insert(0, os.path.dirname(__file__))
import make_upgrade_icons as icons  # noqa: E402

SIZE = 512
SCALE, AT = 2.3, (-30, -145)  # 내딛는 발이 가운데 왼쪽에 (오른쪽 아래는 표지 자리)
OUT = "assets/concept/upgrade_icons/shin_saimdang/swift.png"


def art() -> Image.Image:
    # 바탕: 발묵 기술 그림을 흐린 보랏빛 먹 (흰 치마와 발이 또렷하게)
    out = icons._load("assets/concept/icons_src/ink_bleed.png").crop((24, 24, 232, 232)).resize((SIZE, SIZE), Image.LANCZOS)
    out = ImageEnhance.Brightness(out.filter(ImageFilter.GaussianBlur(12)).convert("RGB")).enhance(0.6).convert("RGBA")
    ink = icons._load("assets/vfx/dash_ink.png")
    ink = ink.resize((640, int(640 * ink.height / ink.width)), Image.LANCZOS).transpose(Image.FLIP_LEFT_RIGHT)
    pale = Image.new("RGBA", ink.size, (246, 214, 232, 0))
    pale.putalpha(ink.getchannel("A").point(lambda v: int(v * 0.8)))
    _put(out, pale, (40, 300))
    girl = icons._load("assets/ui/heroes/shin_saimdang_chosen.png")
    legs = girl.crop((0, 300, 360, 540)).rotate(-6, expand=False, resample=Image.BICUBIC)
    legs = legs.resize((int(legs.width * SCALE), int(legs.height * SCALE)), Image.LANCZOS)
    shade = Image.new("RGBA", legs.size, (20, 8, 24, 0))
    shade.putalpha(legs.getchannel("A").filter(ImageFilter.GaussianBlur(10)).point(lambda v: int(v * 0.7)))
    _put(out, shade, (AT[0] + 10, AT[1] + 10))
    _put(out, legs, AT)
    return ImageEnhance.Contrast(out.convert("RGB")).enhance(1.25)


def _put(out: Image.Image, im: Image.Image, at) -> None:
    layer = Image.new("RGBA", out.size, (0, 0, 0, 0))
    layer.paste(im, at)
    out.alpha_composite(layer)


if __name__ == "__main__":
    art().save(os.path.join(icons.ROOT, OUT), optimize=True)
    for uid in ("swift", "canvas_fast"):
        icons.make_icon("shin_saimdang", uid).save(os.path.join(icons.ROOT, icons.icon_path("shin_saimdang", uid)), optimize=True)
