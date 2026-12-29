"""[ranks-live] 줄을 표로 (ranks_live_run.gd): python tools/sim/ranks_live_table.py 폴더…
'off' (대형 끔)와 대장·씨앗마다 짝지어 견준다. 95% 구간은 짝을 다시 뽑아 (2000번)."""
import json
import pathlib
import random
import re
import sys

LINE = re.compile(r"\[ranks-live\] (\S+) (\d) seed (\d+) (\S+) (\{.*\})")
random.seed(7)
games = {}
for folder in sys.argv[1:]:
    for f in pathlib.Path(folder).rglob("*.txt"):
        for m in LINE.finditer(f.read_text(encoding="utf-8", errors="replace")):
            games[(m[1], m[2], int(m[3]), m[4])] = json.loads(m[5])
sides = sorted({k[3] for k in games}, key=lambda s: (s != "off", s))
modes = sorted({k[1] for k in games})


def total(rows, keys):
    return sum(r[k] for r in rows for k in keys)


def ci(pairs, *keys):
    """켬 ÷ 끔 (%)와 95% 구간."""
    ab = [(total([a], keys), total([b], keys)) for a, b in pairs]

    def ratio(x):
        return 100 * sum(b for _, b in x) / max(sum(a for a, _ in x), 1e-6)

    r = sorted(ratio(random.choices(ab, k=len(ab))) for _ in range(2000))
    return "%.0f%% (%.0f~%.0f)" % (ratio(ab), r[50], r[1949])


for mode in modes:
    for side in sides:
        pairs = [(g, games[(k[0], mode, k[2], side)]) for k, g in games.items() if k[1] == mode and k[3] == "off" and (k[0], mode, k[2], side) in games]
        if not pairs:
            continue
        rows = [b for _, b in pairs]
        t = total(rows, ["t"])
        print("난이도%s %-5s 짝 %d | 끔 견줌: 중장 %s 정예 %s 둘 합 %s 대장 %s" % (mode, side, len(pairs), ci(pairs, "heavy"), ci(pairs, "elite"), ci(pairs, "heavy", "elite"), ci(pairs, "boss")))
        print("   수: 대장 %d 중장 %d 정예 %d | 예고 둘+ %.1f%% [%s] 안 둘+ %.1f%% [%s] 0.3초 안 이어 침 %.0f%% | 대장에 덮임 %.1f%% [%s]" % (
            total(rows, ["boss"]), total(rows, ["heavy"]), total(rows, ["elite"]), 100 * total(rows, ["two"]) / t, ci(pairs, "two"),
            100 * total(rows, ["in2"]) / t, ci(pairs, "in2"), 100 * total(rows, ["near"]) / max(total(rows, ["strikes"]), 1), 100 * total(rows, ["cover"]) / t / 3, ci(pairs, "cover")))
        for who, k0, n in (("중장", "h_", 2), ("정예", "e_", 1)):
            ks = sorted({k for r in rows for k in r if k.startswith(k0)})
            print("   %s이 하는 일 %%: " % who + " ".join("%s %.1f" % (k[2:], 100 * sum(r.get(k, 0) for r in rows) / t / n) for k in ks))
        print("   정예 예고 꼴 (kind, b = 이어치기): " + " ".join("%s %d" % (k[2:], sum(r.get(k, 0) for r in rows)) for k in sorted({k for r in rows for k in r if k.startswith("n_")})))
    for boss in sorted({k[0] for k in games}):
        print("   %-24s " % boss + " | ".join("%s 대%d 중%d 정%d" % ((side,) + tuple(total([g for k, g in games.items() if k[0] == boss and k[1] == mode and k[3] == side], [x]) for x in ("boss", "heavy", "elite"))) for side in sides))
