"""패 v4 영웅 영상 합치기 (12-24): card_v4_video_yi.gd 틀(JPG)로 기술마다 2열 3줄 칸 영상 하나.
칸: (패 없음 | 26) / (넓게 3 | 많이 3) / (변형 ① | ②). 같은 순간에 함께 시작, 3초 두 번, 폭 1080, 15MB 아래.
사용: python -I card_video_compose.py <새 틀 폴더> <26 틀 폴더> <출력 폴더> <기술 이름들 쉼표: tap,dash,...> <기술별 패 id 4개를 '기술=넓게,많이,변형1,변형2;...'>
(다른 영웅도 같은 꼴: 패 id 와 기술 이름만 바꾼다.)  글꼴: 맑은 고딕."""
import glob, os, sys, subprocess
from PIL import Image, ImageDraw, ImageFont
import imageio_ffmpeg

new_dir, old_dir, out_dir, skills, cardspec = sys.argv[1:6]
names = dict(x.split("=") for x in (sys.argv[6] if len(sys.argv) > 6 else "").split(",") if x)
cards = {s.split("=")[0]: s.split("=")[1].split(",") for s in cardspec.split(";")}
CROP = tuple(int(x) for x in os.environ.get('CARD_CROP', '0,270,540,730').split(','))
CW, CH = CROP[2] - CROP[0], CROP[3] - CROP[1]  # CARD_CROP=멀리서 찍은 편은 '0,250,540,710'  # 영웅 둘레 (영웅 화면 자리 ≈ 246,501), 크기 그대로
LABELS = ["패 없음", "26 (패 없음)", "넓게 3", "많이 3", "변형 ①", "변형 ②"]
TAIL = os.environ.get('CARD_TAIL', '')  # 멀리서 찍은 편: '---1.6' (스펙 뒤 ':-:1.6')
font = ImageFont.truetype("C:/Windows/Fonts/malgun.ttf", 17)
os.makedirs(out_dir, exist_ok=True)


def seq(d, key):
    fs = sorted(glob.glob(f"{d}/{key}_*.jpg"))
    return [Image.open(f).convert("RGB").crop(CROP).resize((CW, CH)) for f in fs]


for sk in skills.split(","):
    cs = cards[sk]
    keys = [(new_dir, f"{sk}-none-1---3-2-180{TAIL}"), (old_dir, f"{sk}-none-1---3-2-180{TAIL}")] + [(new_dir, f"{sk}-{c}-{3 if i < 2 else 1}---3-2-180{TAIL}") for i, c in enumerate(cs)]
    seqs = [seq(d, k) for d, k in keys]
    # 2열 3줄: (패 없음 | 26) / (넓게 3 | 많이 3) / (변형 ① | ②)
    n = min(len(s) for s in seqs)
    exe = imageio_ffmpeg.get_ffmpeg_exe()
    out = f"{out_dir}/yi_{sk}.mp4"
    p = subprocess.Popen([exe, "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{CW*2}x{CH*3}", "-r", "30", "-i", "-",
                          "-c:v", "libx264", "-crf", "27", "-preset", "slow", "-pix_fmt", "yuv420p", "-movflags", "+faststart", out], stdin=subprocess.PIPE, stderr=subprocess.DEVNULL)
    for rep in range(2):
        for i in range(n):
            g = Image.new("RGB", (CW * 2, CH * 3))
            d = ImageDraw.Draw(g)
            for c, s in enumerate(seqs):
                x, y = (c % 2) * CW, (c // 2) * CH
                g.paste(s[i], (x, y))
                t = f"{names.get(sk, sk)} · {LABELS[c]}"
                d.rectangle((x, y, x + d.textlength(t, font=font) + 10, y + 24), fill=(0, 0, 0))
                d.text((x + 5, y + 2), t, fill=(255, 255, 255), font=font)
            p.stdin.write(g.tobytes())
    p.stdin.close(); p.wait()
    print(out, os.path.getsize(out) // 1024, "KB", n, "틀")
