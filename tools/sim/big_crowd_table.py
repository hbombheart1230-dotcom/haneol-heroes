"""[big-crowd] 줄을 전/후 표로 (BigCrowdTally). python tools/sim/big_crowd_table.py 전폴더 [후폴더] — 폴더 안 모든 .txt를 읽고 같은 줄은 한 번만."""
import collections
import json
import pathlib
import re
import sys

LINE = re.compile(r"\[big-crowd\] (\S+)/(\S+)/(\S+) (\S+) (wave|boss|w\d+) seed (\d+) (\{.*\})")


def read(folder):
    seen, out = set(), collections.defaultdict(lambda: collections.Counter())
    for f in sorted(pathlib.Path(folder).rglob("*.txt")):
        for line in f.read_text(encoding="utf-8", errors="replace").splitlines():
            m = LINE.search(line)
            if not m or m.group(0) in seen:
                continue
            seen.add(m.group(0))
            stage, _hero, diff, _res, sit, _seed, js = m.groups()
            sits = ("wave", sit) if sit == "w4" else ("boss",) if sit == "boss" else ("wave",)
            for key in ((s, diff, x) for s in (stage, "모두") for x in sits):
                c = out[key]
                d = json.loads(js)
                top = max(c["bigmax"], d.pop("bigmax"))
                c.update({k: v for k, v in d.items()})
                c["bigmax"] = top
                c["seeds"] = c["seeds"] or set()
                c["seeds"] = c["seeds"] | {(stage, _seed)}
    return out


def row(c):
    m = max(c["t"] / 60, 1e-6)
    pct = lambda a, b: 100 * a / b if b else 0.0
    return [("판", len(c["seeds"] or ()), "%d"), ("짐", c["died"], "%d"), ("피해/분", c["dmg"] / m, "%.0f"), ("큰몸", c["big"] / max(c["t"], 1e-6), "%.2f"), ("최대", c["bigmax"], "%d"),
            ("겹친넓이%", pct(c["cover"], c["t2"]), "%.1f"), ("25%덮임%", pct(c["pile"], c["t2"]), "%.0f"),
            ("큰예고2+%", pct(c["bt2"], c["t"]), "%.1f"), ("큰예고3+%", pct(c["bt3"], c["t"]), "%.1f"),
            ("안2+%", pct(c["in2"], c["in1"]), "%.0f"), ("안3+%", pct(c["in3"], c["in1"]), "%.0f"),
            ("내닫2+%", pct(c["d2"], c["d1"]), "%.0f"), ("내닫3+%", pct(c["d3"], c["d1"]), "%.0f"), ("대형뺀2+%", pct(c["dx2"], c["d1"]), "%.0f"),
            ("침/분", c["hit"] / m, "%.1f"), ("큰몸침/분", c["bhit"] / m, "%.1f"), ("졸병침/분", c["ghit"] / m, "%.1f"),
            ("큰끼리0.6초/분", c["bb6"] / m, "%.1f"), ("졸병끼리0.3초/분", c["gg3"] / m, "%.1f"), ("한순간/분", c["clash"] / m, "%.1f"),
            ("1초+빈틈%", pct(c["lull"], c["t"]), "%.1f"), ("빈틈/분", c["lulls"] / m, "%.2f")]


def main():
    sides = [read(p) for p in sys.argv[1:3]]
    names = [n for n, _, _ in row(collections.Counter())]
    print("| 전장 | 난이도 | 때 | | " + " | ".join(names) + " |")
    print("|" + "---|" * (len(names) + 4))
    for key in sorted(set().union(*sides), key=lambda k: (k[2], k[1], k[0] == "모두", k[0])):
        for tag, side in zip(("전", "후"), sides):
            if key in side:
                print("| %s | %s | %s | %s | " % (*key, tag) + " | ".join(f % v for _, v, f in row(side[key])) + " |")


main()
