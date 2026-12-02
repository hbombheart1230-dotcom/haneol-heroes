"""코덱스 CLI 그림 생성(image_gen)으로 만든 붓·먹 그림을 전투 효과 텍스처로 다듬는다 (2026-12-02).

  python tools/vfx/codex_to_vfx.py <원본 폴더>
원본 폴더 안: <이름>/<이름>.png (build/codex_brush/out/, 부탁 글은 build/codex_brush/prompts/ — 저장소 밖, README 외부 자산 참고).
결과: assets/vfx/ 의 같은 이름·같은 크기 그림을 덮어쓴다 → 코드·데이터는 그대로, 그림만 바뀐다 (그리기 양 같음).

- 투명 가장자리 안개·색 물듦은 gpt_to_vfx와 같은 방법으로 지운다.
- 색은 무채색 밝은 회색 (make_neutral과 같은 0.55~1.0): 코드가 기술 색을 곱한다. 먹이 검게 나왔으면 밝기를 뒤집는다.
- brush_stroke는 빠짐: 코드가 곧은 선을 따라 그리는데 코덱스 베기 그림은 초승달이라 (곧은 획으로 다시 만들 것).
- 맞춤: "fit" = 비율 유지해 가운데 (고리·번짐: 바깥 가장자리가 그림 끝), "stretch" = 칸에 맞춰 늘임 (획·띠: 코드가 이 비율로 그린다).
"""
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from gpt_to_vfx import _clean  # noqa: E402  안개 깎기·색 물듦 제거·여백 자르기

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
DST = os.path.join(ROOT, "assets/vfx")
## 결과 이름: (원본 이름, 크기, 맞춤)
JOBS = {
    "brush_splat": ("splat", (256, 256), "fit"),
    # brush_ring: 코덱스 고리는 게임 크기에서 매끈한 원으로 읽혀 (그림 검사 12-02) 빼 둠 — 거친 엔소로 다시 그릴 것
    "ink_wash": ("wash", (128, 128), "fit"),
    "ink_wash_rect": ("wash_rect", (256, 64), "stretch"),
    "ink_streak": ("streak", (256, 32), "stretch"),
}
## InkPaint의 ink_* 그림은 순백 (bake_ink_ui와 같게: 흰 속심·번쩍임이 흰색까지 닿게) — 붓 결은 알파에 싣는다.
WHITE = {"ink_wash", "ink_wash_rect", "ink_streak"}
JOBS.update({
    "brush_crescent": ("crescent", (256, 136), "stretch"),
})


def neutral(img: Image.Image, white: bool = False) -> Image.Image:
    a = np.asarray(img.convert("RGBA")).astype(np.float32) / 255.0
    lum = a[..., :3] @ np.array([0.3, 0.59, 0.11], np.float32)
    solid = a[..., 3] > 0.5
    if solid.any() and lum[solid].mean() < 0.5:  # 검은 먹으로 나옴 → 진한 곳이 밝게
        lum = 1.0 - lum
    ref = lum[solid] if solid.any() else lum.ravel()
    lo, hi = np.percentile(ref, 2), np.percentile(ref, 98)
    lum = np.clip((lum - lo) / max(hi - lo, 1e-4), 0, 1)
    if white:  # 흰색 그대로, 결은 알파로 (옅은 곳 60%)
        one = np.ones_like(lum)
        return Image.fromarray((np.dstack([one, one, one, a[..., 3] * (0.6 + 0.4 * lum)]) * 255).astype(np.uint8), "RGBA")
    grey = 0.55 + 0.45 * lum
    return Image.fromarray((np.dstack([grey, grey, grey, a[..., 3]]) * 255).astype(np.uint8), "RGBA")


def fit(img: Image.Image, size: tuple, mode: str) -> Image.Image:
    if mode == "stretch":
        return img.resize(size, Image.LANCZOS)
    s = min(size[0] / img.width, size[1] / img.height) * 0.97  # 가장자리 한 줄은 비움 (판정 반지름 밖이 안 보이게)
    small = img.resize((max(round(img.width * s), 1), max(round(img.height * s), 1)), Image.LANCZOS)
    out = Image.new("RGBA", size)
    out.paste(small, ((size[0] - small.width) // 2, (size[1] - small.height) // 2))
    return out


def convert(src_dir: str, only: list) -> None:
    for out, (src, size, mode) in JOBS.items():
        if only and out not in only:
            continue
        path = os.path.join(src_dir, src, f"{src}.png")
        if not os.path.exists(path):
            print("skip (no source)", out)
            continue
        raw = np.asarray(Image.open(path).convert("RGBA")).astype(np.float32) / 255.0
        fit(neutral(_clean(raw), out in WHITE), size, mode).save(os.path.join(DST, f"{out}.png"), optimize=True)
        print("ok", out, size)


if __name__ == "__main__":
    convert(sys.argv[1], sys.argv[2:])
