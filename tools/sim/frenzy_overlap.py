"""큰 한 방 겹침·광폭 전후 죽음 ([frenzy-run] 줄, tests/frenzy_probe.gd). usage: python frenzy_overlap.py <stage_id> <dir> [...]
겹침 = 큰 한 방 예고가 시작될 때 이미 예고 중인 다른 공격 수 (EnemyAttack.active_windups - 1)."""
import ast, glob, re, sys
from collections import Counter

stage = sys.argv[1]
L = re.compile(r"\[frenzy-run\] %s miss (\d+)%% seed (\d+): died (\S*) death (\S*) killer_big (\S*) frenzy_at (\S*) big (\[.*\])" % re.escape(stage))
runs = {}
for d in sys.argv[2:]:
    for f in glob.glob(d + "/**/*.txt", recursive=True):
        for ln in open(f, encoding="utf-8", errors="ignore"):
            m = L.search(ln)
            if m:
                runs[(int(m[1]), int(m[2]))] = m
out = Counter(); pre = []; post = []
for m in runs.values():
    out["won" if m[3] == "" else ("boss_%s%s" % (m[4], "_big" if m[5] == "true" else "") if m[3] == "boss" else "waves")] += 1
    for fr, w, ov, tier in ast.literal_eval(m[7].replace("true", "True").replace("false", "False")):
        (post if fr else pre).append((w, ov, tier))
print("runs", len(runs), dict(out))
for name, lst in (("before frenzy", pre), ("after frenzy", post)):
    if not lst:
        print(name, "none"); continue
    n = len(lst)
    print("%s: big hits %d, overlap>0 %.0f%%, >=2 %.0f%%, windup %.2f~%.2f" % (name, n, 100 * sum(o > 0 for _, o, _ in lst) / n,
        100 * sum(o >= 2 for _, o, _ in lst) / n, min(w for w, _, _ in lst), max(w for w, _, _ in lst)))
    for t, c in Counter(x for _, _, x in lst).items():
        sub = [x for x in lst if x[2] == t]
        print("   %s n %d overlap>0 %.0f%%" % (t, c, 100 * sum(o > 0 for _, o, _ in sub) / c))
