"""A/B 비교 GIF: 같은 입력으로 찍은 프레임 폴더 여럿을 나란히 붙인다 (feel_program 실험마다 "gif 나란히").
python tools/shots/side_by_side_gif.py <출력 gif> <폴더1>=<이름1> <폴더2>=<이름2> ... [--slow 1.0] [--scale 0.6] [--crop x0,y0,x1,y1]
--crop: 0~1 비율로 잘라 크게 본다 (예: 영웅 둘레 0.25,0.3,0.75,0.75).
폴더는 hades_move_gif.gd 같은 도구의 출력 (f_000.png..., times.txt). 프레임 수가 다르면 짧은 쪽에 맞춘다.
이름은 영문·숫자로 (PIL 기본 글꼴은 한글이 없다).
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw


def frames(folder: Path) -> list[Path]:
    return sorted(folder.glob("f_*.png"))


def main() -> None:
    args = sys.argv[1:]
    slow = 1.0
    scale = 0.6
    if "--slow" in args:
        i = args.index("--slow")
        slow = float(args[i + 1])
        del args[i : i + 2]
    if "--scale" in args:
        i = args.index("--scale")
        scale = float(args[i + 1])
        del args[i : i + 2]
    crop = None
    if "--crop" in args:
        i = args.index("--crop")
        crop = [float(x) for x in args[i + 1].split(",")]
        del args[i : i + 2]
    out = Path(args[0])
    cols = []
    for spec in args[1:]:
        folder, _, name = spec.partition("=")
        cols.append((frames(Path(folder)), name or Path(folder).name))
    n = min(len(f) for f, _ in cols)
    times = (Path(args[1].partition("=")[0]) / "times.txt").read_text().split()
    step_ms = int(times[1]) - int(times[0]) if len(times) > 1 else 67
    sheet = []
    for k in range(n):
        ims = [Image.open(f[k]).convert("RGB") for f, _ in cols]
        if crop:
            ims = [im.crop((int(crop[0] * im.width), int(crop[1] * im.height), int(crop[2] * im.width), int(crop[3] * im.height))) for im in ims]
        w, h = int(ims[0].width * scale), int(ims[0].height * scale)
        canvas = Image.new("RGB", (w * len(ims) + 4 * (len(ims) - 1), h + 22), (0, 0, 0))
        d = ImageDraw.Draw(canvas)
        for j, (im, (_, name)) in enumerate(zip(ims, cols)):
            x = j * (w + 4)
            canvas.paste(im.resize((w, h)), (x, 22))
            d.text((x + 6, 5), f"{name}   {k * step_ms} ms", fill=(255, 230, 80))
        sheet.append(canvas.quantize(colors=192))
    sheet[0].save(out, save_all=True, append_images=sheet[1:], duration=int(step_ms * slow), loop=0, optimize=True)
    print(f"{out} {n} frames x {len(cols)} cols, {step_ms * slow:.0f} ms/frame")


if __name__ == "__main__":
    main()
