"""경복궁·한산·만주 앞 가림 틀 만들기 (2026-12-04, 1장 네 전장): 픽셀 분류(랜덤 숲: 색·결·가장자리) + 분류가 안 되는 것은
손으로 그린 다각형(cfg_g/h/m.py — 돌 표지·대포·장대 등). 순서: python seg2.py → python build.py <id> cfg_g|cfg_h|cfg_m → python write_out.py.
결과: assets/backgrounds/<id>_occluder_mask.png, data/stages/occluders/<id>.tres boxes. 초충도는 ../cut_occluders.py (종이 바탕이라 차이만으로 됨).
쓰는 것: numpy, scipy, Pillow, scikit-learn."""
import re, pathlib
import numpy as np
from PIL import Image, ImageDraw
R = pathlib.Path(__file__).resolve().parents[3]  # 저장소 뿌리
OUT = R / "build/occluder_seg"  # 중간 파일 (깃 밖)
OUT.mkdir(parents=True, exist_ok=True)
IDS = ["gyeongbokgung_1433", "hansan_1592", "manchuria_395"]
nums = lambda s: [float(x) for x in re.findall(r"-?\d+(?:\.\d+)?", s)]
def load(sid):
    st = (R / f"data/stages/{sid}.tres").read_text(encoding="utf-8")
    main = st[st.index("\n[resource]"):]
    br = nums(re.search(r"^background_rect = Rect2\(([^)]*)\)", main, re.M).group(1))
    fl = nums(re.search(r"^map_blockers = PackedVector3Array\(([^)]*)\)", main, re.M).group(1))
    oc = (R / f"data/stages/occluders/{sid}.tres").read_text(encoding="utf-8")
    bf = nums(re.search(r"^boxes = PackedVector4Array\(([^)]*)\)", oc, re.M).group(1))
    img = Image.open(R / f"assets/backgrounds/{sid}.png").convert("RGB")
    W, H = img.size; sx, sy = W / br[2], H / br[3]
    circ = [((fl[i]-br[0])*sx, (fl[i+1]-br[1])*sy, fl[i+2]*sx) for i in range(0, len(fl), 3)]
    boxes = [((bf[i]-br[0])*sx, (bf[i+1]-br[1])*sy, (bf[i+2]-br[0])*sx, (bf[i+3]-br[1])*sy) for i in range(0, len(bf), 4)]
    return img, br, circ, boxes, sx, sy
def overlay(img, mask, boxes, circ=(), scale=None, crop=None):
    im = np.asarray(img).astype(np.float32)
    m = np.asarray(mask.resize(img.size, Image.BILINEAR)).astype(np.float32)[..., None] / 255
    out = im * (1 - 0.55*m) + np.array([255, 0, 255]) * 0.55 * m
    o = Image.fromarray(out.clip(0, 255).astype(np.uint8)); d = ImageDraw.Draw(o)
    for i, b in enumerate(boxes):
        d.rectangle(b, outline=(0, 255, 0), width=4); d.text((b[0]+6, b[1]+6), str(i), fill=(255, 255, 0))
    for (x, y, r) in circ:
        d.ellipse((x-r, y-r, x+r, y+r), outline=(0, 200, 255), width=3)
    if crop: o = o.crop(crop)
    if scale: o = o.resize((int(o.width*scale), int(o.height*scale)), Image.LANCZOS)
    return o
def walk_poly(sid, br, sx, sy):
    st = (R / f"data/stages/{sid}.tres").read_text(encoding="utf-8")
    main = st[st.index("\n[resource]"):]
    v = nums(re.search(r"^walk_area = PackedVector2Array\(([^)]*)\)", main, re.M).group(1))
    return [((v[i]-br[0])*sx, (v[i+1]-br[1])*sy) for i in range(0, len(v), 2)]
