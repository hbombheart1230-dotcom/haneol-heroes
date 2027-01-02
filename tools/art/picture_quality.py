"""무손실로 들어가던 그림의 가져오기 화질을 정한다: 눈에 안 띄는 고화질 압축으로 (2027-01-02, docs/research/apk_size.md).

그림마다 화질 92와 96으로 실제로 눌러 보고, 화면에 그려지는 색(색 × 투명도)의 차이가 기준 안이면 그 화질을,
둘 다 넘거나 15%도 안 줄면 무손실로 둔다. 사람이 이미 다른 화질을 정해 둔 그림(0.92·0.96이 아닌 압축)은 건드리지 않는다. 투명도는 어느 화질에서도 그대로다(WebP가 따로 무손실로 담는다).

  python tools/art/picture_quality.py            표만 보기
  python tools/art/picture_quality.py --write    .import의 compress/mode·lossy_quality 고치기 (그 뒤 godot --headless --import)
새 그림을 넣은 뒤에도 그대로 다시 돌리면 된다. numpy·Pillow만 쓴다.
"""
import io
import re
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
DIRS = ["assets/vfx", "assets/ui", "assets/intro", "assets/sprites", "assets/props", "assets/textures"]
QUALITIES = (92, 96)
MEAN_MAX = 4.0   # 보이는 픽셀의 평균 차이 (0~255)
P99_MAX = 16.0   # 보이는 픽셀 100개 중 99개가 이 안
MIN_GAIN = 0.15  # 이보다 덜 줄면 무손실로 둔다
# 무손실로 남길 그림 (기준은 넘지 않아도 전후 그림에서 차이가 보였거나 셰이더가 색을 자료로 읽는 것)
KEEP = {
    "assets/vfx/flipbook/waki_gale_flow.png",  # 색이 그림이 아니라 흐르는 방향 (flipbook_ink.gdshader flow_tex)
    "assets/textures/grain/deck_planks.png",  # 갑판 결은 무손실로 두기로 함 (test_stage_look.gd)
}


def webp(img: Image.Image, **kw) -> bytes:
    b = io.BytesIO()
    img.save(b, "webp", method=2, **kw)  # method 2 = Godot webp_compression/compression_method 기본값
    return b.getvalue()


def judge(path: Path) -> tuple[str, int, int, int, float, float]:
    """(경로, 고른 화질 0=무손실, 무손실 크기, 고른 크기, 평균 차이, 99% 차이)"""
    img = Image.open(path).convert("RGBA")
    src = np.asarray(img).astype(np.int16)
    alpha = src[..., 3:4] / 255.0
    seen = src[..., 3] > 0
    if not seen.all() or src[..., 3].min() < 255:
        flat = img
    else:
        flat = img.convert("RGB")
    full = len(webp(flat, lossless=True, quality=100, exact=True))
    name = path.relative_to(ROOT).as_posix()
    if name in KEEP or not seen.any():
        return name, 0, full, full, 0.0, 0.0
    for q in QUALITIES:
        data = webp(flat, quality=q, use_sharp_yuv=True)
        out = np.asarray(Image.open(io.BytesIO(data)).convert("RGBA")).astype(np.int16)
        d = (np.abs(out[..., :3] - src[..., :3]) * alpha).max(-1)[seen]
        mean, p99 = float(d.mean()), float(np.percentile(d, 99))
        if mean <= MEAN_MAX and p99 <= P99_MAX and len(data) < full * (1.0 - MIN_GAIN):
            return name, q, full, len(data), mean, p99
    return name, 0, full, full, 0.0, 0.0


def write(name: str, q: int) -> bool:
    imp = ROOT / (name + ".import")
    old = imp.read_bytes().decode("utf-8")
    new = re.sub(r"(?m)^compress/mode=\d+", "compress/mode=%d" % (1 if q else 0), old)
    if q:
        new = re.sub(r"(?m)^compress/lossy_quality=[\d.]+", "compress/lossy_quality=%s" % (q / 100.0), new)
    if new != old:
        imp.write_bytes(new.encode("utf-8"))
    return new != old


def ours(path: Path) -> bool:
    """무손실이거나 이 도구가 정한 화질인 그림인가."""
    text = path.with_name(path.name + ".import").read_text("utf-8")
    mode = re.search(r"(?m)^compress/mode=(\d+)", text)
    q = re.search(r"(?m)^compress/lossy_quality=([\d.]+)", text)
    if mode is None or q is None:
        return False
    return mode[1] == "0" or (mode[1] == "1" and round(float(q[1]) * 100) in QUALITIES)


def main() -> None:
    # 저장소에 .import가 있는 그림만: 없는 것은 PC마다 저절로 생기는 파일이라, 올리면 받을 때 겹쳐서 막힌다
    kept = subprocess.run(["git", "ls-files", "-z", "--", *DIRS], cwd=ROOT, capture_output=True, check=True)
    names = sorted(n[:-7] for n in kept.stdout.decode("utf-8").split("\0") if n.endswith(".png.import"))
    names = [n for n in names if not n.startswith("assets/ui/icon/")]  # 앱 아이콘은 내보낼 때 원본을 쓴다
    paths = [ROOT / n for n in names if (ROOT / n).exists() and ours(ROOT / n)]
    with ProcessPoolExecutor(max_workers=3) as pool:
        rows = list(pool.map(judge, paths, chunksize=4))
    for r in sorted(rows, key=lambda r: r[3] - r[2]):
        print("%-66s q%-3s %7d -> %7d  mean %.2f p99 %.1f" % r)
    lossy = [r for r in rows if r[1]]
    print("압축 %d장 / 무손실 %d장, %.1f MB -> %.1f MB" % (
        len(lossy), len(rows) - len(lossy), sum(r[2] for r in rows) / 1e6, sum(r[3] for r in rows) / 1e6))
    if "--write" in sys.argv:
        print("고친 .import:", sum(write(r[0], r[1]) for r in rows))


if __name__ == "__main__":
    main()
