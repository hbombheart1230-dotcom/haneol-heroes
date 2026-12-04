"""중간 우두머리 한 수 전·후 클립을 전장 하나의 mp4(+그림 검사용 gif)로 (tools/shots/mid_moves_clips.gd 출력).

쓰기: python tools/shots/mid_moves_compose.py <clips 폴더> <전장 이름> <적 id,적 id,…> <출력 mp4> [<출력 gif>]
- 적마다 전(왼쪽)·후(오른쪽) 나란히, 위에 수 이름·전/후 띠. 적 셋을 차례로 잇는다.
- mp4는 imageio-ffmpeg (6fps — 촬영이 초당 약 5장), gif는 그림 검사용으로 작게 (세 칸에 하나, 절반 크기).
"""
import sys
from pathlib import Path

import imageio.v2 as imageio
from PIL import Image, ImageDraw, ImageFont

FONT = "assets/fonts/DeogonPrincess.ttf"
NAMES = {
    "myeong_inferno": "화염 무사 · 손 밖에서 드나들기", "myeong_shadow": "쌍칼 무사 · 꽂힌 칼 터뜨리기", "myeong_ronin": "삿갓 낭인 · 밀린 졸병 되돌아오기",
    "noryang_ironclad": "무쇠 무사 · 소용돌이 밟기", "noryang_ninja": "그림자 닌자 · 물길 따라 던지기", "noryang_lantern": "등불 무사 · 등불 말리기",
    "yodong_rider": "돌격 기병 · 끌려도 박차고 나가기", "yodong_archer": "성벽 명궁 · 동료 싸우는 동안 저격", "yodong_horn": "뿔나팔수 · 깨우기",
    "silla_spear": "창 장 · 큰 기술 빈틈 찌르기", "silla_archer": "궁수 장 · 나무 방패 세워 두기", "silla_shaman": "무당 · 넋 일으키기",
    "tsushima_ronin": "녹슨 낭인 · 붙은 것 끌고 들이닥치기", "tsushima_crossbow": "신호 쇠뇌 · 오래 선 자리에 신호 사격", "tsushima_sand": "모래바람 무사 · 가림",
    "fg_rider": "기마 · 되돌아 달리기", "fg_archer": "털가죽 궁수 · 풀리면 되갚기", "fg_driver": "몰이꾼 · 흩어 몰기",
    "cc2_mantis": "갑옷 사마귀 · 마무리 뒤 낚아채기", "cc2_frog": "창 개구리 · 벽 너머 뛰어들기", "cc2_toad": "두꺼비 · 혀로 벌레 낚아채기",
    "mk_beast": "사자 괴물 · 덩치로 막아서기", "mk_frog": "비 개구리 · 먹비 장막", "mk_squirrel": "도적 다람쥐 · 반격 비키기",
}
BAR = 56


def frames(d: Path) -> list:
    return [Image.open(p).convert("RGB") for p in sorted(d.glob("f_*.png"))]


def pair(stage: str, eid: str, a: Image.Image, b: Image.Image, font, small) -> Image.Image:
    w, h = a.size
    out = Image.new("RGB", (w * 2 + 6, h + BAR), (24, 22, 26))
    out.paste(a, (0, BAR))
    out.paste(b, (w + 6, BAR))
    dr = ImageDraw.Draw(out)
    dr.text((10, 6), "%s — %s" % (stage, NAMES.get(eid, eid)), font=font, fill=(240, 232, 214))
    dr.text((10, BAR - 22), "전 (한산·초충도 본)", font=small, fill=(200, 196, 186))
    dr.text((w + 16, BAR - 22), "후 (한 수)", font=small, fill=(240, 214, 150))
    return out


def main() -> int:
    clips, stage, ids, mp4 = Path(sys.argv[1]), sys.argv[2], sys.argv[3].split(","), sys.argv[4]
    gif = sys.argv[5] if len(sys.argv) > 5 else ""
    font = ImageFont.truetype(FONT, 26)
    small = ImageFont.truetype(FONT, 18)
    seq = []
    for eid in ids:
        a, b = frames(clips / ("%s_before" % eid)), frames(clips / ("%s_after" % eid))
        n = min(len(a), len(b))
        seq += [pair(stage, eid, a[i], b[i], font, small) for i in range(n)]
    if not seq:
        print("no frames")
        return 1
    w, h = seq[0].size
    w2, h2 = w - w % 16, h - h % 16  # mp4는 16 배수
    with imageio.get_writer(mp4, fps=6, codec="libx264", quality=7, macro_block_size=16) as wr:
        for im in seq:
            wr.append_data(__import__("numpy").asarray(im.crop((0, 0, w2, h2))))
    if gif:
        small_seq = [im.resize((w // 2, h // 2)) for im in seq[::3]]
        small_seq[0].save(gif, save_all=True, append_images=small_seq[1:], duration=250, loop=0)
    print("ok %d frames -> %s" % (len(seq), mp4))
    return 0


if __name__ == "__main__":
    sys.exit(main())
