"""전장 자료(data/stages)에서 적장 사냥 바닥 자료(data/runs/hunt_floors)를 옮겨 적는다. python tools/art/hunt_floors.py (저장소 뿌리에서)
같은 값인지는 tests/test_hunt_floor.gd가 본다: 전장의 바닥 값을 바꾸면 다시 돌린다."""
import re, os
from PIL import Image

TILE = {"hansan_1592": "hansan", "manchuria_395": "manchuria", "gyeongbokgung_1433": "palace", "tsushima_1419": "tsushima",
        "chochungdo": "chochungdo", "chochungdo2_garden": "ojukheon", "four_garrisons_1443": "garrisons", "mukpodo_garden": "mukpodo",
        "myeongnyang_1597": "myeongnyang", "noryang_1598": "noryang", "silla_relief_400": "silla", "yodong_402": "yodong"}
SAME = ["floor_value", "floor_saturation", "floor_base", "floor_stain", "floor_kind", "vignette", "vignette_bleed", "vignette_reach",
        "telegraph_fill_mult", "telegraph_line_mult"]
PATHS = {"look": "look", "enemy_clarity": "clarity", "step_fx": "step_fx"}

os.makedirs("data/runs/hunt_floors", exist_ok=True)
for stage, name in TILE.items():
    text = open(f"data/stages/{stage}.tres", encoding="utf-8").read()
    ext = {m[2]: m[1] for m in re.finditer(r'\[ext_resource [^\]]*path="([^"]+)"[^\]]*id="([^"]+)"', text)}
    own = dict(re.findall(r"^(\w+) = (.*)$", text[text.index("[resource]"):], re.M))
    width = float(re.findall(r"[-\d.]+", own["background_rect"].replace("Rect2", ""))[2])
    side = Image.open(f"assets/textures/floor/{name}.png").width
    rows = [f'tile = "res://assets/textures/floor/{name}.png"', f"px = {side * width / 2048.0:.1f}"]
    for key, to in PATHS.items():
        if key in own:
            rows.append(f'{to} = "{ext[re.search(chr(34) + "(.*?)" + chr(34), own[key])[1]]}"')
    rows += [f"{k} = {own[k]}" for k in SAME if k in own]
    with open(f"data/runs/hunt_floors/{stage}.tres", "w", encoding="utf-8", newline="\n") as f:
        f.write('[gd_resource type="Resource" script_class="HuntFloorData" format=3]\n\n'
                '[ext_resource type="Script" path="res://scripts/data/hunt_floor_data.gd" id="1"]\n\n[resource]\nscript = ExtResource("1")\n'
                + "\n".join(rows) + "\n")
