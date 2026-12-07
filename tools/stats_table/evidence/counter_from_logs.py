"""3번 반격 칸: 탐침 [counter-cast]·[counter-time] 줄 → 평가 칸 JSON (메인 12-08: 판 뒤쪽에 반격이 화면을 얼마나 덮나, 예고가 가려지나).
usage: python -I counter_from_logs.py <로그 폴더(하위 폴더까지)> <판 이름> <날짜> [변형 이름=폴더 안 글자 ...] > evidence/counter-<판>.json
  변형: 폴더 경로에 그 글자가 들어 있으면 그 변형 (예: first=first counter=favor — 빗금으로 시작하지 말 것: Git Bash가 경로로 바꿈). 없으면 하나로.
칸 = 구간(물결 1·2 / 3물결 / 물결 4~6 / 우두머리)마다:
  분당 발동 · 평균 단계 · 반경 · 화면 덮는 몫 · 덮는 몫 ≥50% 반격이 떠 있던 시간 몫 · 한 번 피해 · 맞힌 수 · 예고 가려짐 (원 안 / 화면 안)."""
import glob, json, os, re, sys, collections

sys.stdout.reconfigure(encoding="utf-8")
PH = ["물결 1·2", "3물결", "물결 4~6", "우두머리"]
C = re.compile(r"\[counter-cast\] (\S+)/(\S+) miss \d+% seed (\d+): t (\S+) w (\S+) st (\d+) r (\S+) cov (\S+) dmg (\d+) hits (\d+) tel_on (\d+) tel_in (\d+)")
T = re.compile(r"\[counter-time\] (\S+)/(\S+) miss \d+% seed (\d+): result (\S+) id (\S+) \| (.*)")


def phase(w):
    if w == "boss":
        return 3
    n = int(w[1:]) if w[1:].isdigit() else 1
    return 0 if n <= 2 else 1 if n == 3 else 2


def main(folder, build, date, variants):
    casts = collections.defaultdict(dict)  # (변형, 영웅) → {(씨앗, t): 줄}  (같은 줄이 여러 파일에 있어도 한 번)
    times = collections.defaultdict(dict)  # (변형, 영웅) → {씨앗: (결과, {구간: [머문, 덮인]})}
    for f in glob.glob(os.path.join(folder, "**", "*.txt"), recursive=True) + glob.glob(os.path.join(folder, "**", "*.log"), recursive=True):
        var = next((v for v, key in variants if key in f.replace("\\", "/")), variants[0][0] if variants else "")
        for line in open(f, encoding="utf-8", errors="replace"):
            if m := C.search(line):
                casts[(var, m[2])][(m[3], m[4])] = (phase(m[5]), int(m[6]), float(m[7]), float(m[8]), int(m[9]), int(m[10]), int(m[11]), int(m[12]))
            elif m := T.search(line):
                ph = collections.defaultdict(lambda: [0.0, 0.0])
                for part in m[6].split(", "):
                    w, a, b = part.split()
                    ph[phase(w)][0] += float(a)
                    ph[phase(w)][1] += float(b)
                times[(var, m[2])][m[3]] = (m[4], dict(ph))
    rows = []
    for key in sorted(times):
        var, hero = key
        seeds = times[key]
        cs = [v for (s, _), v in casts[key].items() if s in seeds]
        for i in range(4):
            c = [x for x in cs if x[0] == i]
            stay = sum(seeds[s][1].get(i, [0, 0])[0] for s in seeds)
            covt = sum(seeds[s][1].get(i, [0, 0])[1] for s in seeds)
            on = sum(x[6] for x in c)
            n = max(len(c), 1)
            rows.append([hero, var, PH[i], f"{60 * len(c) / max(stay, 1):.1f}", f"{sum(x[1] for x in c) / n:.1f}",
                         f"{sum(x[2] for x in c) / n:.0f}", f"{100 * sum(x[3] for x in c) / n:.0f}%", f"{100 * covt / max(stay, 1):.0f}%",
                         f"{sum(x[4] for x in c) / n:.0f}", f"{sum(x[5] for x in c) / n:.1f}",
                         f"{100 * sum(x[7] for x in c) / on:.0f}% ({sum(x[7] for x in c)}/{on})" if on else "—"])
        wins = sum(1 for s in seeds if seeds[s][0] == "WIN")
        rows.append([hero, var, "판 수", f"{len(seeds)}판 (이김 {wins})", "", "", "", "", "", "", ""])
    tag = build.split()[0].split("/")[-1]
    print(json.dumps({
        "id": f"counter-{tag}", "section": "손맛", "grade": "bot", "build": build, "date": date,
        "by": "수치표 세션 (counter_from_logs.py)",
        "title": "3번 반격 판 안 구간별 — 발동·단계·화면 덮음·예고 가려짐",
        "table": {"cols": ["영웅", "패 고르기", "구간", "분당 발동", "평균 단계", "반경 px", "화면 덮는 몫", "덮는 몫 ≥50% 떠 있던 시간", "한 번 피해", "맞힌 수", "예고 가려짐 (원 안 / 화면 안)"], "rows": rows},
        "notes": "사람 봇 miss 20%, 자기 1장 전장 보통, 세로. 패 고르기 first = 첫 장(다른 봇 측정과 같음), counter = 반격 패를 먼저(HH_PROBE_FAVOR). "
                 "화면 = VsTally.VIEW를 영웅 중심에 [추정: 카메라 앞당김 뺌]. 덮는 시간 = 반격 그림 life 끝값과 장판 field_time 중 긴 것 [추정]. "
                 "예고 = WINDUP 중인 적 몸 자리가 반격 원 안 [추정: 띠 끝 아님]. 한 번 피해 = 발동 뒤 1.5초 안 그 기술 id 피해."
    }, ensure_ascii=False, indent=1))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2], sys.argv[3], [tuple(a.split("=", 1)) for a in sys.argv[4:]])
