"""Game vs sim side by side from [vs-game] / [vs-sim] lines (sim audit 2026-12-02, build/plan/sim_audit.md).
usage: python vs_compare.py <dir-or-file> [...]
Reads every *.txt / *.log under the args, dedups by (kind, stage, miss, seed), prints per (stage, miss):
win rate with Wilson 90% interval, mean total / boss_at / taken / potions / hops / offscreen share / dashes per minute,
and the per-seed result pairs (same seed is not the same run: RNG order differs, compare distributions).
"""
import glob, math, os, re, sys

LINE = re.compile(r"\[vs-(game|sim|simold)\] (\S+) miss (\d+)% seed (\d+): (\w+) total ([\d.]+), boss_at (-?[\d.]+), boss ([\d.]+), "
                  r"hp (\d+)/(\d+), taken (\d+), level (\d+), potions (\d+), hops (\d+), windups (\d+), offscreen (\d+), dashes (\d+)(?:, bog ([\d.]+), walls (\d+))?")


def wilson(k, n, z=1.645):
    if n == 0:
        return (0.0, 0.0)
    p = k / n
    d = 1 + z * z / n
    c = (p + z * z / (2 * n)) / d
    h = z * math.sqrt(p * (1 - p) / n + z * z / (4 * n * n)) / d
    return (max(c - h, 0.0), min(c + h, 1.0))


def files(args):
    for a in args:
        if os.path.isfile(a):
            yield a
        else:
            for ext in ("txt", "log"):
                yield from glob.glob(os.path.join(a, "**", "*." + ext), recursive=True)


rows = {}
for f in files(sys.argv[1:]):
    for ln in open(f, encoding="utf-8", errors="ignore"):
        m = LINE.search(ln)
        if m:
            g = m.groups()
            rows[(g[0], g[1], int(g[2]), int(g[3]))] = {
                "res": g[4], "total": float(g[5]), "boss_at": float(g[6]), "boss": float(g[7]), "hp": int(g[8]),
                "max": int(g[9]), "taken": int(g[10]), "level": int(g[11]), "pot": int(g[12]), "hops": int(g[13]),
                "wu": int(g[14]), "off": int(g[15]), "dash": int(g[16]),
                "bog": float(g[17] or 0), "walls": int(g[18] or 0)}


def mean(xs):
    return sum(xs) / len(xs) if xs else float("nan")


keys = sorted({(k[1], k[2]) for k in rows})
for stage, miss in keys:
    print("== %s miss %d%%" % (stage, miss))
    for kind in ("game", "sim", "simold"):
        rs = [v for k, v in rows.items() if k[0] == kind and k[1] == stage and k[2] == miss]
        if not rs:
            print("  %-4s: no runs" % kind)
            continue
        n = len(rs)
        w = sum(1 for r in rs if r["res"] == "WIN")
        lo, hi = wilson(w, n)
        reach = sum(1 for r in rs if r["boss_at"] >= 0)
        print("  %-4s: win %d/%d (90%% %.0f~%.0f%%), boss reached %d/%d, total %.0fs, boss_at %.0fs, taken %.0f, level %.1f, "
              "potions %.1f, hops %.1f, offscreen %.0f%%, dashes/min %.1f, bog %.1fs, walls max %.1f" % (
                  kind, w, n, lo * 100, hi * 100, reach, n, mean([r["total"] for r in rs]),
                  mean([r["boss_at"] for r in rs if r["boss_at"] >= 0]), mean([r["taken"] for r in rs]),
                  mean([r["level"] for r in rs]), mean([r["pot"] for r in rs]), mean([r["hops"] for r in rs]),
                  100 * sum(r["off"] for r in rs) / max(sum(r["wu"] for r in rs), 1),
                  mean([60 * r["dash"] / max(r["total"], 1) for r in rs]), mean([r["bog"] for r in rs]),
                  mean([r["walls"] for r in rs])))
    seeds = sorted({k[3] for k in rows if k[1] == stage and k[2] == miss})
    pair = []
    for s in seeds:
        a = rows.get(("game", stage, miss, s))
        b = rows.get(("sim", stage, miss, s))
        pair.append("%d %s/%s" % (s, a["res"][0] if a else "-", b["res"][0] if b else "-"))
    print("  seed game/sim: " + ", ".join(pair))
