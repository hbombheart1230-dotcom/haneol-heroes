"""Game vs sim side by side from [vs-game] / [vs-sim] lines (sim audit 2026-12-02, build/plan/sim_audit.md).
usage: python vs_compare.py <dir-or-file> [...]
Reads every *.txt / *.log under the args. Each result line carries its conditions in the ' | meta ...' tail (12-20 측정 수정):
build, run, mode, diff, miss (raw), human, view, speed, limit, cards. Old lines without a tail count as '-'.
Dedup key = kind + stage + raw miss + seed + diff + human + view + speed + limit + cards + build (not the run id): the same key seen
twice with a different result is a CONFLICT and the script exits 1 — file order never decides a result.
Prints per (stage, miss, diff, human, cards): win rate with Wilson 90% interval, means, the per-seed pairs and missing seeds per kind.
offscreen -1 / hops -1 = not measured: left out of the means.
"""
import glob, math, os, re, sys

LINE = re.compile(r"\[vs-(game|sim|simold)\] (\S+) miss (\d+)% seed (\d+): (\w+) total ([\d.]+), boss_at (-?[\d.]+), boss ([\d.]+), "
                  r"hp (\d+)/(\d+), taken (\d+), level (\d+), potions (\d+), hops (-?\d+), windups (\d+), offscreen (-?\d+), dashes (\d+)"
                  r"(?:, bog ([\d.]+), walls (\d+))?")
META = re.compile(r"\| meta (.*)$")
COND = ("diff", "miss", "human", "view", "speed", "limit", "cards", "hand", "build")
GROUP = ("diff", "miss", "human", "cards", "hand")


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
                yield from sorted(glob.glob(os.path.join(a, "**", "*." + ext), recursive=True))


def parse(line):
    m = LINE.search(line)
    if not m:
        return None
    g = m.groups()
    meta = dict(kv.split("=", 1) for kv in (META.search(line).group(1).split() if META.search(line) else []) if "=" in kv)
    cond = {k: meta.get(k, "-") for k in COND}
    if cond["miss"] == "-":
        cond["miss"] = str(int(g[2]) / 100)
    row = {"res": g[4], "total": float(g[5]), "boss_at": float(g[6]), "boss": float(g[7]), "hp": int(g[8]), "max": int(g[9]),
           "taken": int(g[10]), "level": int(g[11]), "pot": int(g[12]), "hops": int(g[13]), "wu": int(g[14]), "off": int(g[15]),
           "dash": int(g[16]), "bog": float(g[17] or 0), "walls": int(g[18] or 0), "run": meta.get("run", "-")}
    key = (g[0], g[1], int(g[3])) + tuple(cond[k] for k in COND)
    return key, row, cond


def collect(lines):
    """반환: rows {key: row}, conflicts [텍스트]. 같은 조건 키에 결과가 다르면 충돌 (먼저 온 것이 이기지 않는다)."""
    rows, conflicts = {}, []
    for ln in lines:
        p = parse(ln)
        if not p:
            continue
        key, row, _ = p
        old = rows.get(key)
        if old is not None:
            same = {k: v for k, v in old.items() if k != "run"} == {k: v for k, v in row.items() if k != "run"}
            if not same:
                conflicts.append("CONFLICT %s: run %s %s vs run %s %s" % (key, old["run"], old["res"], row["run"], row["res"]))
            continue
        rows[key] = row
    return rows, conflicts


def mean(xs):
    return sum(xs) / len(xs) if xs else float("nan")


def report(rows):
    out = []
    groups = sorted({(k[1],) + tuple(k[3 + COND.index(c)] for c in GROUP) for k in rows})
    for grp in groups:
        stage, cond = grp[0], dict(zip(GROUP, grp[1:]))
        mine = {k: v for k, v in rows.items() if k[1] == stage and all(k[3 + COND.index(c)] == cond[c] for c in GROUP)}
        builds = sorted({k[3 + COND.index("build")] for k in mine})
        out.append("== %s miss %s diff %s human %s cards %s hand %s (build %s)" % (stage, cond["miss"], cond["diff"], cond["human"], cond["cards"], cond["hand"], ",".join(builds)))
        seeds = sorted({k[2] for k in mine})
        for kind in ("game", "sim", "simold"):
            rs = [v for k, v in mine.items() if k[0] == kind]
            if not rs:
                out.append("  %-4s: no runs" % kind)
                continue
            n, w = len(rs), sum(1 for r in rs if r["res"] == "WIN")
            lo, hi = wilson(w, n)
            off = [r for r in rs if r["off"] >= 0]
            out.append("  %-4s: win %d/%d (90%% %.0f~%.0f%%), boss reached %d/%d, total %.0fs, boss_at %.0fs, taken %.0f, level %.1f, "
                       "potions %.1f, hops %s, offscreen %s, dashes/min %.1f, bog %.1fs, walls max %.1f" % (
                           kind, w, n, lo * 100, hi * 100, sum(1 for r in rs if r["boss_at"] >= 0), n, mean([r["total"] for r in rs]),
                           mean([r["boss_at"] for r in rs if r["boss_at"] >= 0]), mean([r["taken"] for r in rs]),
                           mean([r["level"] for r in rs]), mean([r["pot"] for r in rs]),
                           "%.1f" % mean([r["hops"] for r in rs if r["hops"] >= 0]) if any(r["hops"] >= 0 for r in rs) else "미측정",
                           "%.0f%%" % (100 * sum(r["off"] for r in off) / max(sum(r["wu"] for r in off), 1)) if off else "미측정",
                           mean([60 * r["dash"] / max(r["total"], 1) for r in rs]), mean([r["bog"] for r in rs]), mean([r["walls"] for r in rs])))
            have = {k[2] for k in mine if k[0] == kind}
            gone = [s for s in seeds if s not in have]
            if gone:
                out.append("  %-4s: missing seeds %s" % (kind, ", ".join(map(str, gone))))
        pair = []
        for s in seeds:
            a = [v for k, v in mine.items() if k[0] == "game" and k[2] == s]
            b = [v for k, v in mine.items() if k[0] == "sim" and k[2] == s]
            pair.append("%d %s/%s" % (s, "".join(r["res"][0] for r in a) or "-", "".join(r["res"][0] for r in b) or "-"))
        out.append("  seed game/sim: " + ", ".join(pair))
    return "\n".join(out)


def main(argv):
    lines = []
    for f in files(argv):
        lines += open(f, encoding="utf-8", errors="ignore").read().splitlines()
    rows, conflicts = collect(lines)
    print(report(rows))
    for c in conflicts:
        print(c)
    return 1 if conflicts else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
