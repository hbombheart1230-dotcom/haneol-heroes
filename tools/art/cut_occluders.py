"""배경 지도에 그려진 큰 소품을 앞 가림으로 (2026-12-03 초충도 시안 B → 12-04 네 전장).
그림을 따로 저장하지 않고 배경 지도 그 자리를 가림 틀(흑백, 지도의 1/4 크기)로 오려 그린다 — 배경과 같은 화소라 켜도 화면은 그대로,
영웅이 소품 밑동보다 위(뒤)에 있을 때만 영웅 위에 그려 가린다 (scripts/world/prop_occluders.gd, shaders/floor_grade.gdshader use_cut).
인자: 저장소 경로, 무대 id [구역 그림 이름(배경 파일 이름, 예: chochungdo_poppy)].
칸: CUTS에 손으로 고른 칸(지도 화소 x0 y0 x1 밑동y)이 있으면 그것, 없으면 그 지도의 막는 원(map_blockers / 구역 blockers)마다 자동
(밑동 = 원 가운데 + 0.35r, 폭 2.4r, 위끝은 가림 틀이 끊기는 곳까지, 키는 4r까지). 막는 원이 없는 지도는 칸 없음.
쓰는 것: assets/backgrounds/<지도>_occluder_mask.png(+.import), data/stages/occluders/<지도>.tres (uid는 있으면 그대로).
가림 정도: 바닥(크게 흐린 지도)과 다른 만큼 (먹·잎·나무·돌), 작은 구멍은 메우고 가장자리는 부드럽게."""
import hashlib, pathlib, random, re, sys
import numpy as np
from PIL import Image, ImageFilter

R = pathlib.Path(sys.argv[1])
SID = sys.argv[2]
MAP = sys.argv[3] if len(sys.argv) > 3 else SID
CUTS = {
    "chochungdo": {
        "cockscomb": (0, 0, 480, 740), "rock_tl": (480, 330, 720, 560), "eggplant": (1190, 0, 2048, 630),
        "rock_tr": (1760, 550, 2048, 830), "daylily": (0, 820, 520, 1390), "rock_l": (0, 1330, 290, 1600),
        "cucumber": (1530, 840, 2048, 1650), "rock_r": (1760, 1500, 2048, 1740), "watermelon": (0, 2080, 860, 2720),
        "poppy": (1400, 2050, 2048, 2850), "rock_br": (1590, 2620, 2048, 3072),
    },
}
HAND = {"gyeongbokgung_1433", "hansan_1592", "manchuria_395"}  # 결 있는 바닥 — occluder_seg/에서 만든 틀 (덮어쓰지 않음)
if MAP in HAND:
    sys.exit(f"{MAP}: tools/art/occluder_seg/ 로 만든다 (바닥 결이 있어 차이만으로는 바닥까지 잡힘)")
nums = lambda s: [float(x) for x in re.findall(r"-?\d+(?:\.\d+)?", s)]
stage = (R / f"data/stages/{SID}.tres").read_text(encoding="utf-8")
main = stage[stage.index("\n[resource]"):]
br = nums(re.search(r"^background_rect = Rect2\(([^)]*)\)", main, re.M).group(1))
if MAP == SID:
    m = re.search(r"^map_blockers = PackedVector3Array\(([^)]*)\)", main, re.M)
else:
    zone = next(b for b in re.split(r"\n\[", stage) if f'backgrounds/{MAP}.png"' in b)
    m = re.search(r"^blockers = PackedVector3Array\(([^)]*)\)", zone, re.M)
flat = nums(m.group(1)) if m else []
circles = [flat[i:i + 3] for i in range(0, len(flat), 3)]

src = Image.open(R / f"assets/backgrounds/{MAP}.png").convert("RGB")
W, H = src.size
sx, sy = W / br[2], H / br[3]
im = np.asarray(src).astype(np.float32)
ground = np.asarray(src.resize((128, 192)).filter(ImageFilter.MedianFilter(15)).resize((W, H), Image.BILINEAR)).astype(np.float32)
diff = np.sqrt(((im - ground) ** 2).sum(2))
mask = Image.fromarray((np.clip((diff - 28.0) / 30.0, 0, 1) * 255).astype(np.uint8))
mask = mask.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.MinFilter(5)).filter(ImageFilter.GaussianBlur(2))
mk = np.asarray(mask).astype(np.float32) / 255.0

cuts = dict(CUTS.get(MAP, {}))
if not cuts:
    for i, (x, y, r) in enumerate(circles):
        cx, cy, rp = (x - br[0]) * sx, (y - br[1]) * sy, r * sx
        base = min(H, int(cy + 0.35 * rp))
        x0, x1 = max(0, int(cx - 1.2 * rp)), min(W, int(cx + 1.2 * rp))
        top, empty = base, 0
        while top > max(0, base - 4 * rp):  # 위로 올라가며 가림 틀이 30px 넘게 비면 끝
            top -= 1
            empty = empty + 1 if mk[top, x0:x1].mean() < 0.06 else 0
            if empty > 30:
                top += 30
                break
        if base - top > 0.6 * rp:
            cuts[f"c{i}"] = (x0, top, x1, base)
keep = Image.new("L", (W, H), 0)
rows = []
for name, (x0, y0, x1, base) in cuts.items():
    keep.paste(mask.crop((x0, y0, x1, base)), (x0, y0))
    rows.append(f"{br[0] + x0 / sx:.0f}, {br[1] + y0 / sy:.0f}, {br[0] + x1 / sx:.0f}, {br[1] + base / sy:.0f}")
print(MAP, len(rows), "칸")
if not rows:
    sys.exit(0)
out = R / f"assets/backgrounds/{MAP}_occluder_mask.png"
keep.resize((W // 4, H // 4), Image.LANCZOS).save(out, optimize=True)
rnd = random.Random(MAP)
uid = lambda: "uid://" + rnd.choice("abcdefghijklmnopqrstuvwxy") + "".join(rnd.choice("abcdefghijklmnopqrstuvwxy012345678") for _ in range(12))
imp = out.with_name(out.name + ".import")
res = f"res://assets/backgrounds/{out.name}"
if imp.exists():
    mu = re.search(r'uid="([^"]*)"', imp.read_text(encoding="utf-8")).group(1)
else:
    mu = uid()
    tpl = (R / "assets/backgrounds/chochungdo_occluder_mask.png.import").read_text(encoding="utf-8")
    old_uid = re.search(r'uid="([^"]*)"', tpl).group(1)
    old_md5 = re.search(r"chochungdo_occluder_mask\.png-([0-9a-f]+)", tpl).group(1)
    tpl = tpl.replace(old_uid, mu).replace(f"chochungdo_occluder_mask.png-{old_md5}", f"{out.name}-{hashlib.md5(res.encode()).hexdigest()}")
    imp.write_text(tpl.replace("res://assets/backgrounds/chochungdo_occluder_mask.png", res), encoding="utf-8", newline="\n")
data = R / f"data/stages/occluders/{MAP}.tres"
data.write_text(f'''[gd_resource type="Resource" script_class="PropOccluderData" format=3]

[ext_resource type="Script" path="res://scripts/data/prop_occluder_data.gd" id="1_data"]
[ext_resource type="Texture2D" uid="{mu}" path="{res}" id="2_mask"]

[resource]
script = ExtResource("1_data")
mask = ExtResource("2_mask")
boxes = PackedVector4Array({", ".join(rows)})
''', encoding="utf-8", newline="\n")
print(out.name, out.stat().st_size // 1024, "KB →", data.name)
