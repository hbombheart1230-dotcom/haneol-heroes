"""쓰러짐·날아감·죽음 칸이 160px 가장자리에서 잘리던 것: 큰 칸으로 다시 구워(그림 밀도 같음) 꼭 필요한 크기로 오려 넣는다.
칸 크기는 동작마다 시트 높이로 읽힌다 (SpriteSheetSet.cell_size). .tres·.import는 그대로.

쓰기: python tools/bake/widen_cells.py jobs   → tools/bake/jobs/<이름>_wide.json (이름들을 bake_sprites.gd --only= 로 굽는다)
      python tools/bake/widen_cells.py crop   → 오려서 원래 시트 png에 덮어쓰고 임시 것을 지운다
"""
import io
import json
import math
import os
import shutil
import sys

from PIL import Image

NAMES = ["waegun_soldier", "waegun_gunner", "waegun_heavy", "waegun_elite", "biryeo_soldier", "biryeo_archer",
         "biryeo_heavy", "biryeo_elite", "jurchen_soldier", "jurchen_archer", "jurchen_heavy", "jurchen_elite"]
KEYS = ["down", "fly", "death"]
FRAME, DIRS = 160, 8
WIDE = int(os.environ.get("WIDE", "288"))  # 288로도 잘리면 WIDE=384로 한 번 더


def load(name):
    return json.load(io.open("tools/bake/jobs/%s.json" % name, encoding="utf-8"))


def boxes(png, cell):
    """칸마다 그림이 있는 상자 (옅은 번짐은 빼고)."""
    a = Image.open(png).convert("RGBA").getchannel("A").point(lambda v: 255 if v > 40 else 0)
    for d in range(DIRS):
        for f in range(a.width // cell):
            yield a.crop((f * cell, d * cell, (f + 1) * cell, (d + 1) * cell)).getbbox()


def clipped(png, cell):
    return sum(1 for b in boxes(png, cell) if b and (b[0] <= 0 or b[1] <= 0 or b[2] >= cell or b[3] >= cell))


def stop_if_packed(name):
    """빈 여백을 빼고 담은 시트(tools/art/pack_sheets.gd)는 격자가 아니다: 격자로 읽어 덮어쓰면 망가진다. 다시 구운 격자 시트에만 (굽기 → widen → pack)."""
    tres = "assets/sprites/%s/%s.tres" % (name, name)
    if os.path.exists(tres) and "packed_regions" in io.open(tres, encoding="utf-8").read():
        raise SystemExit("담은 시트라 멈춤: %s - 격자로 다시 구운 뒤 widen_cells, 그다음 pack_sheets" % name)


def targets(name):
    stop_if_packed(name)
    out = []
    for key in KEYS:
        png = "assets/sprites/%s/%s.png" % (name, key)
        if os.path.exists(png):
            cell = Image.open(png).height // DIRS
            if clipped(png, cell):
                out.append(key)
    return out


def jobs():
    made = []
    for name in NAMES:
        keys = targets(name)
        if not keys:
            continue
        job = load(name)
        assert job["frame"] == FRAME, name
        job["name"] = name + "_wide"
        job["frame"] = WIDE
        job["ortho_size"] = round(job["ortho_size"] * WIDE / FRAME, 4)
        job["anims"] = [a for a in job["anims"] if a["key"] in keys]
        assert [a["key"] for a in job["anims"]] and len(job["anims"]) == len(keys), (name, keys)
        io.open("tools/bake/jobs/%s.json" % job["name"], "w", encoding="utf-8", newline="\n").write(
            json.dumps(job, ensure_ascii=False, indent=2) + "\n")
        made.append(job["name"])
    print(" ".join(made))


def crop():
    for name in NAMES:
        tmp = name + "_wide"
        if not os.path.exists("tools/bake/jobs/%s.json" % tmp):
            continue
        stop_if_packed(name)
        for anim in load(tmp)["anims"]:
            key = anim["key"]
            src = "assets/sprites/%s/%s.png" % (tmp, key)
            half = WIDE / 2
            reach = max(max(half - b[0], b[2] - half, half - b[1], b[3] - half) for b in boxes(src, WIDE) if b)
            size = max(FRAME, int(math.ceil((2 * reach + 4) / 16.0)) * 16)
            size = min(size, WIDE)
            im = Image.open(src).convert("RGBA")
            frames = im.width // WIDE
            assert im.height == WIDE * DIRS and frames == anim["frames"], src
            out = Image.new("RGBA", (size * frames, size * DIRS))
            off = (WIDE - size) // 2
            for d in range(DIRS):
                for f in range(frames):
                    x, y = f * WIDE + off, d * WIDE + off
                    out.paste(im.crop((x, y, x + size, y + size)), (f * size, d * size))
            dst = "assets/sprites/%s/%s.png" % (name, key)
            out.save(dst)
            print(name, key, "cell", size, "still clipped", clipped(dst, size))
        os.remove("tools/bake/jobs/%s.json" % tmp)
        shutil.rmtree("assets/sprites/" + tmp)


if __name__ == "__main__":
    {"jobs": jobs, "crop": crop}[sys.argv[1]]()
