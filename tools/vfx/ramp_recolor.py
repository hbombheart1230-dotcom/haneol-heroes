"""그림 밝기를 띠(VfxRamp 그라데이션) 색으로 다시 칠한다 (12-16 정복 도장 금 → 먹·푸른 테).
python tools/vfx/ramp_recolor.py <in.png> <out.png> <ramp.tres> [low=0.25] [span=0.7] [gamma=1.4]
밝기 L → t = clamp((L-low)/span)^gamma → 띠 색, 알파는 그대로."""
import re
import sys
from PIL import Image


def stops_of(tres):
    s = open(tres, encoding="utf-8").read()
    g = s.split('[sub_resource type="Gradient" id="g"]')[1]
    offs = [float(v) for v in re.search(r"offsets = PackedFloat32Array\(([^)]*)\)", g).group(1).split(",")]
    cols = [float(v) for v in re.search(r"colors = PackedColorArray\(([^)]*)\)", g).group(1).split(",")]
    return [(o, tuple(cols[i * 4:i * 4 + 3])) for i, o in enumerate(offs)]


def main():
    src, out, tres = sys.argv[1:4]
    low, span, gamma = (float(v) for v in (sys.argv[4:7] + ["0.25", "0.7", "1.4"][len(sys.argv[4:7]):]))
    stops = stops_of(tres)

    def ramp(t):
        for (a, ca), (b, cb) in zip(stops, stops[1:]):
            if t <= b:
                k = (t - a) / (b - a) if b > a else 0.0
                return tuple(ca[i] + (cb[i] - ca[i]) * k for i in range(3))
        return stops[-1][1]

    im = Image.open(src).convert("RGBA")
    px = im.load()
    for y in range(im.size[1]):
        for x in range(im.size[0]):
            r, g, b, a = px[x, y]
            if a < 8:
                continue
            t = max(0.0, min(1.0, ((0.2126 * r + 0.7152 * g + 0.0722 * b) / 255 - low) / span)) ** gamma
            c = ramp(t)
            px[x, y] = (int(c[0] * 255), int(c[1] * 255), int(c[2] * 255), a)
    im.save(out)


if __name__ == "__main__":
    main()
