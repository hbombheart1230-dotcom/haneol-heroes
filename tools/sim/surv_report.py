"""끝없는 싸움 표 (끝없는 바퀴) (tools/sim/surv_sim.gd의 [vs-surv*] 줄): python surv_report.py <로그·txt 폴더나 파일>...
1) 영웅마다 버틴 시간 중앙값·사분위, 5~8분(300~480초) 몫, 2분 전 진 몫, 15분 버팀, 끝 경지, 6·8분 경지, 카드 간격, 바닥난 패.
2) 진단: 겨눔 놓침 몫, 가까운 적 거리, 둘러싸인 몫, 진 판 마지막 맞음 400번의 피해를 적(id:공격)별로."""
import json, re, sys, statistics, pathlib

SURV = re.compile(r"\[vs-surv\] hero (\S+) seed (\d+) miss (\d+) result (\S+) survived ([\d.]+) killed (-?\d+) spawned (-?\d+) "
                  r"recalled (-?\d+) level (\d+) lv6 (\d+) lv8 (\d+) filler (\d+) round (\d+) hp ([\d.]+) dmg ([\d.]+) spd ([\d.]+)(?: healed (\d+) maxhp (\d+) cards_done (-?[\d.]+))?")
LV = re.compile(r"\[vs-surv-lv\] hero (\S+) seed (\d+) miss \d+: ([\d,]*)")
DIAG = re.compile(r"\[vs-surv-diag\] hero (\S+) seed (\d+) miss \d+: aim_miss (\d+)/(\d+) near_dist (\d+) crowded ([\d.]+)")
HITS = re.compile(r"\[vs-surv-hits\] hero (\S+) seed (\d+) miss \d+: (\{.*\})")


def lines(paths):
    seen = set()
    for a in paths:
        p = pathlib.Path(a)
        for f in ([x for x in p.rglob("*") if x.is_file()] if p.is_dir() else [p]):
            for ln in f.read_text(encoding="utf-8", errors="ignore").splitlines():
                i = ln.find("[vs-surv")
                if i >= 0 and ln[i:] not in seen:
                    seen.add(ln[i:])
                    yield ln[i:]


def mm(s):
    return "%d:%02d" % (int(s) // 60, int(s) % 60)


def main():
    games, lvs, diag, hits = {}, {}, {}, {}
    for ln in lines(sys.argv[1:]):
        if m := SURV.search(ln):
            games.setdefault(m[1], []).append(dict(res=m[4], t=float(m[5]), kill=int(m[6]), lv=int(m[9]), lv6=int(m[10]), lv8=int(m[11]), fill=int(m[12]), rnd=int(m[13]), hp=float(m[14]), dmg=float(m[15]), spd=float(m[16]),
                heal=int(m[17] or 0), maxhp=int(m[18] or 0), done=float(m[19] or -1)))
        elif m := LV.search(ln):
            ts = [float(x) for x in m[3].split(",") if x]
            lvs.setdefault(m[1], []).extend(b - a for a, b in zip([0.0] + ts, ts) if b <= 480)
        elif m := DIAG.search(ln):
            d = diag.setdefault(m[1], [0, 0, [], []])
            d[0] += int(m[3]); d[1] += int(m[4]); d[2].append(int(m[5])); d[3].append(float(m[6]))
        elif m := HITS.search(ln):
            h = hits.setdefault(m[1], {})
            for k, v in json.loads(m[3]).items():
                h[k] = h.get(k, 0) + v
    print("| 영웅 | 판 | 가운데 | 25%~75% | 가장 긴 판 | 2분 전 짐 | 40분 안 끝남 | 끝난 바퀴 가운데 (체력·공격·속도 배율) | 가장 먼 바퀴 | 끝 경지 가운데 | 카드 간격 (8분까지) | 바닥난 패 | 회복 (최대 체력 배, 가운데) | 다 익힘 (가운데, 판 수) | 초당 처치 (가운데) |")
    print("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
    for hero, xs in sorted(games.items()):
        xs.sort(key=lambda x: x["t"])
        ts = [x["t"] for x in xs]
        q = statistics.quantiles(ts, n=4) if len(ts) > 1 else [ts[0]] * 3
        n = len(ts)
        mid = xs[n // 2]
        far = max(xs, key=lambda x: x["rnd"])
        gaps = lvs.get(hero, [])
        hx = [x["heal"] / x["maxhp"] for x in xs if x.get("maxhp")]
        dn = sorted(x["done"] for x in xs if x.get("done", -1) >= 0)
        print("| %s | %d | %s | %s~%s | %s | %d%% | %d | %d (×%.1f ×%.2f ×%.2f) | %d | %d | %s | %d | %s | %s | %.1f |" % (
            hero, n, mm(statistics.median(ts)), mm(q[0]), mm(q[2]), mm(ts[-1]),
            round(100 * sum(1 for t in ts if t < 120) / n), sum(1 for x in xs if x["res"] == "TIMEOUT"),
            mid["rnd"], mid["hp"], mid["dmg"], mid["spd"], far["rnd"], statistics.median(x["lv"] for x in xs),
            "%.0f초" % statistics.median(gaps) if gaps else "-", sum(x["fill"] for x in xs),
            "×%.1f" % statistics.median(hx) if hx else "-", "%s (%d)" % (mm(statistics.median(dn)), len(dn)) if dn else "- (0)",
            statistics.median(x["kill"] / max(x["t"], 1.0) for x in xs)))
    print()
    print("| 영웅 | 겨눔 놓침 (곁에 적 있을 때) | 가까운 적 거리 중앙 | 둘러싸임 (3+ 곁) | 진 판 피해 위 셋 (적 id:공격) |")
    print("|---|---|---|---|---|")
    for hero in sorted(games):
        d = diag.get(hero, [0, 0, [0], [0.0]])
        h = hits.get(hero, {})
        tot = sum(h.values()) or 1
        top = ", ".join("%s %d%%" % (k, round(100 * v / tot)) for k, v in sorted(h.items(), key=lambda kv: -kv[1])[:3])
        print("| %s | %.0f%% | %.0f | %.0f%% | %s |" % (hero, 100 * d[0] / max(d[1], 1), statistics.median(d[2]),
              100 * statistics.median(d[3]), top or "-"))


if __name__ == "__main__":
    main()
