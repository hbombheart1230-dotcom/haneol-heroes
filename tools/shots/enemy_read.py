"""enemy_read.gd가 찍은 A.png(다 보임)·B.png(몸만 숨김)·info.json → 몸 하나씩 수치 (markdown 표 + json).
usage: python -I enemy_read.py <out 폴더> [...]
몸 가리개 = A와 B가 다른 화소 (사각 안). 바닥 = 같은 자리의 B. ΔE = CIE76 (Lab), 채도 = Lab C*, 밝기 = L*.
실루엣 차이 = 같은 전장 졸병끼리 가리개(64×64로 맞춘 것)의 1 − IoU.
"""
import sys
import os
import json
import numpy as np
from scipy import ndimage
from PIL import Image

sys.stdout.reconfigure(encoding="utf-8")


def lab(rgb):
    c = rgb / 255.0
    c = np.where(c > 0.04045, ((c + 0.055) / 1.055) ** 2.4, c / 12.92)
    m = np.array([[0.4124, 0.3576, 0.1805], [0.2126, 0.7152, 0.0722], [0.0193, 0.1192, 0.9505]])
    xyz = c @ m.T / np.array([0.95047, 1.0, 1.08883])
    f = np.where(xyz > 0.008856, np.cbrt(xyz), 7.787 * xyz + 16 / 116)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)


SEAL_LAB = None


def measure(folder):
    global SEAL_LAB
    if SEAL_LAB is None:
        SEAL_LAB = lab(np.array([[0.72 * 255, 0.13 * 255, 0.10 * 255]]))[0]
    info = json.load(open(os.path.join(folder, "info.json"), encoding="utf-8"))
    a = np.asarray(Image.open(os.path.join(folder, "A.png")).convert("RGB")).astype(np.float64)
    la = lab(a)
    rows = []
    union = np.zeros(a.shape[:2], bool)
    for i, act in enumerate(info["actors"]):
        bp = os.path.join(folder, "B%d.png" % i)
        if not os.path.exists(bp):
            continue
        b = np.asarray(Image.open(bp).convert("RGB")).astype(np.float64)
        m = np.abs(a - b).max(-1) > 12  # 이 몸만 숨긴 것과 다른 화소 = 이 몸
        k = a.shape[0] / float(info.get("vp_h", 1280))  # 창이 화면보다 크면 줄어 찍힌다 (720×1280 → 720×1055 등)
        cx, cy = act["center"][0] * k, act["center"][1] * k  # 발밑 둘레 상자만 (화면 글자·시계 바뀜 빼기)
        box = np.zeros_like(m)
        box[max(int(cy - 380 * k), 0):int(cy + 120 * k), max(int(cx - 200 * k), 0):int(cx + 200 * k)] = True
        m &= box
        # 가장 큰 덩어리만 (다른 적 테두리는 셰이더 TIME으로 일렁여 멈춰도 조금씩 바뀐다 — 떨어진 조각 빼기)
        lab_, nlab = ndimage.label(ndimage.binary_closing(m, iterations=2))
        if nlab > 1:
            sizes = ndimage.sum(m, lab_, range(1, nlab + 1))
            m &= lab_ == (int(np.argmax(sizes)) + 1)
        n = int(m.sum())
        if n < 20:
            rows.append({**act, "px": n})
            continue
        union |= m
        ys, xs = np.nonzero(m)
        lb = lab(b[m])
        body = la[m]
        de = np.sqrt(((body - lb) ** 2).sum(-1))
        chroma = np.sqrt(body[:, 1] ** 2 + body[:, 2] ** 2)
        crop = m[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        # 선명도: 몸 안(가장자리 2px 뺌) 밝기 L* 이웃 차이 평균 — 흐린(늘린·압축된) 그림은 작다
        Lf = la[..., 0]
        gx = np.abs(np.diff(Lf, axis=1))[:-1, :]
        gy = np.abs(np.diff(Lf, axis=0))[:, :-1]
        inner = m.copy()
        for _ in range(2):
            inner[1:, :] &= inner[:-1, :]; inner[:-1, :] &= inner[1:, :]; inner[:, 1:] &= inner[:, :-1]; inner[:, :-1] &= inner[:, 1:]
        inn = inner[:-1, :-1]
        sharp = float(np.mean(gx[inn] + gy[inn])) if inn.any() else 0.0
        sil = np.asarray(Image.fromarray(crop.astype(np.uint8) * 255).resize((64, 64))) > 127
        rows.append({**act, "px": n, "h_px": int(ys.max() - ys.min() + 1), "w_px": int(xs.max() - xs.min() + 1),
                     "dE": float(np.mean(de)), "dE_p90": float(np.percentile(de, 90)),
                     "L": float(np.mean(body[:, 0])), "L_floor": float(np.mean(lb[:, 0])),
                     "L_span": float(np.percentile(body[:, 0], 90) - np.percentile(body[:, 0], 10)),
                     "C": float(np.mean(chroma)), "C_floor": float(np.mean(np.sqrt(lb[:, 1] ** 2 + lb[:, 2] ** 2))), "sharp": sharp,
                     # 예고 빨강(Ink.SEAL)과 몸 색 거리: 평균·가장 가까운 1할 (클수록 몸이 예고와 안 헷갈림)
                     "dE_seal": float(np.mean(np.sqrt(((body - SEAL_LAB) ** 2).sum(-1)))),
                     "dE_seal_p10": float(np.percentile(np.sqrt(((body - SEAL_LAB) ** 2).sum(-1)), 10)),
                     # 예고 빨강(인주 Ink.SEAL, Lab 색상각 약 40°)과 헷갈릴 몸 화소: 색상각 20~55°·채도 C* 25 넘음
                     "red_pct": float(np.mean((np.degrees(np.arctan2(body[:, 2], body[:, 1])) % 360 >= 20)
                                              & (np.degrees(np.arctan2(body[:, 2], body[:, 1])) % 360 <= 55) & (chroma > 25)) * 100),
                     "_sil": sil})
    grunts = [r for r in rows if r.get("tier") == "grunt" and "_sil" in r]
    pairs = []
    for i in range(len(grunts)):
        for j in range(i + 1, len(grunts)):
            s1, s2 = grunts[i]["_sil"], grunts[j]["_sil"]
            pairs.append(1.0 - (s1 & s2).sum() / max((s1 | s2).sum(), 1))
    for r in rows:
        r.pop("_sil", None)
    ov = a.astype(np.uint8).copy()
    ov[union] = (ov[union] * 0.4 + np.array([0, 255, 0]) * 0.6).astype(np.uint8)
    Image.fromarray(ov).save(os.path.join(folder, "debug_mask.png"))
    return info, rows, (float(np.mean(pairs)) if pairs else None)


def table(results):
    out = ["| 전장 | 판 | 급 | id | 화면 키 px | 몸 px | ΔE 평균 | ΔE p90 | 밝기 L* (바닥) | 몸 안 명암 폭 | 채도 C* (바닥) | 선명도 | 빨강 비슷 % | 시트 (칸 px·화면 배율) | 서기·달리기·치기 장수 |",
           "|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
    for info, rows, sil in results:
        for r in rows:
            sh = r.get("sheet", {})
            cnt = sh.get("counts", {})
            anims = "·".join(str(cnt.get(k, "-")) for k in ("idle", "run", "attack")) if cnt else ("3D 실시간" if r["tier"] == "hero" else "-")
            sheet = "%s·×%.2f" % (sh.get("frame_size", sh.get("tex_px", ["-"])[0]), sh.get("screen_scale", 0)) if sh else "-"
            if sh.get("live3d"):
                sheet += " (3D)"
            if "dE" not in r:
                out.append("| %s | %s | %s | %s | - | %d | - | - | - | - | - | - | - | %s | %s |" % (
                    info["stage"], info["variant"], r["tier"], r["id"], r["px"], sheet, anims))
                continue
            out.append("| %s | %s | %s | %s | %d | %d | %.1f | %.1f | %.0f (%.0f) | %.0f | %.1f (%.1f) | %.1f | %.1f | %s | %s |" % (
                info["stage"], info["variant"], r["tier"], r["id"], r["h_px"], r["px"], r["dE"], r["dE_p90"], r["L"],
                r["L_floor"], r["L_span"], r["C"], r["C_floor"], r["sharp"], r["red_pct"], sheet, anims))
        out.append("| %s | %s | 졸병끼리 실루엣 차이 | | | | | | | | | | | 1−IoU %s · 그리기 %.1f | |" % (
            info["stage"], info["variant"], "%.2f" % sil if sil is not None else "-", info["draws"]))
    return "\n".join(out)


if __name__ == "__main__":
    res = [measure(f) for f in sys.argv[1:]]
    print(table(res))
    for f, (info, rows, sil) in zip(sys.argv[1:], res):
        json.dump({"info": info, "rows": rows, "sil": sil}, open(os.path.join(f, "metrics.json"), "w", encoding="utf-8"),
                  ensure_ascii=False, indent=1)
