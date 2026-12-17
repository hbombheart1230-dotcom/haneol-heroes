"""효과 균형 판 수치·판 그림 (fx_balance_shot.gd 결과 폴더 → CSV + 영웅 판 + 대장 판 + 우리말 요약).
python tools/shots/fx_balance_metrics.py <out> [이름표 예: pre-brush]
칸마다 같은 장면 기술 없이 찍은 base와 낸 cast_m을 같은 차례 프레임끼리 빼서(채널 최대 차 > DIFF_T) 효과 픽셀을 가른다.
수치: 덮음 % (화면 대비 효과 픽셀, 정점), 대비 (효과 픽셀 밝기 − 바닥 밝기 평균, 0~100), 검정 % (효과 픽셀 중 밝기 < DARK),
길이 ms (덮음 > 정점의 ON_SHARE 첫 장 ~ 끝 장), 호출 + (정점 그리기 호출 − 기술 없을 때 가운데 값), 조각 (살아 있는 효과 조각 최대 — 효과 층 count + 입자 노드).
세 순간: 시작(처음 켜진 장)·정점(덮음 최대)·뒤(정점 + AFTER 장, 끝을 넘지 않음). 판 그림은 정점 (영웅은 몸 보인 cast_v).
"""
import csv
import re
import statistics as stats
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

DIFF_T = 24
DARK = 0.15
ON_PCT = 0.5
ON_SHARE = 0.2
AFTER = 10
EDGE_WARN = 30.0
FONT = "C:/Windows/Fonts/malgun.ttf"
SLOT_NAME = {"tap": "1번", "dash": "2번", "counter": "3번", "charge": "4번"}
HERO_NAME = {"yi_sun_sin": "순신", "gwanggaeto": "광개토", "sejong": "세종", "shin_saimdang": "사임당"}
COLS = ["cell", "kind", "who", "slot", "skill", "stage", "cover_pct", "edge_pct", "contrast", "dark_pct", "duration_ms",
        "draws_plus", "particles", "start_i", "peak_i", "after_i", "frames"]


def font(n):
    return ImageFont.truetype(FONT, n)


def load_pass(d: Path):
    rows = [l.split() for l in (d / "times.txt").read_text().splitlines() if l.strip()]
    return rows, [d / f"f_{i:03d}.png" for i in range(len(rows))]


def lum(a):
    return (0.2126 * a[..., 0] + 0.7152 * a[..., 1] + 0.0722 * a[..., 2]) / 255.0


def measure(cell_dir: Path):
    brows, bfiles = load_pass(cell_dir / "base")
    crows, cfiles = load_pass(cell_dir / "cast_m")
    n = min(len(bfiles), len(cfiles))
    covs, contr, dark, edge = [], [], [], []
    for i in range(n):
        b = np.asarray(Image.open(bfiles[i]).convert("RGB"), dtype=np.int16)
        c = np.asarray(Image.open(cfiles[i]).convert("RGB"), dtype=np.int16)
        m = np.abs(c - b).max(axis=2) > DIFF_T
        k = int(m.sum())
        covs.append(100.0 * k / m.size)
        bw = max(2, int(0.06 * min(m.shape)))  # 화면 가장자리 띠 (6%): 테두리·화면 물듦이면 여기도 켜진다
        band = np.concatenate([m[:bw].ravel(), m[-bw:].ravel(), m[:, :bw].ravel(), m[:, -bw:].ravel()])
        edge.append(100.0 * float(band.mean()))
        if k:
            lc, lb = lum(c)[m], lum(b)[m]
            contr.append(100.0 * float(np.abs(lc - lb).mean()))
            dark.append(100.0 * float((lc < DARK).mean()))
        else:
            contr.append(0.0)
            dark.append(0.0)
    top = max(covs) if covs else 0.0
    on = [i for i, v in enumerate(covs) if v > max(ON_PCT, ON_SHARE * top)]  # 길이: 정점의 ON_SHARE 넘게 켜진 동안 (옅게 남는 자국 빼고)
    peak = int(np.argmax(covs)) if covs else 0
    start = on[0] if on else 0
    last = on[-1] if on else 0
    after = min(peak + AFTER, max(last, peak))
    ms = [int(r[0]) for r in crows[:n]]
    dur = (ms[last] - ms[start] + 50) if on else 0
    base_draw = stats.median([int(r[1]) for r in brows[:n]]) if brows else 0
    draws = max(int(r[1]) for r in crows[:n]) - base_draw if crows else 0
    parts = max(int(r[2]) for r in crows[:n]) if crows else 0
    return {"cover_pct": round(covs[peak], 2) if covs else 0, "edge_pct": round(edge[peak], 1) if edge else 0, "contrast": round(contr[peak], 1) if contr else 0,
            "dark_pct": round(dark[peak], 1) if dark else 0, "duration_ms": dur, "draws_plus": int(draws),
            "particles": parts, "start_i": start, "peak_i": peak, "after_i": after, "frames": n}


def frame(cell_dir: Path, kind: str, i: int) -> Image.Image:  # 판 그림: 몸 보이는 cast_v (재기는 cast_m)
    p = cell_dir / ("cast_v" if kind == "hero" and (cell_dir / "cast_v").exists() else "cast_m") / f"f_{i:03d}.png"
    return Image.open(p).convert("RGB")


def caption(r) -> list:
    return [f"덮음 {r['cover_pct']:.1f}%  대비 {r['contrast']:.0f}  검정 {r['dark_pct']:.0f}%",
            f"{r['duration_ms']}ms  호출 +{r['draws_plus']}  조각 {r['particles']}"]


def hero_board(out: Path, hero: str, rows: list, tag: str, dest: Path):
    tw, th, cap = 220, 391, 48
    slots = ["tap", "dash", "counter", "charge"]
    W, H = 70 + 4 * (tw + 6), 50 + 4 * (th + cap + 6)
    img = Image.new("RGB", (W, H), (24, 22, 20))
    d = ImageDraw.Draw(img)
    d.text((10, 8), f"{HERO_NAME.get(hero, hero)} 효과 단계 판 ({tag}) — 정점 순간, 같은 바닥·적 여섯", font=font(22), fill="white")
    by = {(r["slot"], r["stage"]): r for r in rows}
    for si, s in enumerate(slots):
        y = 50 + si * (th + cap + 6)
        name = next((r["skill"] for r in rows if r["slot"] == s), s)
        d.text((6, y + th // 2 - 20), SLOT_NAME[s], font=font(20), fill="white")
        flat = name.replace(" ", "")
        for k, part in enumerate([flat[i:i + 3] for i in range(0, len(flat), 3)][:4]):  # 이름 전부, 세 글자씩 줄바꿈
            d.text((6, y + th // 2 + 6 + k * 18), part, font=font(14), fill=(220, 220, 220))
        for st in range(1, 5):
            r = by.get((s, str(st)))
            x = 70 + (st - 1) * (tw + 6)
            if si == 0:
                d.text((x + tw // 2 - 20, 30), f"{st}단계", font=font(16), fill="white")
            if not r:
                continue
            img.paste(frame(out / r["cell"], "hero", r["peak_i"]).resize((tw, th)), (x, y))
            for k, t in enumerate(caption(r)):
                d.text((x + 2, y + th + 2 + k * 22), t, font=font(14), fill=(235, 235, 235))
    img.save(dest)


KIND_NAME = {"elite": "정예", "mid": "중장", "boss": "대장"}
KIND_BASE = {"elite": 1, "mid": 2, "boss": 3}  # 보통 목표 단계 (어려움 +1, 사용자 12-17)
UNDER, OVER = 0.8, 1.5  # 같은 단계 영웅 가운데 값 대비 밑·위


def enemy_name(who: str) -> str:
    p = Path(__file__).resolve().parents[2] / "data" / "enemies" / f"{who}.tres"
    m = re.search(r'^display_name = "([^"]+)"', p.read_text(encoding="utf-8"), re.M) if p.exists() else None
    return m.group(1) if m else who


def judge(r, hero_med) -> str:
    bar = hero_med.get(r["stage"], {}).get("cover_pct", 0)
    if not bar:
        return ""
    return "밑" if r["cover_pct"] < UNDER * bar else ("위" if r["cover_pct"] > OVER * bar else "")


def enemy_board(out: Path, rows: list, hero_med: dict, tag: str, dest: Path, kinds: tuple):
    tw, th, cap = 160, 284, 44
    whos = sorted({(KIND_BASE[r["kind"]], r["who"]) for r in rows if r["kind"] in kinds})
    W = 230 + 10 * (tw + 4) + 30 + 260
    H = 84 + len(whos) * (th + cap + 10)
    img = Image.new("RGB", (W, H), (24, 22, 20))
    d = ImageDraw.Draw(img)
    names = "·".join(KIND_NAME[k] for k in kinds)
    d.text((10, 8), f"{names} 효과 판 ({tag}) — 왼쪽 = 보통, 오른쪽 = 어려움 (목표 = 정예 1·중장 2·대장 3단계, 어려움 +1)", font=font(24), fill="white")
    d.text((10, 42), f"덮음 글자색: 주황 = 같은 단계 영웅 가운데 값의 {UNDER}배 밑, 하늘 = {OVER}배 위, 흰 = 맞음", font=font(20), fill=(220, 220, 220))
    for bi, (base, w) in enumerate(whos):
        y = 84 + bi * (th + cap + 10)
        kind = next(r["kind"] for r in rows if r["who"] == w)
        d.text((6, y + th // 2 - 36), KIND_NAME[kind], font=font(19), fill=(240, 220, 160))
        nm = enemy_name(w)
        for k, part in enumerate([nm[i:i + 9] for i in range(0, len(nm), 9)][:3]):
            d.text((6, y + th // 2 - 8 + k * 24), part, font=font(19), fill="white")
        for gi in (0, 1):
            g = str(base + gi)
            mine = sorted([r for r in rows if r["who"] == w and r["stage"] == g], key=lambda r: r["slot"])
            for mi, r in enumerate(mine[:5]):
                x = 230 + (gi * 5 + mi) * (tw + 4) + (30 if gi else 0)
                img.paste(frame(out / r["cell"], "hero", r["peak_i"]).resize((tw, th)), (x, y))
                j = judge(r, hero_med)
                col = (255, 170, 80) if j == "밑" else ((130, 200, 255) if j == "위" else (235, 235, 235))
                d.text((x + 2, y + th + 2), r["skill"][:8], font=font(17), fill=(235, 235, 235))
                d.text((x + 2, y + th + 22), f"덮음 {r['cover_pct']:.1f}%", font=font(17), fill=col)
        x = 230 + 10 * (tw + 4) + 40
        for gi in (0, 1):
            g = str(base + gi)
            h = hero_med.get(g, {"cover_pct": 0, "contrast": 0, "duration_ms": 0})
            d.text((x, y + 30 + gi * 90), f"{'보통' if gi == 0 else '어려움'} 목표 {g}단계", font=font(19), fill=(240, 220, 160))
            d.text((x, y + 56 + gi * 90), f"영웅 덮음 {h['cover_pct']:.1f}%", font=font(19), fill="white")
    half = 84 + 6 * (th + cap + 10)  # 여섯 줄씩 반으로 (한 장이면 글자가 작아 못 읽음, Codex 12-17)
    img.crop((0, 0, W, min(half, H))).save(dest.with_name(dest.stem + "_1.png"))
    if H > half:
        img.crop((0, half, W, H)).save(dest.with_name(dest.stem + "_2.png"))
    img.save(dest)


def moments(out: Path, r, dest: Path):
    ims = [frame(out / r["cell"], r["kind"], i).resize((180, 320)) for i in (r["start_i"], r["peak_i"], r["after_i"])]
    s = Image.new("RGB", (3 * 184, 320), (0, 0, 0))
    for k, im in enumerate(ims):
        s.paste(im, (k * 184, 0))
    s.save(dest)


def median_of(rows, key):
    v = [r[key] for r in rows]
    return stats.median(v) if v else 0.0


def summary(rows, hero_med, tag) -> str:
    L = [f"# 효과 균형 판 요약 ({tag})", "", "기준: 같은 바닥(만주)·같은 적 여섯·폰 세로 카메라, 칸마다 기술 없는 판과 뺌. 덮음 = 정점 화면 대비 효과 픽셀.", ""]
    heroes = [r for r in rows if r["kind"] == "hero"]
    L.append("## 단계가 안 자라는 기술 (다음 단계 덮음·대비 둘 다 5% 미만 늘거나 줄어듦)")
    found = False
    for h in sorted({r["who"] for r in heroes}):
        for s in ("tap", "dash", "counter", "charge"):
            seq = sorted([r for r in heroes if r["who"] == h and r["slot"] == s], key=lambda r: r["stage"])
            for a, b in zip(seq, seq[1:]):
                if b["cover_pct"] < a["cover_pct"] * 1.05 and b["contrast"] < a["contrast"] * 1.05:
                    found = True
                    L.append(f"- {HERO_NAME.get(h, h)} {SLOT_NAME[s]} {b['skill']}: {a['stage']}→{b['stage']}단계 덮음 {a['cover_pct']:.1f}→{b['cover_pct']:.1f}%, 대비 {a['contrast']:.0f}→{b['contrast']:.0f}")
    if not found:
        L.append("- 없음")
    L += ["", f"## 덮음 수치 주의 (정점에 화면 가장자리 띠가 {EDGE_WARN:.0f}% 넘게 켜짐 — 화면 테두리·물듦을 효과로 셈, 덮음이 실제보다 큼)"]
    warn = [r for r in rows if r["edge_pct"] > EDGE_WARN and r["skill"] != "필살"]
    L += [f"- {HERO_NAME.get(r['who'], r['who'])} {r['stage']}{'단계' if r['kind'] == 'hero' else '등급'} {r['skill']}: 덮음 {r['cover_pct']:.1f}%, 가장자리 {r['edge_pct']:.0f}%" for r in warn] or ["- 없음"]
    L += ["", "## 다른 영웅보다 크게 위·아래 (같은 단계 네 기술 덮음 가운데 값이 네 영웅 가운데 값의 1.5배 초과 또는 0.67배 미만)"]
    found = False
    for st in "1234":
        per = {h: median_of([r for r in heroes if r["who"] == h and r["stage"] == st], "cover_pct") for h in {r["who"] for r in heroes}}
        if len(per) < 2:
            continue
        mid = stats.median(per.values())
        for h, v in sorted(per.items()):
            if mid > 0 and (v > 1.5 * mid or v < 0.67 * mid):
                found = True
                L.append(f"- {st}단계 {HERO_NAME.get(h, h)}: {v:.1f}% (네 영웅 가운데 {mid:.1f}%)")
    if not found:
        L.append("- 없음")
    L += ["", "## 대장 필살 (화면 전체 막·어둠이라 덮음 비교에서 뺌 — 덮음 90% 넘으면 화면 전체)"]
    pil = [r for r in rows if r["skill"] == "필살"]
    L += [f"- {enemy_name(r['who'])} {r['stage']}단계 목표: 덮음 {r['cover_pct']:.1f}%, 대비 {r['contrast']:.0f}, {r['duration_ms']}ms" for r in sorted(pil, key=lambda r: (r["who"], r["stage"]))] or ["- 없음"]
    L += ["", f"## 적 등급별 목표 단계 비교 (덮음 가운데 값 / 같은 단계 영웅 가운데 값, {UNDER}배 밑 = 밑, {OVER}배 위 = 위)"]
    L.append("| 등급 | 난이도 | 목표 단계 | 적 덮음 가운데 | 영웅 가운데 | 배율 | 판정 |")
    L.append("|---|---|---|---|---|---|---|")
    for k in ("elite", "mid", "boss"):
        for gi, dn in ((0, "보통"), (1, "어려움")):
            g = str(KIND_BASE[k] + gi)
            es = [r for r in rows if r["kind"] == k and r["stage"] == g and r["skill"] != "필살"]  # 필살은 화면 막이라 따로
            if not es:
                continue
            em, hm = median_of(es, "cover_pct"), hero_med.get(g, {}).get("cover_pct", 0)
            ratio = em / hm if hm else 0
            v = "밑" if ratio < UNDER else ("위" if ratio > OVER else "맞음")
            L.append(f"| {KIND_NAME[k]} | {dn} | {g} | {em:.1f}% | {hm:.1f}% | {ratio:.2f} | {v} |")
    for k in ("elite", "mid", "boss"):
        for j in ("밑", "위"):
            hit = [r for r in rows if r["kind"] == k and r["skill"] != "필살" and judge(r, hero_med) == j]
            if not hit:
                continue
            L += ["", f"### {KIND_NAME[k]} 기술 — 목표 {j}"]
            for r in sorted(hit, key=lambda r: (r["who"], r["stage"], r["slot"])):
                bar = hero_med[r["stage"]]["cover_pct"]
                L.append(f"- {enemy_name(r['who'])} {r['stage']}단계 목표 {r['skill']}: {r['cover_pct']:.1f}% (영웅 {bar:.1f}%)")
    return "\n".join(L) + "\n"


def main():
    out = Path(sys.argv[1])
    tag = sys.argv[2] if len(sys.argv) > 2 else ""
    rows = []
    if "--from-csv" in sys.argv:  # 잰 값으로 판·요약만 다시 (moments 그대로)
        with open(out / "fx_balance.csv", encoding="utf-8-sig") as f:
            for r in csv.DictReader(f):
                for k, v in r.items():
                    if k not in ("cell", "kind", "who", "slot", "skill", "stage"):
                        r[k] = float(v) if "." in v else int(v)
                rows.append(r)
    for t in [] if rows else sorted(out.glob("cells_*.tsv")):
        for line in t.read_text(encoding="utf-8").splitlines():
            if not line.strip():
                continue
            cell, kind, who, slot, skill, stage = line.split("\t")
            r = {"cell": cell, "kind": kind, "who": who, "slot": slot, "skill": skill, "stage": stage}
            r.update(measure(out / cell))
            rows.append(r)
            print(cell, r["cover_pct"], r["contrast"], r["duration_ms"])
    with open(out / ("fx_balance_tmp.csv" if "--from-csv" in sys.argv else "fx_balance.csv"), "w", newline="", encoding="utf-8-sig") as f:
        w = csv.DictWriter(f, fieldnames=COLS)
        w.writeheader()
        w.writerows(rows)
    hero_med = {}
    for g in "1234":
        hs = [r for r in rows if r["kind"] == "hero" and r["stage"] == g]
        hero_med[g] = {k: median_of(hs, k) for k in ("cover_pct", "contrast", "duration_ms")}
    (out / "moments").mkdir(exist_ok=True)
    for r in [] if "--from-csv" in sys.argv else rows:
        moments(out, r, out / "moments" / f"{r['cell']}.png")
    for h in sorted({r["who"] for r in rows if r["kind"] == "hero"}):
        hero_board(out, h, [r for r in rows if r["who"] == h], tag, out / f"board_{h}.png")
    if any(r["kind"] == "boss" for r in rows):
        enemy_board(out, rows, hero_med, tag, out / "board_bosses.png", ("boss",))
    if any(r["kind"] in ("elite", "mid") for r in rows):
        enemy_board(out, rows, hero_med, tag, out / "board_commanders.png", ("elite", "mid"))
    (out / "summary.md").write_text(summary(rows, hero_med, tag), encoding="utf-8")


if __name__ == "__main__":
    main()
