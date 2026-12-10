"""연타 프레임 기록(combo_strip.gd)을 30fps로 다시 뽑아 띠 + 이상 목록.
python tools/shots/combo_strip.py <출력 png> <폴더A>=<이름A> [<폴더B>=<이름B>]  [--fps 30] [--start 0] [--len 2.6]
띠: 폴더마다 한 줄 (30fps 칸, 칸 위에 동작·칸 번호, 테두리 노랑 = 칼 닿음(swing), 파랑 = 탭, 빨강 = 멈춤 중, 보라 = 기술 시작).
이상 (같은 줄, 30fps 이웃 칸 사이):
  건너뜀 = 같은 동작인데 칸 번호가 2 이상 뜀 / 되감김 = 같은 동작인데 칸이 뒤로 / 튐 = 동작이 바뀌며 앞 동작이 마지막 칸 전에 끊김
  순간이동 = 그림 자리가 한 칸(1/30초)에 25px 넘게 / 뒤집힘 = 바라봄 x 부호 바뀜 / 멈춤 = hitstop 칸 수
"""
import sys

from PIL import Image, ImageDraw, ImageFont

try:
    FONT = ImageFont.truetype(r"C:\Windows\Fonts\malgun.ttf", 14)
except OSError:
    FONT = ImageFont.load_default()


def load(folder):
    rows = [ln.rstrip("\n").split("\t") for ln in open(f"{folder}/log.tsv", encoding="utf-8")]
    head, rows = rows[0], rows[1:]
    out = []
    for i, r in enumerate(rows):
        d = dict(zip(head, r + [""] * (len(head) - len(r))))
        d["i"] = i
        for k in ("t", "hitstop", "tscale", "px", "py", "sx", "sy", "facex"):
            d[k] = float(d[k])
        d["frame"] = int(d["frame"])
        out.append(d)
    return out


def resample(rows, fps, start, length):
    picks = []
    n = int(length * fps)
    j = 0
    ev = ""
    for k in range(n):
        t = start + k / fps
        while j + 1 < len(rows) and rows[j + 1]["t"] <= t:
            j += 1
            ev += " " + rows[j]["ev"]
        r = dict(rows[j])
        r["ev_span"] = ev.strip()
        ev = ""
        picks.append(r)
    return picks


def anomalies(p, frame_counts):
    out = []
    for a, b in zip(p, p[1:]):
        t = b["t"]
        if a["anim"] == b["anim"] and a["oneshot"] == b["oneshot"]:
            if b["frame"] - a["frame"] >= 2:
                out.append((t, "건너뜀", f"{b['anim']} {a['frame']}→{b['frame']}"))
            if b["frame"] < a["frame"] and "tap" not in b["ev_span"] and "skill" not in b["ev_span"]:
                out.append((t, "되감김", f"{b['anim']} {a['frame']}→{b['frame']}"))
        elif a["anim"] != b["anim"]:
            an = a["anim"].rsplit("_", 1)[0]
            last = frame_counts.get(an, 0) - 1
            if last > 0 and a["frame"] < last and not an.startswith("idle") and not an.startswith("run"):
                out.append((t, "튐", f"{a['anim']}#{a['frame']}(끝 {last}) → {b['anim']}#{b['frame']}"))
            if b["frame"] > 0 and not b["anim"].startswith(("idle", "run")):
                out.append((t, "중간부터", f"{b['anim']} 첫 칸 {b['frame']}"))
        dx = ((b["sx"] - a["sx"]) ** 2 + (b["sy"] - a["sy"]) ** 2) ** 0.5
        if dx > 25:
            out.append((t, "순간이동", f"{dx:.0f}px / 1칸"))
        if a["facex"] * b["facex"] < 0:
            out.append((t, "뒤집힘", f"{a['facex']:+.2f}→{b['facex']:+.2f}"))
    return out


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    raw = sys.argv[1:]
    opts, args, k = {}, [], 0
    while k < len(raw):
        if raw[k].startswith("--"):
            opts[raw[k]] = raw[k + 1]
            k += 2
        else:
            args.append(raw[k])
            k += 1
    fps = float(opts.get("--fps", 30))
    start = float(opts.get("--start", 0))
    length = float(opts.get("--len", 2.6))
    out_png = args[0]
    fc = {}
    for kv in opts.get("--counts", "").split(","):
        if ":" in kv:
            k, v = kv.split(":")
            fc[k] = int(v)
    rows_img = []
    for spec in args[1:]:
        folder, name = spec.split("=")
        rows = load(folder)
        p = resample(rows, fps, start, length)
        an = anomalies(p, fc)
        stops = sum(1 for r in p if r["hitstop"] > 0 or r["tscale"] < 0.2)
        print(f"== {name}: 칸 {len(p)}, 멈춤 칸 {stops}")
        for t, kind, msg in an:
            print(f"  {t:.3f}s {kind}: {msg}")
        cells = []
        for r in p:
            im = Image.open(f"{folder}/f_{r['i']:03d}.png").convert("RGB")
            im = im.resize((im.width // 2, im.height // 2))
            d = ImageDraw.Draw(im)
            col = None
            ev = r["ev_span"]
            if "skill" in ev:
                col = (170, 60, 220)
            elif "swing" in ev:
                col = (255, 210, 0)
            elif "tap" in ev:
                col = (40, 120, 255)
            elif r["hitstop"] > 0 or r["tscale"] < 0.2:
                col = (220, 40, 40)
            if col:
                d.rectangle((0, 0, im.width - 1, im.height - 1), outline=col, width=4)
            d.rectangle((0, 0, im.width, 18), fill=(0, 0, 0))
            d.text((3, 1), f"{r['t']:.2f} {r['anim'].replace('attack', 'a')}#{r['frame']}", font=FONT, fill=(255, 255, 255))
            cells.append(im)
        rows_img.append((name, cells))
    per = 26
    cw, ch = rows_img[0][1][0].size
    nseg = (max(len(c) for _, c in rows_img) + per - 1) // per
    sheet = Image.new("RGB", (cw * per + 70, (ch + 4) * len(rows_img) * nseg), (25, 25, 25))
    d = ImageDraw.Draw(sheet)
    for s in range(nseg):
        for ri, (name, cells) in enumerate(rows_img):
            y = (s * len(rows_img) + ri) * (ch + 4)
            d.text((4, y + ch // 2), name, font=FONT, fill=(255, 255, 255))
            for k, im in enumerate(cells[s * per:(s + 1) * per]):
                sheet.paste(im, (70 + k * cw, y))
    sheet.save(out_png)
    print("saved", out_png, sheet.size)


main()
