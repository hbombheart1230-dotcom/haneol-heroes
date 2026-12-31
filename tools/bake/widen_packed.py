"""담은 시트에서 넘어짐·날아감·죽음 칸만 큰 칸으로 바꾼다 (12-31: 칸이 작아 누운 몸이 반듯하게 잘리던 것). 다른 동작의 PNG·자리는 건드리지 않는다.
widen_cells.py는 시트 전체가 격자일 때만 쓴다. 이미 담은 시트는 이 길로:

  python tools/bake/widen_packed.py jobs <시트>...    잘린 동작만 담은 tools/bake/jobs/<시트>_wide.json (+MORE px 칸, 그림 밀도 같음)
  godot --path . -s res://tools/bake/bake_sprites.gd -- --only=<시트>_wide
  python tools/bake/widen_packed.py finish <시트>...  구운 뒤 색 맞춤(.toned·.exposed)을 똑같이 → 옛 칸 자리와 견줌 → 꼭 필요한 크기로 오림
  godot --headless --path . -s res://tools/bake/pack_anims.gd -- <시트>...   그 동작만 담아 .tres의 그 칸만 바꿈
"""
import ast
import io
import json
import math
import os
import re
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
import exposure_sheet  # noqa: E402
import tone_sheet  # noqa: E402

KEYS = ["down", "fly", "death"]
ALL = {"cc_tadpole", "cc2_hopper_a"}  # 공격·쉬기까지 잘려 보여 모든 동작을 보는 시트 (12-31)
DIRS = 8
TOUCH = 12  # 칸 끝 줄에 몸이 이만큼 닿으면 잘린 것 (tests/test_sheet_cells.gd와 같은 값)
MORE = int(os.environ.get("MORE", "224"))  # 칸을 이만큼 키워 굽고 (먹선 흔들림 자리 = 절반), 끝에 필요한 만큼만 남긴다
SPR = "assets/sprites/%s/%s"


def sheet(name):
    """{동작: (칸 크기, 프레임 수, 칸 자리 목록)}"""
    t = io.open(SPR % (name, name) + ".tres", encoding="utf-8").read()
    line = lambda k: re.search(r"^%s = (.*)$" % k, t, re.M).group(1)
    ints = lambda s: [int(v) for v in re.findall(r"-?\d+", s.split("(", 1)[1])]
    keys = re.findall(r'"([^"]+)"', line("anim_names"))
    regs = [[int(v) for v in g.split(",")] for g in re.findall(r"PackedInt32Array\(([^)]*)\)", line("packed_regions"))]
    return {k: (c, n, r) for k, c, n, r in zip(keys, ints(line("cell_sizes")), ints(line("frame_counts")), regs)}


def grid(name, key):
    """담은 동작을 격자로 되살린다."""
    cell, n, reg = sheet(name)[key]
    src = Image.open(SPR % (name, key) + ".png").convert("RGBA")
    out = Image.new("RGBA", (cell * n, cell * DIRS))
    for k in range(DIRS * n):
        x, y, w, h, ox, oy = reg[k * 6:k * 6 + 6]
        out.paste(src.crop((x, y, x + w, y + h)), (k % n * cell + ox, k // n * cell + oy))
    return out, cell, n


def cells(img, cell):
    a = np.asarray(img)
    for d in range(a.shape[0] // cell):
        for f in range(a.shape[1] // cell):
            yield a[d * cell:(d + 1) * cell, f * cell:(f + 1) * cell]


def cut(img, cell):
    """칸 끝 줄에 몸이 TOUCH 이상 닿은 칸 수."""
    return sum(1 for c in cells(img, cell)
               if max(int((e[..., 3] >= 128).sum()) for e in (c[0], c[-1], c[:, 0], c[:, -1])) >= TOUCH)


def jobs(names):
    for name in names:
        keys = [k for k in (sheet(name) if name in ALL else KEYS) if k in sheet(name) and cut(*grid(name, k)[:2])]
        job = json.load(io.open("tools/bake/jobs/%s.json" % name, encoding="utf-8"))
        base = job["frame"]
        anims = []
        for a in job["anims"]:
            if a["key"] in keys:
                assert a.get("frame", base) == sheet(name)[a["key"]][0], (name, a["key"], "작업과 시트의 칸이 다름")
                anims.append(dict(a, frame=sheet(name)[a["key"]][0] + MORE))
        assert len(anims) == len(keys), (name, keys)
        if keys:
            job["ink"] = dict(job.get("ink", {}), origin=MORE / 2)
        job.update(name=name + "_wide", anims=anims)
        io.open("tools/bake/jobs/%s_wide.json" % name, "w", encoding="utf-8", newline="\n").write(json.dumps(job, ensure_ascii=False, indent=2) + "\n")
        print(name, keys)


def recolours(name, img):
    """구운 뒤 색 맞춤 후보 (표시 파일 값): 그 뒤 다시 구워 표시만 남은 시트가 있어(북방 졸병 12-16) 옛 칸과 견줘 고른다."""
    exposed = SPR % (name, ".exposed")
    out = {"그대로": img, "tone": tone_sheet.tone_image(img)}
    if os.path.exists(exposed):
        g = json.load(open(exposed))["gamma"]
        for k in list(out):
            a = np.asarray(out[k]).astype(np.float64) / 255.0
            a[..., :3] = exposure_sheet._apply(a[..., :3], g)
            out[k + "+expose"] = Image.fromarray(np.round(a * 255.0).astype(np.uint8), "RGBA")
    return out


def compare(old, cell, new):
    """옛 칸 자리에서: (색 차이 평균, 어긋난 몸 %, 가장 나쁜 칸의 색 차이, 가장 나쁜 칸의 어긋남 %)."""
    off, res = MORE // 2, []
    for o, w in zip(cells(old, cell), cells(new, cell + MORE)):
        c = w[off:off + cell, off:off + cell]
        both = (o[..., 3] >= 128) & (c[..., 3] >= 128)
        diff = np.abs(o[..., :3].astype(int) - c[..., :3].astype(int)).mean(axis=-1)[both]
        res.append((diff.mean(), 100.0 * ((o[..., 3] >= 128) ^ (c[..., 3] >= 128)).sum() / max(1, both.sum())))
    r = np.array(res)
    return tuple(r.mean(axis=0)) + tuple(r.max(axis=0))


def finish(names):
    for name in names:
        os.makedirs(SPR % (name + "_cut", ""), exist_ok=True)
        for a in json.load(io.open("tools/bake/jobs/%s_wide.json" % name, encoding="utf-8"))["anims"]:
            key = a["key"]
            old, cell, n = grid(name, key)
            wide = cell + MORE
            raw = Image.open(SPR % (name + "_wide", key) + ".png").convert("RGBA")
            assert raw.size == (wide * n, wide * DIRS), (name, key, raw.size)
            picks = recolours(name, raw)
            how = min(picks, key=lambda k: compare(old, cell, picks[k])[0])
            new, got = picks[how], compare(old, cell, picks[how])
            if not (got[2] <= 3 and got[3] <= 1.5):  # 옛 그림과 다르면 담지 않는다 (색 맞춤·모델·그림 들여오기 설정이 그때와 다름)
                sys.exit("%s %s 옛 그림과 다름: 색 맞춤 %s, 색 차이 %.2f (나쁜 칸 %.2f), 어긋난 몸 %.2f%% (%.2f%%)" % (name, key, how, got[0], got[2], got[1], got[3]))
            half, reach = wide / 2, 0
            for w in cells(new, wide):
                ys, xs = np.nonzero(w[..., 3])
                reach = max(reach, half - xs.min(), xs.max() + 1 - half, half - ys.min(), ys.max() + 1 - half)
            size = min(wide, max(cell, int(math.ceil((2 * reach + 4) / 16.0)) * 16))
            o2 = (wide - size) // 2
            out = Image.new("RGBA", (size * n, size * DIRS))
            for k, w in enumerate(cells(new, wide)):
                out.paste(Image.fromarray(w[o2:o2 + size, o2:o2 + size]), (k % n * size, k // n * size))
            if cut(out, size):
                sys.exit("%s %s 큰 칸에서도 몸이 잘림: MORE를 키워 다시 굽기" % (name, key))
            out.save(SPR % (name + "_cut", key) + ".png")
            print("%s %s 칸 %d → %d, 잘린 칸 %d → %d, 색 맞춤 %s, 옛 칸 자리와 색 차이 %.2f (나쁜 칸 %.2f), 어긋난 몸 %.2f%% (%.2f%%)" % (
                name, key, cell, size, cut(old, cell), cut(out, size), how, got[0], got[2], got[1], got[3]))


if __name__ == "__main__":
    {"jobs": jobs, "finish": finish}[sys.argv[1]](sys.argv[2:])
