"""4영웅 기술 같은 단계 비교판 (12-16 안 D 확인): build/skill_look/<hero>_<slot>/f_NNN.png (skill_clip.gd, 30fps, 0.4초에 씀)
에서 쓴 뒤 TIMES초 프레임을 잘라 한 장으로. python tools/probe/skill_look_board.py <root> <out.png> [hero,hero…]"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

TIMES = [0.1, 0.2, 0.35, 0.5, 0.8, 1.2]
CAST = 0.4
NAMES = {
    "gwanggaeto": ("광개토", {"tap": "뇌진격", "dash": "벽력돌파", "charge": "낙뢰", "counter": "정복자의 일격"}),
    "yi_sun_sin": ("순신", {"tap": "해룡참", "dash": "파도격", "charge": "칼바람", "counter": "울돌목"}),
    "sejong": ("세종", {"tap": "정음진", "dash": "유성", "charge": "성좌진", "counter": "해시계 멈춤"}),
    "shin_saimdang": ("사임당", {"tap": "풀벌레 부르기", "dash": "발묵", "charge": "화폭 펼치기", "counter": "매화 만개"}),
}
SLOTS = ["tap", "dash", "charge", "counter"]
CROP = (0, 140, 540, 760)  # 영웅(가운데 아래)과 앞 반원 적
TW = 190


def font(sz):
    for f in ["C:/Windows/Fonts/malgunbd.ttf", "C:/Windows/Fonts/malgun.ttf"]:
        try:
            return ImageFont.truetype(f, sz)
        except OSError:
            pass
    return ImageFont.load_default()


def main():
    root, out = Path(sys.argv[1]), sys.argv[2]
    heroes = sys.argv[3].split(",") if len(sys.argv) > 3 else list(NAMES)
    th = int(TW * (CROP[3] - CROP[1]) / (CROP[2] - CROP[0]))
    lw, hh = 150, 40
    rows = [(h, s) for h in heroes for s in SLOTS]
    W = lw + TW * len(TIMES) + 4 * len(TIMES)
    H = hh + len(rows) * (th + 4)
    img = Image.new("RGB", (W, H), (246, 242, 234))
    d = ImageDraw.Draw(img)
    f1, f2, f3 = font(22), font(18), font(15)
    for i, t in enumerate(TIMES):
        d.text((lw + i * (TW + 4) + 60, 10), "%dms" % int(t * 1000), fill=(30, 30, 30), font=f2)
    for r, (h, s) in enumerate(rows):
        y = hh + r * (th + 4)
        hn, sn = NAMES[h][0], NAMES[h][1][s]
        d.text((8, y + th // 2 - 30), hn, fill=(20, 20, 20), font=f1)
        d.text((8, y + th // 2 + 2), sn, fill=(60, 60, 60), font=f3)
        d.text((8, y + th // 2 + 22), "3단계", fill=(90, 90, 90), font=f3)
        for i, t in enumerate(TIMES):
            p = root / f"{h}_{s}" / ("f_%03d.png" % round((CAST + t) * 30))
            if not p.exists():
                continue
            tile = Image.open(p).convert("RGB").crop(CROP).resize((TW, th), Image.LANCZOS)
            img.paste(tile, (lw + i * (TW + 4), y))
    img.save(out)
    print(out, img.size)


if __name__ == "__main__":
    main()
