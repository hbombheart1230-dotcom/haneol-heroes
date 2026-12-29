"""소품 바닥 그림자 굽기 (12-24, 사용자 "평면이라 떠 보인다" → 뿌리는 그림자).
소품 그림마다 닿는 밑변을 찾아 그림자를 만든다 (영웅 발밑 그림자만큼 또렷하게 — 첫 판은 게임 크기에서 안 보였다): 밑변을 따라 짙고 좁은 것 (틈 메움) + 옅고 넓은 것 (다리 사이도 메움).
소품 그림은 건드리지 않는다 (자리·판정 그대로). 그림자는 assets/props_shadow/<전장>/<이름>.png, 절반 해상도,
소품 영역을 양옆 SIDE·아래 BELOW만큼 넓힌 캔버스 (scripts/world/prop_shadow.gd가 같은 값으로 그린다).
색은 전장 바닥 (게임 칸의 가운데 값)을 어둡게 한 것 — 새까맣지 않게.
    python tools/art/prop_shadows.py <repo> [미리보기 jpg]"""
import sys, os, glob
from PIL import Image, ImageDraw, ImageFilter, ImageChops

SIDE, BELOW = 0.25, 0.3  # prop_shadow.gd의 SIDE·BELOW와 같아야 한다
GROUND = {  # 게임 칸에서 뽑은 바닥 가운데 색 (2026-12-24, tools/shots/prop_tour.gd)
    'chochungdo': (213, 168, 110), 'four_garrisons': (180, 126, 88), 'gyeongbok': (136, 93, 64), 'gyeongbokgung': (136, 93, 64),
    'hansan': (38, 85, 98), 'manchuria': (161, 115, 52), 'mukpodo': (135, 128, 123), 'myeongnyang': (165, 133, 104),
    'noryang': (55, 37, 57), 'silla': (147, 102, 55), 'tsushima': (184, 126, 72), 'yodong': (43, 74, 100),
    'common': (120, 100, 80), 'ojukheon': (110, 110, 90),
}
# 바닥에 누운 것·매달린 것·물 위의 것·바닥 무늬·솟는 말뚝 (자기 움직임이 있다): 그림자 없음
SKIP = ('brush', 'ink_puddle', 'leaf_', 'maple_leaf', 'screen_', 'scroll', 'web_', 'deck_', 'oar', 'planks', 'rope', 'sea_rocks', 'wreck_',
    'geobukseon', 'arrows_', 'manchuria/grass', 'landmark_grapes', 'siege_ladder', 'frost_reeds', 'palisade_',
    'powder_keg')  # 화약통은 제 시트에 그림자가 있다 (pack_powder_keg.py)
# 이미 받침돌·풀·흙이 그려진 것과 풀 포기: 옅게
SOFT = ('landmark_', 'pillar', 'palace_gate', 'rack', 'toenmaru', 'haetae', 'stone_lantern', 'pine_stone_bed', 'rocks_', 'rock_', 'spear', 'flags',
    'cart', 'wheel', 'fence', 'cockscomb', 'cucumber', 'daylily', 'eggplant', 'poppy', 'wild_sage', 'watermelon', 'mast_sail', 'gate_', 'barrier_',
    'railing', 'roof_tiles', 'rank_stones', 'banner_yellow', 'banner_blue')


def hull(pts):
    pts = sorted(set(pts))
    if len(pts) < 3: return pts
    def half(seq):
        h = []
        for p in seq:
            while len(h) >= 2 and (h[-1][0] - h[-2][0]) * (p[1] - h[-2][1]) - (h[-1][1] - h[-2][1]) * (p[0] - h[-2][0]) <= 0: h.pop()
            h.append(p)
        return h
    lo, up = half(pts), half(reversed(pts))
    return lo[:-1] + up[:-1]


def shadow(im, color, strength):
    W, H = im.size
    a = im.getchannel('A').point(lambda v: 255 if v > 60 else 0)
    box = a.getbbox()
    if not box: return None
    px = a.load(); oh = box[3] - box[1]
    bot = {}
    for x in range(box[0], box[2]):
        for y in range(box[3] - 1, box[1] - 1, -1):
            if px[x, y]: bot[x] = y; break
    base = max(bot.values())
    band = min(max(0.18 * (box[2] - box[0]), 6.0), 0.45 * oh)  # 비스듬히 본 밑면 타원이 들어갈 만큼
    t = max(3, round(0.05 * oh))
    ox = round(W * SIDE); cw, ch = W + ox * 2, H + round(H * BELOW)
    foot = Image.new('L', (cw, ch), 0); d = ImageDraw.Draw(foot); pts = []
    for x, y in bot.items():
        if y >= base - band:
            d.line((x + ox, y - t, x + ox, y), fill=255); pts += [(x + ox, y), (x + ox, y - t)]
    u = max(W, 60) / 240.0
    span = Image.new('L', (cw, ch), 0)
    h = hull(pts)
    if len(h) >= 3: ImageDraw.Draw(span).polygon(h, fill=255)
    def layer(m, dx, dy, blur, k):
        m = ImageChops.offset(m, round(dx), round(dy)).filter(ImageFilter.GaussianBlur(blur))
        return m.point(lambda v: int(v * k))
    tight = layer(foot.filter(ImageFilter.MaxFilter(3)), 0, 2 * u, 1.6 * u, 0.82)       # 틈 메움
    wide = layer(foot.filter(ImageFilter.MaxFilter(2 * round(7 * u) + 1)), 4 * u, 5 * u, 5 * u, 0.62)  # 넓게 깔림
    mid = layer(span.filter(ImageFilter.MaxFilter(2 * round(3 * u) + 1)), 3 * u, 4 * u, 4 * u, 0.45)                                          # 다리 사이
    inv = ImageChops.multiply(ImageChops.multiply(ImageChops.invert(tight), ImageChops.invert(wide)), ImageChops.invert(mid))
    alpha = ImageChops.invert(inv).point(lambda v: min(255, int(v * strength)))
    out = Image.new('RGBA', (cw, ch), color + (0,)); out.putalpha(alpha)
    return out.resize((max(1, cw // 2), max(1, ch // 2)), Image.LANCZOS)


def main():
    repo = sys.argv[1]; root = repo + '/assets/props/'; made = []
    for f in sorted(glob.glob(root + '**/*.png', recursive=True)):
        rel = f[len(root):-4].replace('\\', '/')
        if any(s in rel for s in SKIP): continue
        folder = rel.split('/')[0]; g = GROUND.get(folder, GROUND['common'])
        dark = (g[0] * 0.3 + g[1] * 0.59 + g[2] * 0.11) < 90  # 어두운 바닥 (한산·노량 갑판, 요동 얼음): 같은 세기로는 안 보인다
        color = tuple(int(c * (0.1 if dark else 0.16) + (4 if dark else 7)) for c in g)  # 바닥을 어둡게, 새까맣지 않게
        im = Image.open(f).convert('RGBA')
        s = shadow(im, color, (0.7 if any(k in rel for k in SOFT) else 1.0) * (1.35 if dark else 1.0))
        if s is None: continue
        dst = repo + '/assets/props_shadow/' + rel + '.png'; os.makedirs(os.path.dirname(dst), exist_ok=True); s.save(dst)
        made.append((rel, im, s, g))
    print(len(made), 'shadows')
    if len(sys.argv) > 2:
        C = 230; cols = 8; rows = (len(made) + cols - 1) // cols
        sheet = Image.new('RGB', (cols * C, rows * C), (0, 0, 0))
        for n, (rel, im, s, g) in enumerate(made):
            cw, ch = s.width * 2, s.height * 2; cell = Image.new('RGBA', (cw, ch), g + (255,))
            cell.alpha_composite(s.resize((cw, ch), Image.BILINEAR)); cell.alpha_composite(im, (round(im.width * SIDE), 0))
            cell.thumbnail((C - 4, C - 16)); sheet.paste(cell.convert('RGB'), ((n % cols) * C + 2, (n // cols) * C + 14))
            ImageDraw.Draw(sheet).text(((n % cols) * C + 2, (n // cols) * C + 1), rel[:36], fill=(255, 230, 120))
        sheet.save(sys.argv[2], quality=88)


if __name__ == '__main__':
    main()
