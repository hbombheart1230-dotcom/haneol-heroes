"""북극성 칸 ('잡몹은 쓸고 우두머리는 빡세게'): 자동 조작 기록에서 구간별 시간·맞은 피해·진 자리를 센다.
usage: python -I northstar_from_logs.py <로그 폴더> <판 이름> <날짜> > evidence/northstar-<판>.json
로그 = game_autopilot(또는 probe/skill_share_ap.gd) 출력: [vs-game]·[vs-waves]·[vs-hits] 줄."""
import glob, json, re, sys, collections

sys.stdout.reconfigure(encoding="utf-8")
PH = ["물결 1·2", "3물결 (중간 셋)", "물결 4~6", "우두머리"]


def phase(w):
    if w == "boss":
        return 3
    n = int(w[1:]) if w[1:].isdigit() else 1
    return 0 if n <= 2 else 1 if n == 3 else 2


def main(folder, build, date):
    G = re.compile(r"\[vs-game\] (\S+)/(\S+) miss (\d+)% seed (\d+): (\w+) total ([\d.]+).*?died (\S*)")
    W = re.compile(r"\[vs-waves\] game \S+/(\S+) miss \d+% seed (\d+): (.*)")
    H = re.compile(r"\[vs-hits\] game \S+/(\S+) miss \d+% seed (\d+): (\{.*\})")
    runs, waves, hits = {}, {}, {}
    for f in glob.glob(folder + "/*.log"):
        for line in open(f, encoding="utf-8", errors="replace"):
            if m := G.match(line):
                runs[(m[2], m[4])] = (m[1], m[5], float(m[6]), m[7] or "-", int(m[3]))
            elif m := W.match(line):
                waves[(m[1], m[2])] = {k: float(v) for k, v in (p.split() for p in m[3].split(", "))}
            elif m := H.match(line):
                hits[(m[1], m[2])] = json.loads(m[3])
    rows, stage, miss = [], {}, set()
    for hero in sorted({k[0] for k in runs}):
        keys = [k for k in runs if k[0] == hero]
        t = [0.0] * 4
        hurt = [0.0] * 4
        died = collections.Counter()
        win = 0
        for k in keys:
            st, res, total, dw, ms = runs[k]
            stage[hero] = st
            miss.add(ms)
            win += res == "WIN"
            if res == "LOSE":
                died[phase(dw) if dw != "-" else 3] += 1
            wv = waves.get(k, {})
            marks = sorted(wv.items(), key=lambda x: x[1]) + [("end", total)]
            for (w, a), (_, b) in zip(marks, marks[1:]):
                t[phase(w)] += b - a
            for key, amt in hits.get(k, {}).items():
                hurt[phase(key.split()[0])] += amt
        n = len(keys)
        ht = max(sum(hurt), 1)
        rows.append([hero, stage[hero], f"{win}/{n}"] + [f"{t[i] / n:.0f}초 · {100 * hurt[i] / ht:.0f}% · {died[i]}" for i in range(4)])
    print(json.dumps({
        "id": f"northstar-{build.split()[0].split('/')[-1]}", "section": "북극성", "grade": "bot", "build": build, "date": date,
        "by": "수치표 세션 (northstar_from_logs.py)",
        "title": "잡몹은 쓸고 우두머리는 빡세게 — 구간별 머문 시간 · 맞은 피해 몫 · 진 판 수",
        "table": {"cols": ["영웅", "전장", "이긴 판"] + PH, "rows": rows},
        "notes": f"칸 = 판 평균 머문 시간 · 맞은 피해 중 그 구간 몫 · 거기서 진 판 수. 사람 봇 miss {'/'.join(str(x) for x in sorted(miss))}%, 자기 1장 전장 보통. "
                 "북극성대로면 1·2·4~6물결은 짧고 맞는 몫이 작으며, 진 자리는 우두머리(다음이 3물결)에 몰려야 함."
    }, ensure_ascii=False, indent=1))


if __name__ == "__main__":
    main(*sys.argv[1:4])
