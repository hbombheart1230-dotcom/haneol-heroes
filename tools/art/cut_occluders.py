"""배경 지도에 그려진 큰 소품(맨드라미·가지·원추리·오이 시렁·수박·양귀비·바위)을 앞 가림으로 (2026-12-03, 가장자리·큰 소품 시안 B).
그림을 따로 저장하지 않고 (약 7MB) 배경 지도 그 자리를 가림 틀(흑백 512x768, 약 100KB)로 오려 그린다 — 배경과 같은 화소라 켜도 화면은 그대로,
영웅이 소품 밑동보다 위(뒤)에 있을 때만 영웅 위에 그려 가린다 (scripts/world/prop_occluders.gd, shaders/occluder_mask.gdshader).
인자: 저장소 경로, 무대 id. 아래 CUTS(지도 화소 x0 y0 x1 밑동y)로 assets/backgrounds/<id>_occluder_mask.png를 쓰고
StageTheme.occluders 줄(세계 좌표 왼·위·오른·밑동)을 찍는다. 밑동 아래(땅)는 가리지 않는다 — 뒤에 선 영웅과 겹칠 일이 없다.
가림 정도: 종이색(크게 흐린 배경)과 다른 만큼 (먹·잎·꽃), 작은 구멍은 메우고 가장자리는 부드럽게."""
import pathlib, sys
import numpy as np
from PIL import Image, ImageFilter

R = pathlib.Path(sys.argv[1])
SID = sys.argv[2]
CUTS = {  # 이름: (x0, y0, x1, 밑동 y) — 지도 화소 (chochungdo.png 2048x3072)
    "chochungdo": {
        "cockscomb": (0, 0, 480, 740),
        "rock_tl": (480, 330, 720, 560),
        "eggplant": (1190, 0, 2048, 630),
        "rock_tr": (1760, 550, 2048, 830),
        "daylily": (0, 820, 520, 1390),
        "rock_l": (0, 1330, 290, 1600),
        "cucumber": (1530, 840, 2048, 1650),
        "rock_r": (1760, 1500, 2048, 1740),
        "watermelon": (0, 2080, 860, 2720),
        "poppy": (1400, 2050, 2048, 2850),
        "rock_br": (1590, 2620, 2048, 3072),
    },
}[SID]
src = Image.open(R / f"assets/backgrounds/{SID}.png").convert("RGB")
W, H = src.size
im = np.asarray(src).astype(np.float32)
paper = np.asarray(src.resize((128, 192)).filter(ImageFilter.MedianFilter(15)).resize((W, H), Image.BILINEAR)).astype(np.float32)
diff = np.sqrt(((im - paper) ** 2).sum(2))
mask = Image.fromarray((np.clip((diff - 28.0) / 30.0, 0, 1) * 255).astype(np.uint8))
mask = mask.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.MinFilter(5)).filter(ImageFilter.GaussianBlur(2))
# 지도 → 세계: StageTheme.background_rect (Rect2(-933, -1400, 1867, 2800))
BR = (-933.0, -1400.0, 1867.0, 2800.0)
sx, sy = BR[2] / W, BR[3] / H
keep = Image.new("L", (W, H), 0)
rows = []
for name, (x0, y0, x1, base) in CUTS.items():
    keep.paste(mask.crop((x0, y0, x1, base)), (x0, y0))
    rows.append(f"{BR[0] + x0 * sx:.0f}, {BR[1] + y0 * sy:.0f}, {BR[0] + x1 * sx:.0f}, {BR[1] + base * sy:.0f}")
    print(f"{name}: 왼 위 오른 밑동 = {rows[-1]}")
out = R / f"assets/backgrounds/{SID}_occluder_mask.png"
keep.resize((W // 4, H // 4), Image.LANCZOS).save(out, optimize=True)
print(out.name, out.stat().st_size // 1024, "KB")
print("occluders = PackedVector4Array(" + ", ".join(rows) + ")")
