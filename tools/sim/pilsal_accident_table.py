"""[acc-sum] 줄을 우두머리 × 영웅 표로 (손마다 하나). python -I pilsal_accident_table.py <파일·폴더>..."""
import collections, pathlib, re, sys
sys.stdout.reconfigure(encoding="utf-8")
RX = re.compile(r"\[acc-sum\] stage (\S+) boss (\S+) hero (\S+) hand (\S+) mode (\d) ok (\d+) n (\d+)")
HEROES = [("yi_sun_sin", "순신"), ("gwanggaeto", "광개토"), ("shin_saimdang", "사임당"), ("sejong", "세종")]
seen, tab = set(), collections.defaultdict(lambda: [0, 0])
for a in sys.argv[1:]:
    p = pathlib.Path(a)
    for f in (p.rglob("*") if p.is_dir() else [p]):
        if not f.is_file():
            continue
        for m in RX.finditer(f.read_text(encoding="utf-8", errors="ignore")):
            if m[0] in seen:
                continue
            seen.add(m[0])
            c = tab[(m[4], m[5], m[1], m[2], m[3])]
            c[0] += int(m[6]); c[1] += int(m[7])
for hand, mode in sorted({(k[0], k[1]) for k in tab}):
    print(f"\n손 {hand} · 난이도 {mode}\n| 전장 · 우두머리 | " + " | ".join(n for _, n in HEROES) + " |\n|---|" + "---|" * len(HEROES))
    for st, boss in sorted({(k[2], k[3]) for k in tab if k[:2] == (hand, mode)}):
        cells = []
        for h, _ in HEROES:
            ok, n = tab.get((hand, mode, st, boss, h), (0, 0))
            cells.append(f"{100 * ok / n:.0f}% ({ok}/{n})" if n else "—")
        print(f"| {st} · {boss} | " + " | ".join(cells) + " |")
