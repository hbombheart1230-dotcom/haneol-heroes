"""miss50 with confidence interval from [miss-run] lines.
usage: python miss50_ci.py <label>=<dir>[,<dir>...] ...
Reads every tag_lines.txt / log under the dirs, collects (miss, win) per run, dedups by (stage, miss, seed).
Fits logistic win ~ miss (Newton), miss50 = -a/b; 90% CI by bootstrap (2000) over runs. Also per-point Wilson 90%.
"""
import glob, math, os, random, re, sys

LINE = re.compile(r"\[miss-run\] (\S+) miss (\d+)% seed (\d+): (WIN|LOSE)")


def collect(dirs):
    seen = {}
    for d in dirs:
        for f in glob.glob(os.path.join(d, "**", "*.txt"), recursive=True):
            for ln in open(f, encoding="utf-8", errors="ignore"):
                m = LINE.search(ln)
                if m:
                    seen[(m[1], int(m[2]), int(m[3]))] = m[4] == "WIN"
    return [(k[1] / 100.0, w) for k, w in seen.items()]


def fit(data):
    a, b = 0.0, 0.0
    for _ in range(50):
        ga = gb = haa = hab = hbb = 0.0
        for x, y in data:
            p = 1 / (1 + math.exp(-(a + b * x)))
            ga += y - p; gb += (y - p) * x
            w = p * (1 - p)
            haa += w; hab += w * x; hbb += w * x * x
        haa += 1e-6; hbb += 1e-6  # tiny ridge
        det = haa * hbb - hab * hab
        if det <= 0:
            break
        a += (hbb * ga - hab * gb) / det
        b += (haa * gb - hab * ga) / det
        a = max(min(a, 50), -50); b = max(min(b, 200), -200)
    return a, b


def m50(data):
    a, b = fit(data)
    if b >= -1e-6:
        return float("nan")
    return -a / b


def wilson(k, n, z=1.645):
    if n == 0:
        return (0, 0)
    p = k / n
    d = 1 + z * z / n
    c = (p + z * z / (2 * n)) / d
    h = z * math.sqrt(p * (1 - p) / n + z * z / (4 * n * n)) / d
    return (c - h, c + h)


for arg in sys.argv[1:]:
    label, ds = arg.split("=", 1)
    data = collect(ds.split(","))
    if not data:
        print(label, "no runs"); continue
    est = m50(data)
    random.seed(1)
    bs = sorted(v for v in (m50([random.choice(data) for _ in data]) for _ in range(2000)) if not math.isnan(v))
    lo, hi = bs[int(0.05 * len(bs))], bs[int(0.95 * len(bs)) - 1]
    pts = {}
    for x, y in data:
        pts.setdefault(x, [0, 0]); pts[x][0] += y; pts[x][1] += 1
    curve = ", ".join("%d:%d/%d" % (round(x * 100), pts[x][0], pts[x][1]) for x in sorted(pts))
    print("%s: miss50 %.0f%% (90%% CI %.0f~%.0f), runs %d | %s" % (label, est * 100, lo * 100, hi * 100, len(data), curve))
