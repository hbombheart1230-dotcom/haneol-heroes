"""손 여섯 패널 표 (12-22, docs/design/player_panel.md 16절): 내려받은 아티팩트 폴더들에서 [vs-game]·[bot] 줄을 읽어 대장×손 표를 만든다.
쓰기: python -I tools/sim/panel_table.py <runs.tsv> <아티팩트 뿌리> [--allow-mixed]   (runs.tsv 줄 = 실행 id <탭> 대장 이름 <탭> 손 <탭> 덧말; 읽는 손은 reader70 / reader100)   ·   시험: --selftest
섞인 것은 거부한다 (astra 12-23 8번): 봇 판(ver)·손 값이 칸마다 다르거나, 한 씨앗의 [vs-game]과 [bot]이 다른 로그 조각에서 왔거나, 같은 씨앗이 두 조각에 있으면
표를 내지 않고 끝낸다. 옛 자료를 일부러 볼 때만 --allow-mixed (표 머리에 '섞임'을 적는다).
읽는 것은 실행마다 <뿌리>/<id>/**/*.txt (tag_lines.txt·merged 제외 — 조각 로그만, 판 줄이 두 번 세이지 않게)."""
import json, os, re, sys
from collections import defaultdict

HANDS = ["mash", "sloppy", "human", "reader70", "reader100", "dashfirst", "dashsave", "good", "machine"]  # 12-23부터 표는 human·reader·dashfirst·dashsave·good (mash·machine은 달라고 할 때만)
READ_P = {"reader70": 0.7, "reader100": 1.0}  # 읽는 손은 읽을 확률마다 다른 손 (astra 2차): runs.tsv 손 칸에 reader70 / reader100으로 적는다
SEEDS = [11 + 7 * k for k in range(12)]
FLOOR = ("stage:poison", "stage:fire", "stage:frenzy_ring")
VS = re.compile(r'\[vs-game\] (?:game )?(\S+) miss 0% seed (\d+): (\w+) total ([\d.]+), boss_at ([\d.-]+), boss ([\d.]+), hp (-?\d+)/(\d+), taken (\d+)')
BOT = re.compile(r'\[bot\] \S+ miss 0 seed (\d+): (.*?) \| (\{.*\})\s*$')
DET = re.compile(r'\[vs-det-check\] seed (\d+) miss \d+: (\w+)')


def load(root):
    """판 = 씨앗마다 첫 줄 ([vs-game]과 [bot]은 같은 조각 로그에서 차례로 나오는 짝만). dup = 같은 씨앗이 또 나온 수 (같은 씨앗 시험이 아니면 0이어야 함)."""
    games, det = {}, {}
    games['_dup'] = 0
    games['_mix'] = []
    for dp, _, fs in os.walk(root):
        if 'merged' in dp:
            continue
        for f in fs:
            if not f.endswith('.txt') or f in ('tag_lines.txt', 'summary.txt'):
                continue
            src = os.path.join(dp, f)
            for line in open(src, encoding='utf-8', errors='replace'):
                line = re.sub(r'\x1b\[[0-9;]*m', '', line)
                m = VS.search(line)
                if m:
                    g = games.setdefault(int(m.group(2)), {})
                    if g.get('src', src) != src:
                        games['_mix'].append("씨앗 %s: 두 조각 (%s · %s)" % (m.group(2), g['src'], src))
                    if 'result' not in g:
                        g['src'] = src
                        win = m.group(3) == 'WIN'
                        g.update(result=m.group(3), boss_s=float(m.group(6)), hp=max(int(m.group(7)), 0) if win else 0, hpmax=int(m.group(8)), taken=int(m.group(9)))
                    else:
                        games['_dup'] += 1
                    continue
                m = BOT.search(line)
                if m:
                    g = games.setdefault(int(m.group(1)), {})
                    if g.get('src', src) != src:
                        games['_mix'].append("씨앗 %s: [vs-game]과 [bot]이 다른 조각 (%s · %s)" % (m.group(1), g['src'], src))
                    if 'bot' not in g:
                        g['src'] = src
                        g['bot'] = json.loads(m.group(3)); g['head'] = m.group(2)
                    continue
                m = DET.search(line)
                if m:
                    det[int(m.group(1))] = m.group(2)
    return games, det


def is_pilsal(k):
    """필살 피해 (tests/bot_attr.gd is_pilsal과 같은 뜻): 마지막 타 · 늦은 타 · 필살이 뿌린 것 (침·도토리·불)."""
    return k.endswith(':필살') or ':필살(' in k or k.startswith('stage:pilsal')


def hands(row):
    """그 대장에 있는 손: 표 차례, 그 뒤에 한 칸 실험 손 (손@덮어쓴 칸)."""
    return [h for h in HANDS if h in row] + sorted(h for h in row if h not in HANDS)


def mean(xs):
    xs = list(xs)
    return sum(xs) / len(xs) if xs else 0.0


def cell(games, hand, det_run=False):
    dup = games.pop('_dup', 0)
    mix = games.pop('_mix', [])
    gs = [g for g in games.values() if 'result' in g and 'bot' in g]
    n = len(gs)
    if n == 0:
        return None
    bad = []
    if sorted(games.keys()) != SEEDS or n != len(SEEDS):
        bad.append("씨앗 %d/12" % n)
    if dup and not det_run:
        bad.append("겹친 줄 %d" % dup)
    if hand == 'reader':
        mix.append("reader는 읽을 확률을 밝혀 적는다 (reader70 / reader100)")
    base, _, over = hand.partition('@')  # 한 칸만 바꾼 실험 손: '손@덮어쓴 칸' (예 dashfirst@dash_atk=full) — [bot] 줄의 over= 와 같아야 한다
    for g in gs:
        if ("bot=%s " % ('reader' if base in READ_P else base)) not in g['head'] + " " or not re.search(r'over=%s(\+|$| )' % re.escape(over or 'none'), g['head']):
            bad.append("손·덮어쓰기 다름")
            break
    b = [g['bot'] for g in gs]
    rp = sorted(set(x.get('pilsal', {}).get('read_p', -1) for x in b))
    if hand in READ_P and rp != [READ_P[hand]]:
        mix.append("읽을 확률이 %s가 아님: %s" % (READ_P[hand], rp))
    sv = [x.get('pilsal', {}).get('solve') for x in b]
    lost = [g for g in gs if g['result'] == 'LOSE']
    kill = defaultdict(int)   # 진 판에서 받은 피해, 공격별
    last = defaultdict(int)
    allhit = defaultdict(int)
    for g in gs:
        for k, v in g['bot'].get('by_attack', {}).items():
            allhit[k] += v.get('hit', 0)
    for g in lost:
        for k, v in g['bot'].get('by_attack', {}).items():
            kill[k] += v.get('dmg', 0)
        last[g['bot'].get('last_hit', '?')] += 1
    tot_kill = sum(kill.values()) or 1
    top = sorted(kill.items(), key=lambda kv: -kv[1])[:2]
    if len(set(re.search(r'bot=\S+ parts=\S+', g['head']).group(0) if re.search(r'bot=\S+ parts=\S+', g['head']) else g['head'] for g in gs)) > 1:
        mix.append("손 값이 판마다 다름")
    ps = [x.get('pilsal', {}) for x in b]
    per = all('per' in q for q in ps)  # 창마다 센 풀이 (12-23부터) — 없으면 옛 셈 (판에 안 창이 하나라도 있으면 그 판의 성공을 모두 '알고 풂')
    okp = lambda q: q.get('ok', 0) + q.get('c_ok', 0)
    pil_hits = sum(v.get('hit', 0) for x in b for k, v in x.get('by_attack', {}).items() if is_pilsal(k))
    hits = sum(x['hits'] for x in b)
    # 바닥 틱 (늪·불길·광폭 고리, 한 번에 1~5 피해)은 따로 센다 (12-23: 소다 '분당 10~14번'의 9할이 이것이었다)
    fl_hit = sum(v.get('hit', 0) for x in b for k, v in x.get('by_attack', {}).items() if k in FLOOR)
    fl_dmg = sum(v.get('dmg', 0) for x in b for k, v in x.get('by_attack', {}).items() if k in FLOOR)
    has_fl = all('floor' in x for x in b)
    fl_fz = sum(h.get('fz', 0) for x in b for k, h in x.get('floor', {}).get('hit', {}).items() if k in FLOOR) if has_fl else 0
    fl_pre = (fl_hit - fl_fz) if has_fl else 0
    vers = sorted(set(re.search(r'ver=(\d+)', g['head']).group(1) if re.search(r'ver=(\d+)', g['head']) else '2' for g in gs))
    s_pre, s_fz = sum(x.get('s_pre', 0) for x in b), sum(x.get('s_fz', 0) for x in b)
    unknown = sum(v for k, v in allhit.items() if k == 'other' or k.startswith('?:') or k.endswith(':?'))
    return dict(n=n, win=sum(g['result'] == 'WIN' for g in gs), timeout=sum(g['result'] == 'TIMEOUT' for g in gs),
        secs=mean(g['boss_s'] for g in gs), hits=(hits - fl_hit) / n, fl_dmg=fl_dmg / n, fl_hit=fl_hit / n, has_fl=has_fl, vers=vers, hp=mean(100.0 * g['hp'] / max(g['hpmax'], 1) for g in gs),
        top=[(k, 100.0 * v / tot_kill) for k, v in top], last=sorted(last.items(), key=lambda kv: -kv[1])[:2],
        win_n=sum(p.get('windows', 0) for p in ps), known=sum(p.get('known', 0) for p in ps), went=sum(p.get('went', 0) for p in ps),
        ok_blind=sum(q['per']['blind_ok'] for q in ps) if per else sum(okp(q) for q in ps if q.get('known', 0) == 0),
        ok_known=sum(q['per']['known_ok'] for q in ps) if per else sum(okp(q) for q in ps if q.get('known', 0) > 0), pil_hits=pil_hits, per=per, mix=mix,
        fail_known=sum(q['per']['known_fail'] for q in ps) if per else None, cut_known=sum(q['per']['known_none'] for q in ps) if per else None,
        blind=[sum(q['per'][k] for q in ps) for k in ('blind_ok', 'blind_fail', 'blind_none')] if per else None,
        still=(sum(q.get('still_hold', 0) for q in ps), sum(q.get('still_release', 0) for q in ps)),
        solve=[sum(s[i] for s in sv) for i in range(3)] if all(sv) else None, grog=grog(b),
        cut=cuts(b), bad=bad, wins=[g['result'] == 'WIN' for _, g in sorted(games.items()) if 'result' in g],
        ok=sum(p.get('ok', 0) + p.get('c_ok', 0) for p in ps), fail=sum(p.get('fail', 0) + p.get('c_miss', 0) for p in ps),
        kind=(ps[0].get('kind', '?') if ps else '?'),
        pre_pm=60.0 * (sum(x.get('hits_pre', 0) for x in b) - fl_pre) / s_pre if s_pre > 0 else 0.0,
        fz_pm=60.0 * (sum(x.get('hits_fz', 0) for x in b) - fl_fz) / s_fz if s_fz > 0 else None, fz_s=s_fz / n,
        walk=sum(x['walk'] for x in b), walk_ok=sum(x['walk_ok'] for x in b), walk_fb=sum(x['walk_fb'] for x in b), walk_hit=sum(x['walk_hit'] for x in b), walk_nd=sum(x.get('walk_nodash', 0) for x in b), threat=sum(x['threat'] for x in b), seen=sum(x['seen'] for x in b),
        missed=sum(x.get('missed', 0) for x in b), dash=sum(x['dash_all'] for x in b) / n, panic=sum(x.get('panic', 0) for x in b),
        ctr=sum(x['ctr_cast'] for x in b) / n, ctr_open=sum(x['ctr_open'] for x in b) / n,
        same=sum(x.get('attr_same', 0) for x in b), diff=sum(x.get('attr_diff', 0) for x in b), unknown=unknown, allhits=hits,
        hps=[round(100.0 * g['hp'] / max(g['hpmax'], 1)) for _, g in sorted(games.items()) if 'result' in g])


def cuts(b):
    """큰 필살이 판정(답함·못 함) 없이 닫힌 창 (BotPilsalLog, 12-23). 셈이 없는 옛 실행이면 None."""
    if not all('pilsal_cut' in x for x in b):
        return None
    why = defaultdict(int)
    for x in b:
        for k, v in x['pilsal_cut'].get('why', {}).items():
            why[k] += v
    full = sum(1 for x in b for q in x['pilsal_cut'].get('cuts', []) if q[2] == 'stagger' and q[5] >= 0.9 or q[2] == 'stagger' and q[6] > 0)
    return dict(games=sum(1 for x in b if x['pilsal_cut'].get('cut', 0) > 0), n=sum(x['pilsal_cut'].get('n', 0) for x in b),
        cut=sum(x['pilsal_cut'].get('cut', 0) for x in b), why=dict(why), stag_in=sum(x['pilsal_cut'].get('stag_in', 0) for x in b), full=full)


def grog(b):
    if not all('groggy' in x for x in b):
        return None
    out = dict(n=defaultdict(int), hp=defaultdict(float), big=0, dash_in=0, stack=0, gap=[0.0, 0])
    for x in b:
        q = x['groggy']
        for k, v in q['n'].items():
            out['n'][k] += v
        for k, v in q['hp'].items():
            out['hp'][k] += v
        for k in ('big', 'dash_in', 'stack'):
            out[k] += q[k]
        out['gap'][0] += q['gap'][0]; out['gap'][1] += q['gap'][1]
    return out


def read(c, drop=-1):
    """손 하나의 읽기 (16.4): 쉬움 / 알맞음 / 어려움. drop = 뺄 판 번호 (한 씨앗 빼고도 같은지 볼 때)."""
    wins = [w for i, w in enumerate(c['wins']) if i != drop]
    hps = [h for i, h in enumerate(c['hps']) if i != drop]
    w = sum(wins) * 12.0 / max(len(wins), 1)
    if w >= 11 and mean(hps) >= 60:
        return '쉬움'
    if w <= 5:
        return '어려움'
    return '알맞음'


FOUR = ["human", "reader70", "dashfirst", "dashsave", "good"]  # 판정에 쓰는 손 (12-23 메인: 다섯, 이름은 옛 그대로)


def _vote(votes):
    for v in ('쉬움', '알맞음', '어려움'):
        if votes.count(v) >= 3:
            return v
    return '갈림'


def verdict(row):
    """사람 닮은 손 넷이 모두 온전할 때만 판정. 반환 (판정, 손별 읽기, 한 씨앗을 빼도 같은가)."""
    if any(not row.get(h) or row[h]['bad'] for h in FOUR):
        return '판정 없음 (칸 불완전)', [], False
    votes = [read(row[h]) for h in FOUR]
    v = _vote(votes)
    steady = all(_vote([read(row[h], d) for h in FOUR]) == v for d in range(12))
    return v, votes, steady


def readers(table, order):
    """사람 손과 읽는 손 (70% · 100%)의 차이, 대장마다. 답 풀이 틱 (걷는 / 서서 기다린 / 기다리며 낸 탭)도 여기."""
    if not any(h in table[boss] for boss in order for h in READ_P):
        return
    print("\n## 안내 글을 읽으면 달라지나 (human → reader70 → reader100: 이김 · 끝 체력% · 안 창/창 · 알고 풂 · 못 풂 · 필살에 맞음)")
    for boss in order:
        r = table[boss]
        one = lambda c: "%d/%d · %.0f%% · %d/%d · %d · %d · %d" % (c['win'], c['n'], c['hp'], c['known'], c['win_n'], c['ok_known'], c['fail'], c['pil_hits'])
        note = " — 읽기 효과 없음 (돌진 반격)" if any(r[h]['kind'] == 'counter' for h in READ_P if h in r) else ""
        print("- %s: %s%s" % (boss, " → ".join("%s %s" % (h, one(r[h])) for h in ["human", "reader70", "reader100"] if h in r), note))
    print("\n## 답 풀이 틱 (걷는 틱 / 서서 기다린 틱 / 기다리며 낸 탭 — 치지 않는 답: 낙관·침·대숲·올가미·봉화)")
    for boss in order:
        cs = ["%s %d/%d/%d" % (h, *table[boss][h]['solve']) for h in hands(table[boss]) if table[boss].get(h) and table[boss][h]['solve']]
        print("- %s: %s" % (boss, " | ".join(cs) if cs else "셈 없음"))


def groggy(table, order):
    """무력화를 어디서 얻었나 (BotGroggyLog): 판당 수와 그동안 깎인 대장 체력 몫, 까닭별. 기세 칸: 큰 수가 친 수 가운데 읽기 창 안에 내닫은 수 · 칸이 찬 수."""
    if not any(c.get('grog') for boss in order for c in table[boss].values()):
        return
    print("\n## 무력화 (판당 수 · 그동안 깎인 대장 체력 몫) — momentum 기세 · answer 필살 답 · dodge_last 필살 마지막 칼 피함 · banner 군기 · other · stagger 휘청(배율 없음) | 기세 칸: 큰 수 친 수/판 · 읽기 창 안 내닫기 · 칸 참 · 칠 때 내닫은 지 평균 초")
    for boss in order:
        for h in hands(table[boss]):
            g = table[boss].get(h, {}).get('grog')
            if not g:
                continue
            n = table[boss][h]['n']
            src = " · ".join("%s %.1f번 %.0f%%" % (k, g['n'].get(k, 0) / n, 100.0 * g['hp'].get(k, 0) / n) for k in ["momentum", "answer", "dodge_last", "banner", "other", "stagger"] if g['n'].get(k))
            print("- %s %s: %s | 큰 수 %.1f · 창 안 내닫기 %.1f · 칸 참 %.1f · 평균 %.2f초" % (boss, h, src or "없음", g['big'] / n, g['dash_in'] / n, g['stack'] / n, g['gap'][0] / max(g['gap'][1], 1)))


def spread(table, order):
    """손 사이 벌어짐 (12-23 메인: 사용자는 한 가지 손일 뿐 — 판정은 한 손이 아니라 벌어짐으로): 다섯 손의 이김·끝 체력의 가장 낮은 손~높은 손."""
    print("\n## 손 사이 벌어짐 (human·reader70·dashfirst·dashsave·good)")
    print("| 대장 | 이김 가장 적은 손 ~ 많은 손 | 벌어짐 (판) | dashfirst 빼고 | 끝 체력% 낮은 손 ~ 높은 손 |")
    print("|---|---|---|---|---|")
    for boss in order:
        r = [(h, table[boss][h]) for h in FOUR if table[boss].get(h)]
        if len(r) < 2:
            continue
        lo, hi = min(r, key=lambda x: x[1]['win']), max(r, key=lambda x: x[1]['win'])
        r2 = [x for x in r if x[0] != 'dashfirst']
        lo2, hi2 = min(r2, key=lambda x: x[1]['win']), max(r2, key=lambda x: x[1]['win'])
        hl, hh = min(r, key=lambda x: x[1]['hp']), max(r, key=lambda x: x[1]['hp'])
        print("| %s | %s %d ~ %s %d | %d | %d (%s %d ~ %s %d) | %s %.0f ~ %s %.0f |" % (boss, lo[0], lo[1]['win'], hi[0], hi[1]['win'], hi[1]['win'] - lo[1]['win'],
            hi2[1]['win'] - lo2[1]['win'], lo2[0], lo2[1]['win'], hi2[0], hi2[1]['win'], hl[0], hl[1]['hp'], hh[0], hh[1]['hp']))


def selftest():
    """섞임 거부 시험 (가짜 판): reader70 칸에 100% 판이 끼면 거부, 손 이름 reader만으로는 거부, 맞으면 통과."""
    def games(ps):
        g = {'_dup': 0, '_mix': []}
        for k, p in enumerate(ps):
            g[SEEDS[k]] = dict(result='WIN', boss_s=60.0, hp=50, hpmax=100, taken=5, src='a', head='bot=reader parts=x+ver=5+over=none',
                bot=dict(hits=1, walk=0, walk_ok=0, walk_fb=0, walk_hit=0, threat=0, seen=0, dash_all=0, ctr_cast=0, ctr_open=0,
                    pilsal=dict(read_p=p, kind='counter', solve=[1, 2, 3], per=dict(known_ok=0, known_fail=0, known_none=0, blind_ok=0, blind_fail=0, blind_none=0))))
        return g
    assert not cell(games([0.7] * 12), 'reader70')['mix']
    assert cell(games([0.7] * 12), 'reader70')['solve'] == [12, 24, 36]
    assert cell(games([0.7] * 11 + [1.0]), 'reader70')['mix']
    assert cell(games([1.0] * 12), 'reader70')['mix']
    assert not cell(games([1.0] * 12), 'reader100')['mix']
    assert cell(games([0.7] * 12), 'reader')['mix']
    assert cell(games([0.7] * 12), 'human')['bad']
    assert cell(games([0.7] * 12), 'reader70@dash_atk=full')['bad']  # 덮어쓴 칸이 줄과 다름
    g = games([0.7] * 12)
    for k in SEEDS:
        g[k]['bot']['pilsal']['per'].update(known_fail=1, known_none=2)
    c = cell(g, 'reader70')
    assert (c['fail_known'], c['cut_known']) == (12, 24)  # 못 풂과 끊김은 따로 (astra 3차)
    print("selftest ok")


def main():
    sys.stdout.reconfigure(encoding='utf-8')
    if '--selftest' in sys.argv:
        return selftest()
    runs, root = sys.argv[1], sys.argv[2]
    allow = '--allow-mixed' in sys.argv[3:]
    table = defaultdict(dict)
    order = []
    dets = {}
    for line in open(runs, encoding='utf-8'):
        p = line.rstrip('\n').split('\t')
        if len(p) < 3 or p[0].startswith('#'):
            continue
        games, det = load(os.path.join(root, p[0]))
        c = cell(games, p[2], bool(det))
        if p[1] not in order:
            order.append(p[1])
        if p[2] in table[p[1]]:
            sys.exit("같은 대장·손이 두 번: %s %s" % (p[1], p[2]))
        if c:
            c['run'] = p[0]
            table[p[1]][p[2]] = c
        if det:
            dets[(p[1], p[2])] = det
    allv = sorted(set(v for boss in order for c in table[boss].values() for v in c['vers']))
    mixed = ["%s/%s: %s" % (boss, h, m) for boss in order for h, c in table[boss].items() for m in c['mix']]
    if len(allv) > 1:
        mixed.append("봇 판이 섞임: " + " · ".join("v" + v for v in allv))
    if len(set(c['per'] for boss in order for c in table[boss].values())) > 1:
        mixed.append("창마다 센 풀이가 있는 실행과 없는 실행이 섞임")
    if mixed and not allow:
        sys.exit("섞인 자료라 표를 내지 않음 (--allow-mixed로만):\n" + "\n".join(mixed[:20]))
    if mixed:
        print("**섞임 (--allow-mixed)**: " + "; ".join(mixed[:6]) + "\n")
    print("봇 판: %s (2 = 첫 표의 봇, 3 = 2 + 불 예고·광폭 고리를 보는 눈, 4 = 12-23 astra 1차로 고친 봇: 답 풀이에 사람 한계·한 엄지·mash 탭 길, 5 = 4 + astra 2차: 걷는 동안만 한 엄지·읽는 손은 1초 뒤에야 안 창, 6 = 5 + 답 물체로 걷는 동안 내닫아 치기 없음, 7 = 6 + 광폭 고리를 사람처럼 비킴·오시와케 되받아치기, 8 = 7 + 바닥 눈). reader70·reader100 = 읽는 손 (안내 글을 70%% / 100%%로 알아들음). 맞은 수·분당 맞음은 큰 타만 — 바닥 틱(늪·불길·광폭 고리)은 따로 칸. '*' = 바닥 셈이 없는 옛 실행이라 분당 맞음에 바닥 틱이 섞임.\n" % " · ".join("v" + v for v in allv))
    print("| 대장 | 손 | 판 | 이김 | 싸움 초 | 큰 타 맞은 수 | 바닥 틱 피해/판 (번) | 끝 체력% (지면 0) | 분당 큰 타 광폭 전/후 | 무엇에 졌나 (진 판 피해 몫 위 둘) | 필살: 창 / 안 창 / 모르고 풂 / 알고 풂 / 못 풂 / 필살에 맞음 (마지막 타·늦은 타·침·도토리·불) | 안 창: 풂 · 못 풂 · 판정 없이 끊김 // 모른 창: 풂 · 못 풂 · 끊김 |")
    print("|---|---|---|---|---|---|---|---|---|---|---|---|")
    for boss in order:
        for h in hands(table[boss]):
            c = table[boss].get(h)
            if not c:
                continue
            top = " · ".join("%s %d%%" % (k, v) for k, v in c['top']) or "-"
            fz = "%.1f / %s%s" % (c['pre_pm'], ("%.1f" % c['fz_pm']) if c['fz_pm'] is not None else "-", "" if c['has_fl'] else " *")
            note = " — 읽기 효과 없음 (돌진 반격은 읽어도 할 행동이 없음)" if h in READ_P and c['kind'] == 'counter' else ""
            print("| %s | %s | %d%s | %d%s | %.0f | %.1f | %.1f (%.1f) | %.0f | %s | %s | %d / %d / %d / %d / %d / %d (%s)%s | %s |" % (boss, h, c['n'],
                (" !! " + ", ".join(c['bad'])) if c['bad'] else "", c['win'],
                (" (끊김 %d)" % c['timeout']) if c['timeout'] else "", c['secs'], c['hits'], c['fl_dmg'], c['fl_hit'], c['hp'], fz, top,
                c['win_n'], c['known'], c['ok_blind'], c['ok_known'], c['fail'], c['pil_hits'], c['kind'], note,
                ("%d · %d · %d // %d · %d · %d" % (c['ok_known'], c['fail_known'], c['cut_known'], *c['blind'])) if c['per'] else "-"))
    spread(table, order)
    readers(table, order)
    groggy(table, order)
    print("\n## 읽기 (16.4)")
    for boss in order:
        v, votes, steady = verdict(table[boss])
        hp4 = mean(table[boss][h]['hp'] for h in FOUR if table[boss].get(h))
        print("- %s: **%s**%s (human·reader70·dashfirst·dashsave·good = %s) · 판정 손 끝 체력 평균 %.0f%% · mash 이김 %s · machine 이김 %s" % (boss, v,
            "" if not votes else (" (한 씨앗 빼도 같음)" if steady else " (한 씨앗 빼면 바뀜)"), "·".join(votes), hp4,
            ("%d/%d" % (table[boss]['mash']['win'], table[boss]['mash']['n'])) if table[boss].get('mash') else "-",
            ("%d/%d" % (table[boss]['machine']['win'], table[boss]['machine']['n'])) if table[boss].get('machine') else "-"))
    print("\n## 큰 필살이 판정 없이 끝남 (끊긴 판 / 판 · 끊긴 창 / 큰 창 · 까닭 · 창 동안 휘청이 난 창)")
    for boss in order:
        cs = ["%s %d/%d판 · %d/%d창%s · 휘청 %d창" % (h, q['games'], table[boss][h]['n'], q['cut'], q['n'],
            (" (" + ", ".join("%s %d" % kv for kv in sorted(q['why'].items())) + ")") if q['why'] else "", q['stag_in'])
            for h in hands(table[boss]) for q in [table[boss].get(h, {}).get('cut')] if q]
        print("- %s: %s" % (boss, " | ".join(cs) if cs else "셈 없음 (옛 실행)"))
    print("\n## 상식 시험 (16.3)")
    for boss in order:
        r = table[boss]
        hp = {h: r[h]['hp'] for h in r}
        chain = [h for h in ["machine", "good", "human", "sloppy", "mash"] if h in hp]
        flips = ["%s %.0f < %s %.0f" % (a, hp[a], b2, hp[b2]) for a, b2 in zip(chain, chain[1:]) if hp[a] < hp[b2] - 10]
        walks = " ".join("%s %d/%d·바꿈 %d·안 %d·내닫기 없어 걸음 %d(맞을 예고 %d)" % (h, r[h]['walk_ok'], r[h]['walk'], r[h]['walk_fb'], r[h]['walk_hit'], r[h]['walk_nd'], r[h]['threat']) for h in hands(r))
        hab = " ".join("%s 내닫기 %.1f 반격 %.1f/%.1f 놓침 %d/%d 겁 %d" % (h, r[h]['dash'], r[h]['ctr'], r[h]['ctr_open'], r[h]['missed'], r[h]['seen'], r[h]['panic']) for h in hands(r))
        attr = sum(r[h]['diff'] for h in r), sum(r[h]['allhits'] for h in r), sum(r[h]['unknown'] for h in r)
        print("- %s: 차례 %s | 걷기 끝까지/시작·내닫기로 바꿈·끝날 때 아직 안 %s | %s | 붙이기 어긋남 %d/%d, 모름 %d" % (boss, "지킴" if not flips else "뒤집힘: " + "; ".join(flips), walks, hab, attr[0], attr[1], attr[2]))
    for k, d in dets.items():
        print("- 같은 씨앗 두 번 %s/%s: same %d / %d" % (k[0], k[1], sum(v == 'same' for v in d.values()), len(d)))


if __name__ == '__main__':
    main()
