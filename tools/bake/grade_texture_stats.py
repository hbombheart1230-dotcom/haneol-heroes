"""굽기 모양 맞추기 (2026-12-01 밤샘 6번): .glb 안 색 텍스처를 꺼내 지금 색과 전장 굽기 모양(grade.json의 recolor) 뒤 색을 잰다.
Godot 없이 (메모리가 모자랄 때) 모델끼리 밝기·채도·빨강 몫이 얼마나 다른지 본다. 빛은 셈에 없음 (텍스처만).

쓰기: python -I tools/bake/grade_texture_stats.py <grade.json> <out_dir> <model.glb> ...
결과: <out_dir>/texture_stats.md (표), <out_dir>/<이름>_tex_now.png · _tex_grade.png (줄인 텍스처)
"""
import io
import json
import struct
import sys

import numpy as np
from PIL import Image


def glb_images(path):
    with open(path, "rb") as f:
        data = f.read()
    _magic, _ver, _len = struct.unpack_from("<III", data, 0)
    off = 12
    js, binc = None, None
    while off < len(data):
        clen, ctype = struct.unpack_from("<II", data, off)
        chunk = data[off + 8: off + 8 + clen]
        if ctype == 0x4E4F534A:
            js = json.loads(chunk)
        elif ctype == 0x004E4942:
            binc = chunk
        off += 8 + clen
    out = []
    mats = js.get("materials", [])
    base_tex = {m.get("pbrMetallicRoughness", {}).get("baseColorTexture", {}).get("index") for m in mats}
    for ti, tex in enumerate(js.get("textures", [])):
        if ti not in base_tex:
            continue
        img = js["images"][tex["source"]]
        bv = js["bufferViews"][img["bufferView"]]
        raw = binc[bv.get("byteOffset", 0): bv.get("byteOffset", 0) + bv["byteLength"]]
        out.append(Image.open(io.BytesIO(raw)).convert("RGBA"))
    return out


def hexc(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)])


def grade(rgb, cfg):
    stops = [hexc(s) for s in cfg["stops"]]
    l = rgb @ np.array([0.299, 0.587, 0.114])
    red = np.clip((rgb[:, 0] - np.maximum(rgb[:, 1], rgb[:, 2])) * 3.0, 0, 1)
    mute = cfg.get("red_mute", 0.0) * red
    tgt = np.stack([l * 1.08, l * 0.9, l * 0.74], 1)
    rgb = rgb + (tgt - rgb) * mute[:, None]
    lc = np.clip((l - 0.5) * cfg.get("contrast", 1.25) + 0.5, 0, 1)
    ramp = np.empty_like(rgb)
    for lo, hi, a, b in [(0, 0.33, 0, 1), (0.33, 0.66, 1, 2), (0.66, 1.01, 2, 3)]:
        m = (lc >= lo) & (lc < hi)
        k = ((lc[m] - lo) / (hi - lo))[:, None]
        ramp[m] = stops[a] + (stops[b] - stops[a]) * k
    mix = cfg.get("mix", 0.85)
    return rgb + (ramp - rgb) * mix


def stats(rgb):
    mx, mn = rgb.max(1), rgb.min(1)
    v = mx
    s = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0)
    red = ((rgb[:, 0] - np.maximum(rgb[:, 1], rgb[:, 2])) > 0.12) & (s > 0.35)
    return {"value": v.mean(), "contrast": v.std(), "sat": s.mean(), "red": red.mean()}


def main():
    cfg = json.load(open(sys.argv[1], encoding="utf-8"))["recolor"]
    out = sys.argv[2]
    rows = []
    for path in sys.argv[3:]:
        name = path.replace("\\", "/").split("/")[-1].rsplit(".", 1)[0]
        imgs = glb_images(path)
        if not imgs:
            rows.append((name, None, None))
            continue
        im = imgs[0]
        im.thumbnail((512, 512))
        a = np.asarray(im).astype(np.float32) / 255.0
        mask = a[..., 3].reshape(-1) > 0.5
        rgb = a[..., :3].reshape(-1, 3)
        rgb_m = rgb[mask]
        g = grade(rgb_m, cfg)
        rows.append((name, stats(rgb_m), stats(g)))
        full = rgb.copy()
        full[mask] = g
        Image.fromarray((np.clip(full.reshape(a.shape[0], a.shape[1], 3), 0, 1) * 255).astype(np.uint8)).save(f"{out}/{name}_tex_grade.png")
        im.convert("RGB").save(f"{out}/{name}_tex_now.png")
    lines = ["| 모델 | 밝기 지금 → 뒤 | 대비(밝기 흩어짐) | 채도 | 빨강 몫 |", "|---|---|---|---|---|"]
    for name, a, b in rows:
        if a is None:
            lines.append(f"| {name} | 텍스처 없음 | | | |")
            continue
        lines.append(f"| {name} | {a['value']:.2f} → {b['value']:.2f} | {a['contrast']:.2f} → {b['contrast']:.2f} | "
                     f"{a['sat']:.2f} → {b['sat']:.2f} | {a['red'] * 100:.0f}% → {b['red'] * 100:.0f}% |")
    vals = [r[1]["value"] for r in rows if r[1]]
    gvals = [r[2]["value"] for r in rows if r[2]]
    sats = [r[1]["sat"] for r in rows if r[1]]
    gsats = [r[2]["sat"] for r in rows if r[2]]
    lines.append("")
    lines.append(f"모델끼리 밝기 차이(최대-최소): {max(vals) - min(vals):.2f} → {max(gvals) - min(gvals):.2f}, "
                 f"채도 차이: {max(sats) - min(sats):.2f} → {max(gsats) - min(gsats):.2f}")
    open(f"{out}/texture_stats.md", "w", encoding="utf-8").write("\n".join(lines) + "\n")
    print("\n".join(lines))


main()
