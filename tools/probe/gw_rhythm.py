"""광개토 3타 박자 진단 표 (12-16): gw_rhythm.gd가 쓴 tsv → 타마다 시각 표.
python tools/probe/gw_rhythm.py <tsv> [<tsv> ...]
한 타 = windup(이번 동작 시작) → contact(칼 닿음) → 멈춤(리그 속도 0 또는 시간 배율 <1) → 다음 동작 시작.
"""
import re
import statistics as st
import sys


def load(path):
    rows = []
    with open(path, encoding="utf-8") as f:
        head = f.readline().rstrip("\n").split("\t")
        for line in f:
            v = line.rstrip("\n").split("\t")
            v += [""] * (len(head) - len(v))
            rows.append(dict(zip(head, v)))
    return rows


def frozen(r):
    return float(r["rig_speed"]) <= 0.01 or float(r["tscale"]) < 0.5


def analyse(path):
    rows = load(path)
    n = len(rows)
    starts = []  # (frame, kind, label)
    for i, r in enumerate(rows):
        for tok in r["ev"].split():
            m = re.match(r"windup(\d):(\w+)", tok)
            if m:
                starts.append((i, "hit", int(m.group(1)), m.group(2)))
            elif tok.startswith("skill:") and tok[6:] in ("quake", "haeryong"):
                starts.append((i, "fin", 0, tok[6:]))
            elif tok == "dash":
                starts.append((i, "dash", 0, "dash"))
    out = []
    for k, (f, kind, step, label) in enumerate(starts):
        if kind == "dash":
            continue
        nxt = starts[k + 1][0] if k + 1 < len(starts) else n
        prev = starts[k - 1] if k > 0 else None
        seg = rows[f:nxt]
        contact = None
        for j, r in enumerate(seg):
            if (kind == "hit" and re.search(r"contact\d", r["ev"])) or (kind == "fin" and "skillhit" in r["ev"]):
                contact = j
                break
        pre_freeze = sum(1 for r in seg[: contact or 0] if frozen(r))
        post = 0
        if contact is not None:
            j = contact + 1
            while j < len(seg) and frozen(seg[j]):
                post += 1
                j += 1
        slow = sum(1 for r in seg if float(r["tscale"]) < 0.5)
        idle = sum(1 for r in seg if r["anim"] in ("idle", "run"))
        trauma = max((float(r["trauma"]) for r in seg[contact: contact + 8]), default=0.0) if contact is not None else 0.0
        # 앞 동작이 끊긴 자리: 이 동작이 시작되기 직전 리그 위치 (앞 동작 길이 0.375 기준)
        cut = float(rows[f]["rig_pos"]) if f < n else -1
        prev_anim = rows[f]["rig_anim"]
        spd = [float(r["rig_speed"]) for r in seg if not frozen(r)]
        out.append({
            "f": f, "kind": kind, "step": step, "label": label, "after": prev[3] if prev else "-",
            "contact_s": contact / 60 if contact is not None else None,
            "pre_freeze_s": pre_freeze / 60, "hitstop_s": post / 60,
            "total_s": (nxt - f) / 60, "slow_s": slow / 60, "idle_s": idle / 60,
            "trauma": trauma, "prev_cut_at": cut, "prev_anim": prev_anim,
            "speed": f"{min(spd):.2f}-{max(spd):.2f}" if spd else "-",
            "next": starts[k + 1][3] if k + 1 < len(starts) else "end",
        })
    return out


def main():
    for path in sys.argv[1:]:
        print(f"\n== {path}")
        print("frame kind step anim     after     contact pause  stop   total  slow   idle  trauma prev(anim@pos) speed      next")
        for h in analyse(path):
            c = f"{h['contact_s']:.3f}" if h["contact_s"] is not None else "  -  "
            print(f"{h['f']:5d} {h['kind']:4s} {h['step']:4d} {h['label']:8s} {h['after']:9s} {c:7s} {h['pre_freeze_s']:.3f}  {h['hitstop_s']:.3f}  "
                  f"{h['total_s']:.3f}  {h['slow_s']:.3f}  {h['idle_s']:.3f} {h['trauma']:.2f}   {h['prev_anim']}@{h['prev_cut_at']:.3f}  {h['speed']:10s} {h['next']}")


if __name__ == "__main__":
    main()
