# 대장 원소 묶음 판 (boss_fx_board.gd HH_BOARD_CLIP=1 결과에서): HH_BD=<판 폴더> python3 boss_element_sheet.py <out.png> <crop> <boss> <suffix:이름[:dx:dy]> ...
# HH_KS_MORE=20,24 = 칸 더 (사지 돌파 등 늦게 마르는 기술). 칸 중심 = 친 순간 대장·영웅 화면 자리의 가운데 (+dx,dy), 행 = 기술 old 위 / new 아래.
import sys, math, glob, os
BD = os.environ.get('HH_BD', '/tmp/bd')  # <BD>/<대장>_<suffix>_e0|e1/clip*/
from PIL import Image, ImageDraw, ImageFont
out, crop, boss = sys.argv[1], int(sys.argv[2]), sys.argv[3]
moves = [m.split(':') for m in sys.argv[4:]]
KS = [0, 1, 2, 3, 5, 8, 12, 16] + [int(k) for k in os.environ.get('HH_KS_MORE', '').split(',') if k]  # 늦게 마르는 기술: HH_KS_MORE=20,24
C, LW, TH = 240, 170, 26
font = ImageFont.truetype(os.path.join(os.path.dirname(__file__), '../../assets/fonts/DeogonPrincess.ttf'), 20)
W = Image.new('RGB', (LW + C * len(KS), len(moves) * 2 * (C + TH)), (24, 22, 20))
dr = ImageDraw.Draw(W)
r = 0
for mv in moves:
    suf, name = mv[0], mv[1]
    dx, dy = (int(mv[2]), int(mv[3])) if len(mv) > 3 else (0, 0)
    for el, tag in (('0', 'old'), ('1', 'new')):
        d = glob.glob('%s/%s_%s_e%s/clip*' % (BD, boss, suf, el))[0]
        v = [int(x) for x in open(d + '/hit.txt').read().split()]
        hit = math.ceil(v[0] / 2)
        cx = int((v[1] + v[3]) / 2 * 0.75) + dx  # 기준 화면 720x1280 → 찍은 540x960
        cy = int((v[2] + v[4]) / 2 * 0.75) + dy
        h = crop // 2
        cx = min(max(cx, h), 540 - h) if crop <= 540 else 270
        cy = min(max(cy, h), 960 - h)
        y0 = r * (C + TH)
        dr.text((8, y0 + TH + C // 2 - 24), name, font=font, fill=(240, 230, 210))
        dr.text((8, y0 + TH + C // 2 + 4), tag, font=font, fill=(255, 200, 120) if tag == 'new' else (180, 180, 180))
        for i, k in enumerate(KS):
            im = Image.open('%s/f%04d.png' % (d, hit + k)).convert('RGB')
            cell = im.crop((cx - h, cy - h, cx + h, cy + h)).resize((C, C), Image.LANCZOS)
            x = LW + i * C
            W.paste(cell, (x, y0 + TH))
            dr.text((x + 6, y0 + 2), 'k%02d' % k, font=font, fill=(240, 230, 210))
        print(boss, suf, tag, 'hit', hit, 'center', cx, cy)
        r += 1
W.quantize(colors=128, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).save(out, optimize=True)
