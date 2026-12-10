"""[vs-threat] lines -> per tier / per stage threat, rhythm and sameness tables (markdown).
usage: python -I threat_table.py <dir> [out.json]
"""
import collections, json, math, os, re, statistics as stt, sys
if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8")

# atk fields (defined early)
T, TIER, ID, KD, WU, DMG, R, ANG, LEN, WID, REC, CD, CHAIN, DIST, ON, GW, GN, DASH, HIT, HDMG, WAVE, FOL, CTR, PH, ACT = range(25)
LINE = re.compile(r"\[vs-threat\] game (\S+) miss (\d+)% seed (\d+): (\{.*\})")
ORDER = ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo", "myeongnyang_1597", "yodong_402", "tsushima_1419",
         "chochungdo2_garden", "noryang_1598", "silla_relief_400", "four_garrisons_1443", "mukpodo_garden"]
KO = {"hansan_1592": "한산", "manchuria_395": "만주", "gyeongbokgung_1433": "경복궁", "chochungdo": "초충도",
      "myeongnyang_1597": "명량", "yodong_402": "요동", "tsushima_1419": "대마도", "chochungdo2_garden": "초충도2",
      "noryang_1598": "노량", "silla_relief_400": "신라", "four_garrisons_1443": "4군6진", "mukpodo_garden": "묵포도"}
KIND = ["내려찍기", "사격", "충격파", "부채꼴", "돌진", "끌기", "찌르기"]
TIERS = ["elite", "mid", "boss"]
TKO = {"elite": "정예", "mid": "중장", "boss": "대장", "grunt": "졸병", "other": "기타"}

LINE_A = re.compile(r"\[vs-threat-atk\] game (\S+) miss (\d+)% seed (\d+): (\[.*\])")
LINE_C = re.compile(r"\[vs-threat-cmd\] game (\S+) miss (\d+)% seed (\d+): (\{.*\})")
runs = collections.defaultdict(list)
part = collections.defaultdict(lambda: {"atk": {}, "cmd": {}, "sum": None})
for root, _, files in os.walk(sys.argv[1]):
    for f in files:
        if not f.endswith(".txt") or f == "tag_lines.txt":
            continue
        try:
            txt = open(os.path.join(root, f), encoding="utf-8", errors="replace").read()
        except OSError:
            continue
        for m in LINE.finditer(txt):
            part[(m.group(1).split("/")[0], m.group(2), m.group(3))]["sum"] = json.loads(m.group(4))
        for m in LINE_A.finditer(txt):
            a = json.loads(m.group(4).replace("inf", "1e9"))
            part[(m.group(1).split("/")[0], m.group(2), m.group(3))]["atk"][(a[T], a[ID])] = a
        for m in LINE_C.finditer(txt):
            c = json.loads(m.group(4))
            part[(m.group(1).split("/")[0], m.group(2), m.group(3))]["cmd"][(c["id"], c["wave"], c["t"])] = c
for (st, _, _), d in part.items():
    if d["sum"] is None:
        continue
    r = d["sum"]
    if "atk" not in r:
        r["atk"] = sorted(d["atk"].values(), key=lambda a: a[T])
        r["cmd"] = list(d["cmd"].values())
    runs[st].append(r)

med = lambda xs: stt.median(xs) if xs else float("nan")
pct = lambda a, b: 100.0 * a / b if b else float("nan")
f0 = lambda x: "-" if x != x else f"{x:.0f}"
f1 = lambda x: "-" if x != x else f"{x:.1f}"
f2 = lambda x: "-" if x != x else f"{x:.2f}"


def q(xs, p):
    if not xs:
        return float("nan")
    xs = sorted(xs)
    return xs[min(len(xs) - 1, int(p * len(xs)))]


def cond_entropy(seqs):
    """H(next | prev) bits over all commanders' sequences + share where next == most common next."""
    trans = collections.defaultdict(collections.Counter)
    for s in seqs:
        for a, b in zip(s, s[1:]):
            trans[a][b] += 1
    n = sum(sum(c.values()) for c in trans.values())
    if not n:
        return float("nan"), float("nan")
    h = 0.0
    top = 0
    for c in trans.values():
        tot = sum(c.values())
        top += max(c.values())
        for v in c.values():
            h -= (v / n) * math.log2(v / tot)
    return h, 100.0 * top / n


def tier_stats(rs, tier, stage_filter=None):
    atk = [a for r in rs for a in r["atk"] if a[TIER] == tier]
    cmd = [c for r in rs for c in r["cmd"] if c["tier"] == tier]
    out = {"n_runs": len(rs), "n_atk": len(atk), "n_cmd": len(cmd)}
    if not atk or not cmd:
        return out
    max_hp = med([r["max_hp"] for r in rs])
    on = [a for a in atk if a[ON]]
    out["dmg_pct"] = med([100.0 * a[DMG] / max_hp for a in atk])
    out["dmg_pct_max"] = max(100.0 * a[DMG] / max_hp for a in atk)
    out["hit_rate"] = pct(sum(1 for a in atk if a[HIT] > 0), len(atk))
    out["hit_rate_on"] = pct(sum(1 for a in on if a[HIT] > 0), len(on))
    out["onscreen"] = pct(len(on), len(atk))
    out["wu_med"] = med([a[WU] for a in atk])
    out["wu_p10"] = q([a[WU] for a in atk], 0.1)
    out["wu_p90"] = q([a[WU] for a in atk], 0.9)
    out["wu_lt08"] = pct(sum(1 for a in atk if a[WU] < 0.79), len(atk))
    out["rec_med"] = med([a[REC] for a in atk])
    out["act_med"] = med([a[ACT] for a in atk if a[ACT] > 0])
    out["chain"] = pct(sum(1 for a in atk if a[CHAIN]), len(atk))
    out["overlap"] = pct(sum(1 for a in atk if a[GW] > 0), len(atk))
    out["crowd"] = med([a[GN] for a in atk])
    out["dash_in_wu"] = pct(sum(1 for a in atk if a[DASH]), len(atk))
    # cadence: gaps between consecutive windup starts of the same commander (approx: same run, same id, ordered)
    gaps = []
    for r in rs:
        by = collections.defaultdict(list)
        for a in r["atk"]:
            if a[TIER] == tier:
                by[a[ID]].append(a[T])
        for ts in by.values():
            ts.sort()
            gaps += [b - a for a, b in zip(ts, ts[1:]) if b - a < 20]
    out["gap_med"] = med(gaps)
    out["gap_p10"] = q(gaps, 0.1)
    alive = sum(c["t"] for c in cmd)
    out["apm"] = 60.0 * len(atk) / alive if alive else float("nan")
    # time budget
    for k in ["wu", "rec", "dis", "walk", "idle", "held", "cap", "off"]:
        out["t_" + k] = pct(sum(c[k] for c in cmd), alive)
    out["life"] = med([c["t"] for c in cmd])
    # stand-still TTK: hero max hp / (sum nominal damage / alive time) per commander
    dps = []
    for r in rs:
        by = collections.defaultdict(float)
        for a in r["atk"]:
            if a[TIER] == tier:
                by[a[ID]] += a[DMG]
        lt = collections.defaultdict(float)
        for c in r["cmd"]:
            if c["tier"] == tier:
                lt[c["id"]] += c["t"]
        for k, v in by.items():
            if lt.get(k):
                dps.append(v / lt[k])
    out["ttk"] = max_hp / med(dps) if dps and med(dps) > 0 else float("nan")
    h, top = cond_entropy([c["seq"] for c in cmd])
    out["H"] = h
    out["pred"] = top
    out["kinds"] = collections.Counter(KIND[a[KD]] for a in atk).most_common()
    return out


def run_stats(rs):
    d = collections.Counter()
    db = collections.Counter()
    for r in rs:
        for k, v in r["dmg"].items():
            d[k] += v
        for k, v in r["dmg_boss"].items():
            db[k] += v
        for k, v in r["contact"].items():
            d["contact_" + k] += v
    tot = sum(v for k, v in d.items() if not k.startswith("contact_"))
    totb = sum(db.values())
    low = sum(r["low"]["pre"] + r["low"]["w3"] + r["low"]["boss"] for r in rs)
    tt = sum(r["tt"]["pre"] + r["tt"]["w3"] + r["tt"]["boss"] for r in rs)
    return {"share": {k: pct(d[k], tot) for k in ["grunt", "elite", "mid", "boss", "other"]},
            "share_boss": {k: pct(db[k], totb) for k in ["grunt", "elite", "mid", "boss", "other"]},
            "contact": {k: pct(d["contact_" + k], tot) for k in TIERS},
            "low": pct(low, tt), "low_boss": pct(sum(r["low"]["boss"] for r in rs), sum(r["tt"]["boss"] for r in rs)),
            "low_w3": pct(sum(r["low"]["w3"] for r in rs), sum(r["tt"]["w3"] for r in rs)),
            "hp_min": med([r["hp_min"] for r in rs]), "hp_min_boss": med([r["hp_min_boss"] for r in rs]),
            "win": pct(sum(1 for r in rs if r["res"] == "WIN"), len(rs)),
            "dash_punish": sum(r["dash_punish"] for r in rs), "dashes": sum(r["dashes"] for r in rs),
            "inv_punish": sum(r.get("inv_punish", 0) for r in rs), "invs": sum(r.get("invs", 0) for r in rs),
            **{k: sum(r.get(k, 0) for r in rs) for k in ("sp_sum", "sp_n", "sp_over", "strikes", "co_strikes", "cmd_hits", "pile")},
            "dmg_total_pct": med([100.0 * sum(r["dmg"].values()) / r["max_hp"] for r in rs])}


allr = [r for st in ORDER for r in runs.get(st, [])]
res = {"tiers": {t: tier_stats(allr, t) for t in TIERS}, "stages": {}, "runs": run_stats(allr) if allr else {}}
for st in ORDER:
    if runs.get(st):
        res["stages"][st] = {"run": run_stats(runs[st]), **{t: tier_stats(runs[st], t) for t in TIERS}}

# sameness: attack signature over (kind, radius/len bucket, angle bucket, windup bucket, damage bucket)
sig_users = collections.defaultdict(set)
sig_stages = collections.defaultdict(set)
sig_tier = collections.defaultdict(collections.Counter)
cmd_ids = collections.defaultdict(set)
for st in ORDER:
    for r in runs.get(st, []):
        for a in r["atk"]:
            k = a[KD]
            size = a[LEN] if k in (4, 5, 6) else a[R]
            sig = (KIND[k], int(round(size / 20.0) * 20), int(round(a[ANG] / 10.0) * 10) if k == 3 else 0,
                   round(round(a[WU] / 0.1) * 0.1, 1), int(round(a[DMG] / 5.0) * 5))
            sig_users[sig].add(a[ID])
            sig_stages[sig].add(st)
            sig_tier[sig][a[TIER]] += 1
            cmd_ids[a[TIER]].add(a[ID])
# looser shape-only signature (kind + size bucket 40 + windup bucket 0.2)
loose = collections.defaultdict(set)
loose_st = collections.defaultdict(set)
for st in ORDER:
    for r in runs.get(st, []):
        for a in r["atk"]:
            k = a[KD]
            size = a[LEN] if k in (4, 5, 6) else a[R]
            sig = (KIND[k], int(round(size / 40.0) * 40), int(round(a[ANG] / 30.0) * 30) if k == 3 else 0, round(round(a[WU] / 0.2) * 0.2, 1))
            loose[sig].add(a[ID])
            loose_st[sig].add(st)
res["same"] = {
    "n_sig": len(sig_users), "n_cmd": {t: len(v) for t, v in cmd_ids.items()},
    "shared_sig": sorted([[list(s), len(sig_users[s]), len(sig_stages[s]), dict(sig_tier[s])] for s in sig_users if len(sig_users[s]) > 1],
                         key=lambda x: -x[1])[:25],
    "n_loose": len(loose),
    "loose_top": sorted([[list(s), len(loose[s]), len(loose_st[s])] for s in loose], key=lambda x: -x[1])[:15],
}
kind_all = collections.Counter()
for st in ORDER:
    for r in runs.get(st, []):
        for a in r["atk"]:
            kind_all[(a[TIER], KIND[a[KD]])] += 1
res["kind_mix"] = {t: {k: v for (tt, k), v in kind_all.items() if tt == t} for t in TIERS}

# ---- markdown ----
o = []
o.append(f"runs: {sum(len(v) for v in runs.values())} ({', '.join(KO[s] + ':' + str(len(runs.get(s, []))) for s in ORDER)})\n")
rs_ = res["runs"]
if rs_:
    o.append("## 영웅이 받은 피해 몫 (전체 / 우두머리전)\n")
    o.append("| | 졸병 | 정예 | 중장 | 대장 | 기타 |\n|---|---|---|---|---|---|")
    o.append("| 전체 % | " + " | ".join(f0(rs_["share"][k]) for k in ["grunt", "elite", "mid", "boss", "other"]) + " |")
    o.append("| 우두머리전 % | " + " | ".join(f0(rs_["share_boss"][k]) for k in ["grunt", "elite", "mid", "boss", "other"]) + " |")
    o.append(f"\n체력 40% 아래 시간: 전체 {f1(rs_['low'])}% · 3물결 {f1(rs_['low_w3'])}% · 우두머리전 {f1(rs_['low_boss'])}% · 최저 체력 중앙 {f2(rs_['hp_min'])} (우두머리전 {f2(rs_['hp_min_boss'])}) · 승 {f0(rs_['win'])}% · 받은 피해 합 중앙 {f0(rs_['dmg_total_pct'])}% 최대체력 · 내닫기 끝 0.6초 안 적장에게 맞음 {rs_['dash_punish']}/{rs_['dashes']} 내닫기\n")
o.append("## 등급별 위협·박자 (12전장 합)\n")
cols = [("n_atk", "예고 수", f0), ("apm", "분당 공격", f1), ("gap_med", "같은 적 간격 중앙 s", f1), ("gap_p10", "간격 p10", f1),
        ("wu_med", "예고 중앙 s", f2), ("wu_p10", "예고 p10", f2), ("wu_p90", "예고 p90", f2), ("wu_lt08", "예고<0.8 %", f0),
        ("rec_med", "회복 s", f2), ("act_med", "예고→회복 끝 s", f2), ("dmg_pct", "한 방 % 최대체력", f1), ("dmg_pct_max", "최대 한 방 %", f0),
        ("hit_rate", "맞힘 %", f1), ("hit_rate_on", "화면 안 맞힘 %", f1), ("ttk", "가만히 서면 죽는 s", f0), ("onscreen", "화면 안 예고 %", f0),
        ("overlap", "졸병 예고와 겹침 %", f0), ("crowd", "영웅 220px 안 졸병", f1), ("chain", "이어치기 %", f0), ("dash_in_wu", "예고 중 내닫기 %", f0),
        ("t_wu", "시간: 예고 %", f0), ("t_rec", "회복 %", f0), ("t_walk", "걷기 %", f0), ("t_idle", "서 있기 %", f0), ("t_dis", "기절·묶임 %", f0),
        ("t_held", "사거리 안 막힘 %", f0), ("t_cap", "그중 동시 상한 %", f0), ("t_off", "화면 밖 %", f0), ("life", "산 시간 중앙 s", f0),
        ("H", "다음 공격 엔트로피 bit", f2), ("pred", "가장 흔한 다음 %", f0)]
o.append("| 잣대 | " + " | ".join(TKO[t] for t in TIERS) + " |\n|---|---|---|---|")
for k, name, fm in cols:
    o.append(f"| {name} | " + " | ".join(fm(res['tiers'][t].get(k, float('nan'))) for t in TIERS) + " |")
o.append("\n모양 섞임: " + " / ".join(f"{TKO[t]} " + ", ".join(f"{k} {v}" for k, v in sorted(res['kind_mix'][t].items(), key=lambda x: -x[1])) for t in TIERS))
o.append("\n## 전장별 (대장·중장·정예)\n")
o.append("| 전장 | 승% | 피해 몫 졸/정/중/대 % | 대장전 대장 몫 % | 저체력 % (대장전) | 대장 분당·예고·한방%·맞힘% | 중장 분당·예고·한방%·맞힘% | 정예 분당·예고·한방%·맞힘% | 대장 가만히 죽는 s | 대장 막힘·상한 % |\n|---|---|---|---|---|---|---|---|---|---|")
for st in ORDER:
    s = res["stages"].get(st)
    if not s:
        continue
    r = s["run"]
    def t4(t):
        x = s[t]
        return f"{f1(x.get('apm', float('nan')))}·{f2(x.get('wu_med', float('nan')))}·{f0(x.get('dmg_pct', float('nan')))}·{f0(x.get('hit_rate', float('nan')))}"
    o.append(f"| {KO[st]} | {f0(r['win'])} | {'/'.join(f0(r['share'][k]) for k in ['grunt','elite','mid','boss'])} | {f0(r['share_boss']['boss'])} | {f1(r['low'])} ({f1(r['low_boss'])}) | {t4('boss')} | {t4('mid')} | {t4('elite')} | {f0(s['boss'].get('ttk', float('nan')))} | {f0(s['boss'].get('t_held', float('nan')))}·{f0(s['boss'].get('t_cap', float('nan')))} |")
sm = res["same"]
o.append(f"\n## 같음\n공격 모양 지문(종류·크기20·각10·예고0.1·피해5): {sm['n_sig']}개, 적장 이름 수 {sm['n_cmd']}. 느슨한 지문(종류·크기40·각30·예고0.2): {sm['n_loose']}개.\n")
o.append("| 느슨한 지문 (종류·크기·각·예고) | 쓰는 적장 수 | 전장 수 |\n|---|---|---|")
for s_, n, ns in sm["loose_top"]:
    o.append(f"| {s_} | {n} | {ns} |")
o.append("\n| 같은 지문 (종류·크기·각·예고·피해) | 적장 수 | 전장 수 | 등급 |\n|---|---|---|---|")
for s_, n, ns, tr in sm["shared_sig"][:15]:
    o.append(f"| {s_} | {n} | {ns} | {tr} |")
print("\n".join(o))
if len(sys.argv) > 2:
    json.dump(res, open(sys.argv[2], "w", encoding="utf-8"), ensure_ascii=False, indent=1, default=str)
