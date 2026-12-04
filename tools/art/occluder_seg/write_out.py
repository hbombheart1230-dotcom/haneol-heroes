import json, re, shutil
from common import *
for sid in IDS:
    img, br, circ, boxes, sx, sy = load(sid)
    nb = json.load(open(OUT/f"boxes_{sid}.json"))["boxes"]
    vals = []
    for x0, y0, x1, yb in nb:
        vals += [round(br[0] + x0/sx), round(br[1] + y0/sy), round(br[0] + x1/sx), round(br[1] + yb/sy)]
    p = R/f"data/stages/occluders/{sid}.tres"
    t = p.read_text(encoding="utf-8")
    t2 = re.sub(r"^boxes = PackedVector4Array\([^)]*\)", "boxes = PackedVector4Array(" + ", ".join(str(v) for v in vals) + ")", t, flags=re.M)
    p.write_bytes(t2.encode("utf-8"))
    m = Image.open(OUT/f"mask_{sid}.png").convert("L"); assert m.size == (512, 768)
    m.save(R/f"assets/backgrounds/{sid}_occluder_mask.png", optimize=True)
    print(sid, len(nb), "boxes")
