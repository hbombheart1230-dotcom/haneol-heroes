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
# 상자 (12-24 둘째 판): 밧줄 상자는 안 쓴다. 명량은 옛 그림 그대로, 노량은 명량 상자를 불빛 색으로 (노량 옛 그림만 시점이 틀렸다)
m = Image.open(R + '/assets/props/myeongnyang/crate.png').convert('RGBA'); a = m.getchannel('A')
rgb = ImageEnhance.Brightness(ImageEnhance.Color(m.convert('RGB')).enhance(1.25)).enhance(1.45)
rgb = ImageChops.multiply(rgb, Image.new('RGB', m.size, (255, 150, 92)))
t = rgb.convert('RGBA'); t.putalpha(a)
c = Image.new('RGBA', (220, 213), (0, 0, 0, 0)); c.alpha_composite(t, ((220 - m.width) // 2, 213 - m.height)); c.save(OUT + '/noryang_crate.png')
# 풀 없는 통 (요동·신라의 부서지는 물건: 얼음 위에 풀 난 통이 보였다): 같은 나무통 둘
big = barrel.resize((round(barrel.width * 0.86), round(barrel.height * 0.86)), Image.LANCZOS)
small = barrel.resize((round(barrel.width * 0.62), round(barrel.height * 0.62)), Image.LANCZOS).transpose(Image.FLIP_LEFT_RIGHT)
cv = Image.new('RGBA', (200, 128), (0, 0, 0, 0)); cv.alpha_composite(big, (24, 128 - big.height - 8)); cv.alpha_composite(small, (112, 128 - small.height - 1))
cv.save(OUT + '/barrels_plain.png')
