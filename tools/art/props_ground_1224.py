"""① 발밑 묻기: 같은 전장의 있는 그림에서 풀·돌·낙엽·밧줄 조각을 떼어 물건 발치에 얹는다 (캔버스 크기 그대로).
python ground.py <repo> [미리보기 png] — 한 번만 돌린다 (다시 돌리면 조각이 겹친다; 원본은 git에서 되돌린다)."""
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageChops
R = sys.argv[1] + '/assets/props/'
_c = {}
def src(p):
    if p not in _c: _c[p] = Image.open(R + p + '.png').convert('RGBA')
    return _c[p]

def bit(p, box, k, flip=False, feather=0.22):
    b = src(p).crop(box)
    # 네모로 뗀 가장자리가 보이지 않게 둘레를 둥글게 흐린다
    m = Image.new('L', b.size, 0)
    fx, fy = b.width * feather, b.height * feather
    ImageDraw.Draw(m).rounded_rectangle((fx * 0.5, fy * 0.5, b.width - fx * 0.5, b.height - fy * 0.3), radius=min(fx, fy) * 1.6, fill=255)
    m = m.filter(ImageFilter.GaussianBlur(max(fx, fy) * 0.45))
    b.putalpha(ImageChops.multiply(b.getchannel('A'), m))
    b = b.resize((max(1, round(b.width * k)), max(1, round(b.height * k))), Image.LANCZOS)
    return b.transpose(Image.FLIP_LEFT_RIGHT) if flip else b

MG = 'manchuria/spears'; FG = 'four_garrisons/landmark_flagpole'
BITS = {
    'm_rock': lambda k=0.9, f=False: bit(MG, (22, 176, 84, 222), k, f),
    'm_rock2': lambda k=0.9, f=False: bit(MG, (106, 176, 174, 222), k, f),
    'm_tuft': lambda k=0.4, f=False: bit('manchuria/grass', (0, 0, 240, 126), k, f, 0.08),
    'f_leaf': lambda k=0.42, f=False: bit(FG, (62, 442, 130, 506), k, f),
    'f_leaf2': lambda k=0.42, f=False: bit(FG, (352, 436, 432, 502), k, f),
    's_stone': lambda k=0.5, f=False: bit('silla/cairn', (58, 110, 108, 142), k, f, 0.1),
    's_stone2': lambda k=0.45, f=False: bit('silla/cairn', (84, 18, 144, 44), k, f, 0.1),
    'h_rope': lambda k=0.2, f=False: bit('hansan/rope', (0, 0, 172, 118), k, f, 0.05),
}
# (그림, [(조각, 발 x, 발 y, 배율, 뒤집기)]) — 발 자리 = 조각의 아래 가운데
JOBS = {
    'four_garrisons/scaffold': [('f_leaf', 84, 121, 0.3, False), ('f_leaf2', 185, 133, 0.3, True), ('f_leaf', 48, 150, 0.4, False), ('f_leaf2', 150, 160, 0.4, False)],
    'silla/wattle_fence': [('s_stone2', 208, 119, 0.36, False), ('s_stone', 148, 137, 0.42, True), ('s_stone2', 93, 151, 0.42, False), ('s_stone', 40, 165, 0.5, False)],
    'hansan/banner_dragon': [('h_rope', 19, 247, 0.36, False)],
    'hansan/banner_phoenix': [('h_rope', 19, 247, 0.36, True)],
    'hansan/banner_blue': [('h_rope', 19, 247, 0.36, False)],
    'manchuria/gate_intact': [('m_tuft', 60, 470, 0.4, False), ('m_tuft', 700, 470, 0.4, True), ('m_tuft', 270, 480, 0.42, True), ('m_tuft', 480, 480, 0.42, False),
        ('m_tuft', 370, 478, 0.3, False), ('m_rock', 150, 506, 1.0, False), ('m_rock2', 600, 508, 1.0, True), ('m_rock2', 20, 476, 0.6, False), ('m_rock', 748, 476, 0.6, True)],
}
JOBS['manchuria/gate_broken'] = JOBS['manchuria/gate_intact']
# 깃대는 그림 왼쪽 끝에 붙어 있어 받침 (사린 밧줄)이 들어갈 자리가 없다 → 캔버스를 양옆 같은 만큼·아래로 넓힌다 (가운데와 물건 크기는 그대로)
PAD = {'hansan/banner_dragon': (30, 10), 'hansan/banner_phoenix': (30, 10), 'hansan/banner_blue': (30, 10)}

def run(write):
    out = {}
    for p, stamps in JOBS.items():
        im = Image.open(R + p + '.png').convert('RGBA')
        px, py = PAD.get(p, (0, 0))
        if px or py:
            big = Image.new('RGBA', (im.width + px * 2, im.height + py), (0, 0, 0, 0)); big.paste(im, (px, 0)); im = big
        for name, x, y, k, f in stamps:
            x += px
            b = BITS[name](k, f)
            layer = Image.new('RGBA', im.size, (0, 0, 0, 0)); layer.paste(b, (round(x - b.width / 2), round(y - b.height)))
            im = Image.alpha_composite(im, layer)
        out[p] = im
        if write: im.save(R + p + '.png')
    return out

if __name__ == '__main__':
    prev = len(sys.argv) > 2
    o = run(not prev)
    if prev:
        cells = []
        for p, im in o.items():
            k = 3 if im.width < 300 else 1.6
            a = Image.open(R + p + '.png').convert('RGBA')
            if p in PAD:
                big = Image.new('RGBA', im.size, (0, 0, 0, 0)); big.paste(a, (PAD[p][0], 0)); a = big
            for v in (a, im):
                bg = Image.new('RGBA', v.size, (176, 140, 84, 255)); bg.alpha_composite(v)
                h0 = int(v.height * 0.45); c = bg.crop((0, h0, v.width, v.height)); cells.append(c.resize((int(c.width * k), int(c.height * k)), Image.LANCZOS))
        W = 1500; x = y = rh = 0; sheet = Image.new('RGB', (W, 2600), (30, 30, 30))
        for c in cells:
            if x + c.width > W: x = 0; y += rh + 6; rh = 0
            sheet.paste(c, (x, y)); x += c.width + 6; rh = max(rh, c.height)
        sheet.crop((0, 0, W, y + rh)).save(sys.argv[2], quality=90)
