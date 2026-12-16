"""광개토 3타 박자 진단 (12-16): 마무리 착지 → 다음 마무리 착지 한 바퀴의 닿는 간격·느린 시간 몫.
python tools/probe/gw_rhythm_loops.py <tsv> [...]   (gw_rhythm.gd 출력, 대시가 낀 바퀴는 뺌)
"""
import re
import sys

sys.path.insert(0, __import__("os").path.dirname(__file__))
from gw_rhythm import load  # noqa: E402


def beats(rows):
    out, armed = [], False
    for i, r in enumerate(rows):
        for t in r["ev"].split():
            m = re.match(r"contact(\d)", t)
            if m:
                out.append((i, "h" + m.group(1)))
            elif t.startswith("skill:quake") or t.startswith("skill:haeryong"):
                armed = True
            elif t.startswith("skillhit") and armed:
                out.append((i, "FIN"))
                armed = False
            elif t == "dash":
                out.append((i, "DASH"))
    return out


def main():
    for path in sys.argv[1:]:
        rows = load(path)
        b = beats(rows)
        fins = [k for k, c in enumerate(b) if c[1] == "FIN"]
        print("==", path)
        for a, z in zip(fins, fins[1:]):
            seq = b[a: z + 1]
            if any(c[1] == "DASH" for c in seq) or any(c[1] == "DASH" and 0 <= seq[0][0] - c[0] < 40 for c in b):
                continue  # 대시가 낀 바퀴, 대시 직후 착지로 시작한 바퀴 (마무리가 대시 앞에 나갔다) 뺌
            span = rows[seq[0][0]: seq[-1][0]]
            slow = sum(1 for r in span if float(r["tscale"]) < 0.5) / 60
            froz = sum(1 for r in span if float(r["rig_speed"]) <= 0.01 or float(r["tscale"]) < 0.5) / 60
            length = (seq[-1][0] - seq[0][0]) / 60
            gaps = " | ".join(f"{s[1]}>{t[1]} {(t[0] - s[0]) / 60:.3f}" for s, t in zip(seq, seq[1:]))
            print(f"loop {length:.3f}s slow {slow:.3f}s frozen+slow {froz:.3f}s ({froz / length * 100:.0f}%) | {gaps}")


if __name__ == "__main__":
    main()
