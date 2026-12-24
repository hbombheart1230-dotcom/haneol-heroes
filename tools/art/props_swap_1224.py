"""② 바꿔 끼우기: 한산 소품 원화에서 나무통·상자를 오려 같은 크기 캔버스에 놓는다. python swap.py <repo> <outdir>"""
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance, ImageChops
R, OUT = sys.argv[1], sys.argv[2]
src = Image.open(R + '/assets/concept/stages/hansan_props.png').convert('RGB')

def cut(box, poly=None, mirror_x=None):
    im = src.crop(box)
    g = im.convert('L').point(lambda v: 255 if v < 238 else 0)
    # 흰 바탕과 이어진 곳만 지운다 (물건 안의 밝은 점은 남김)
    bg = Image.new('L', (im.width + 2, im.height + 2), 0); bg.paste(g, (1, 1))
    ImageDraw.floodfill(bg, (0, 0), 128)
    m = bg.crop((1, 1, im.width + 1, im.height + 1)).point(lambda v: 0 if v == 128 else 255)
    if mirror_x is not None:  # 오른쪽은 다른 물건에 붙어 있어 왼쪽 윤곽을 뒤집어 쓴다
        left = m.crop((0, 0, mirror_x, im.height))
        mm = Image.new('L', im.size, 0); mm.paste(left, (0, 0))
        mm.paste(left.transpose(Image.FLIP_LEFT_RIGHT), (mirror_x - 1, 0))
        m = mm
    if poly:
        p = Image.new('L', im.size, 0); ImageDraw.Draw(p).polygon(poly, fill=255); m = ImageChops.multiply(m, p)
    m = m.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.7))
    im = im.convert('RGBA'); im.putalpha(m)
    return im.crop(m.getbbox())

def place(obj, size, fill=0.94, tint=None, sat=1.0, bright=1.0):
    k = min(size[0] * fill / obj.width, size[1] * fill / obj.height)
    o = obj.resize((round(obj.width * k), round(obj.height * k)), Image.LANCZOS)
    a = o.getchannel('A'); rgb = o.convert('RGB')
    rgb = ImageEnhance.Color(rgb).enhance(sat); rgb = ImageEnhance.Brightness(rgb).enhance(bright)
    if tint:
        rgb = ImageChops.multiply(rgb, Image.new('RGB', rgb.size, tint))
    o = rgb.convert('RGBA'); o.putalpha(a)
    c = Image.new('RGBA', size, (0, 0, 0, 0)); c.alpha_composite(o, ((size[0] - o.width) // 2, size[1] - o.height - 2))
    return c

barrel = cut((660, 88, 800, 232), mirror_x=64)
barrel.save(OUT + '/_barrel_raw.png')
place(barrel, (142, 162), tint=(150, 138, 128), sat=0.7).save(OUT + '/powder_keg.png')
# 밧줄로 묶은 앞 상자: 왼쪽 위는 다른 상자에 붙어 있어 윗모서리를 따라 자른다
crate = cut((980, 660, 1160, 780), poly=[(14, 46), (40, 32), (60, 22), (68, 18), (100, 19), (134, 37), (135, 72), (122, 80), (64, 108), (13, 88)])
crate.save(OUT + '/_crate_raw.png')
place(crate, (220, 190), sat=0.55, bright=0.92, fill=0.9).save(OUT + '/myeongnyang_crate.png')
place(crate, (220, 213), tint=(255, 178, 120), sat=1.15, bright=1.12).save(OUT + '/noryang_crate.png')
