"""소리 부탁 기록([snd] 줄, tools/audit/sound_trace.gd)을 게임 규칙대로 다시 섞어 wav와 숫자를 낸다 (소리 점검 12-24).

규칙은 scripts/fx/feedback_audio.gd·sfx_voices.gd와 같다: 최소 간격 → 한 틀 상한 → 목소리 고르기(가로채면 앞 소리가 잘림)
→ 묶음 dB·변형 고름·큰 순간 낮춤 → 버스 → 끝의 한도. 시각은 판 시각 (물리 틱 1/60초).
묶음에 새 칸(trim_db·crowd …)이 없으면 옛 규칙으로 섞으므로, 옛 .tres를 주면 '전'이 된다.

  python tools/audio/mix_trace.py log.txt --bank data/audio/sfx_bank.tres --moments data/audio/big_moments.tres \
      --music assets/audio/music/full/hansan_a.ogg [--from 40 --to 60 --out out.wav] [--stats]
"""
import argparse, ast, os, re
from collections import Counter, defaultdict
import numpy as np
import soundfile as sf

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SR = 44100
SFX_DB, MUSIC_DB, SETTING = -8.0, -14.0, 20 * np.log10(0.8)
KEY_PRIO = 4  # FeedbackAudio.KEY_PRIO


def tres(path):
    t = open(path, encoding="utf-8").read()
    ext = {}
    for m in re.finditer(r"\[ext_resource ([^\]]*)\]", t):
        ext[re.search(r'\bid="([^"]+)"', m[1])[1]] = re.search(r'path="([^"]+)"', m[1])[1]
    body = t[t.index("[resource]"):]
    out = {}
    for m in re.finditer(r"^(\w+) = ", body, re.M):
        i, depth, j = m.end(), 0, m.end()
        while j < len(body):
            c = body[j]
            depth += c in "([{"
            depth -= c in ")]}"
            if c == "\n" and depth == 0:
                break
            j += 1
        s = body[i:j]
        s = re.sub(r'ExtResource\("([^"]+)"\)', lambda x: repr(ext[x[1]]), s)
        s = re.sub(r"Array\[\w+\]\((.*)\)", r"\1", s, flags=re.S)
        s = re.sub(r"Packed\w+Array\(([^)]*)\)", r"[\1]", s)
        s = re.sub(r"Vector2\(([^)]*)\)", r"(\1)", s).replace('&"', '"')
        s = re.sub(r"\btrue\b", "True", re.sub(r"\bfalse\b", "False", s))
        try:
            out[m[1]] = ast.literal_eval(s.strip())
        except (ValueError, SyntaxError):
            out[m[1]] = s
    return out


_wav = {}


def load(res):
    if res not in _wav:
        x, sr = sf.read(os.path.join(ROOT, res.replace("res://", "")), dtype="float32", always_2d=True)
        x = x.mean(axis=1)
        if sr != SR:
            x = np.interp(np.arange(0, len(x), sr / SR), np.arange(len(x)), x).astype(np.float32)
        _wav[res] = x
    return _wav[res]


class Bank:
    def __init__(s, path):
        b = tres(path)
        r = tres(os.path.join(ROOT, b["rich"].replace("res://", "")))["sounds"]
        s.v = {}
        for k in {**b["sounds"], **r}:
            a, c = b["sounds"].get(k, []), r.get(k, [])
            s.v[k] = c if (k in b["rich_replace"] and c) else a + c
        s.db = {**b["volume_db"], **b["rich_db"]}
        s.prio = {**b["priority"], **b["rich_prio"]}
        s.max = {**b["max_voices"], **b["rich_max"]}
        s.layers, s.tonal = b["rich_layers"], b["tonal"]
        s.trim = b.get("trim_db", {})
        s.crowd = set(b.get("crowd", []))
        s.crowd_gap = b.get("crowd_gap", (0.0, 0.0))
        s.stack_pitch, s.stack_db = b.get("stack_pitch", 0.0), b.get("stack_db", 0.0)
        s.stack_time = b.get("stack_time", 0.0)
        s.vary, s.hard_gap = b.get("vary", {}), b.get("hard_gap", {})
        s.pitch_mul = b.get("pitch_mul", {})
        s.limiter = bool(s.trim)  # 끝 한도는 이 손질과 함께 들어왔다


def parse(path):
    ev = []
    for l in open(path, encoding="utf-8", errors="replace"):
        l = re.sub(r"\x1b\[[0-9;]*m", "", l)
        m = re.match(r"\[snd\] ([\d.]+) (\d+) (\S+) (\S+) (\S+) (\S+) (\S+)(?: ([01]))?", l)
        if m:
            ev.append((float(m[1]), int(m[2]), m[3], float(m[4]), float(m[5]), float(m[6]), m[7], m[8] == "1"))
    return ev


def schedule(ev, bank, moments, seed=7, voices_n=12):
    """부탁 → 실제로 난 소리 [시작, 끝(잘림), 종류, 파일, 높이, dB, 부른 곳]와 거른 까닭."""
    rng = np.random.default_rng(seed)
    voices = [None] * voices_n
    last, lastpick, recent = {}, {}, {}
    played, drops, ducks, focus = [], Counter(), [], []
    frame, ftotal, fkinds = -1, 0, Counter()

    def one(t, fr, kind, gap, pitch, db, who, layer=False, key=False):
        nonlocal frame, ftotal, fkinds
        if kind not in bank.v:
            drops["없는 소리:" + kind] += 1
            return
        crowd = kind in bank.crowd and not key
        if crowd and gap > 0:
            gap = max(gap, rng.uniform(*bank.crowd_gap))
        if not key:
            gap = max(gap, bank.hard_gap.get(kind, 0.0))
        if t - last.get(kind, -9) < gap:
            drops["간격"] += 1
            return
        pr, mx = max(bank.prio.get(kind, 1), KEY_PRIO if key else 0), bank.max.get(kind, 0)
        if fr != frame:
            frame, ftotal, fkinds = fr, 0, Counter()
        if pr < 2 and (ftotal >= 5 or fkinds[kind] >= 2):
            drops["한 틀 상한"] += 1
            return
        on = [i for i, v in enumerate(voices) if v and v[1] > t]
        same = [i for i in on if voices[i][2] == kind]
        i = -1
        if mx and len(same) >= mx:
            i = min(same, key=lambda j: voices[j][0])
        else:
            free = [j for j in range(voices_n) if j not in on]
            if free:
                i = free[0]
            else:
                low = [j for j in range(voices_n) if voices[j][7] <= pr]
                if low:
                    i = min(low, key=lambda j: (voices[j][7], voices[j][0]))
        if i < 0:
            drops["자리 없음"] += 1
            return
        if i in on:
            left = voices[i][1] - t
            if left > 0.05:
                drops["앞 소리 잘림:" + voices[i][2]] += 1
            voices[i][1] = t
        if pr < 2:
            ftotal += 1
            fkinds[kind] += 1
        last[kind] = t
        lst = bank.v[kind]
        n = int(rng.integers(len(lst)))
        if len(lst) > 1 and n == lastpick.get(kind):
            n = (n + 1) % len(lst)
        lastpick[kind] = n
        p = rng.uniform(0.99, 1.01) if kind in bank.tonal else rng.uniform(0.94, 1.06) * bank.pitch_mul.get(kind, 1.0)
        gain = SFX_DB + bank.db.get(kind, 0.0) + db
        tr = bank.trim.get(kind, [])
        gain += tr[n] if n < len(tr) else 0.0
        if kind in bank.vary:
            vp, vd = bank.vary[kind]
            p *= rng.uniform(1 - vp, 1 + vp)
            gain += rng.uniform(-vd, vd)
        if crowd and bank.stack_time > 0:
            t0, c = recent.get(kind, (-9, 0))
            c = c + 1 if t - t0 < bank.stack_time else 0
            recent[kind] = (t, c)
            p *= 1 + bank.stack_pitch * ((c + 1) // 2) * (-1 if c % 2 else 1) if c else 1
            gain -= min(c, 3) * bank.stack_db
        p *= pitch
        v = [t, t + len(load(lst[n])) / SR / p, kind, lst[n], p, gain, who, pr, crowd]
        voices[i] = v
        played.append(v)
        if not layer:
            for l in bank.layers.get(kind, []):
                one(t, fr, l[0], 0.0, pitch * l[1], 0.0, who, True)

    before = None
    for t, fr, kind, gap, pitch, db, who, key in ev:
        if before and before[0] == fr and any(l[0] == kind for l in bank.layers.get(before[1], [])):
            continue  # 묶음의 겹은 기록에 따로 적힌다 (여기서는 어미 소리가 났을 때 one이 낸다)
        before = (fr, kind)
        if kind == "focus":  # SfxFocus.hold: gap = 머묾, db = 낮춤
            focus.append((t, db, gap))
        elif kind == "duck":
            ducks.append((t, db, gap))
        elif kind.startswith("moment:"):
            m = moments.get(kind[7:], {})
            for s in [[m["slot"], 0.0]] if m.get("slot") in bank.v else m.get("snd", []):
                one(t, fr, s[0], 0.0, s[2] if len(s) > 2 else 1.0, s[1], kind, key=True)
            if m.get("duck") and m["duck"][0] > 0:  # 게임과 같다: 0 밑이면 아무것도 안 함
                ducks.append((t, m["duck"][0], m["duck"][1]))
            if m.get("focus"):
                focus.append((t, m["focus"][0], m["focus"][1]))
        else:
            one(t, fr, kind, gap, pitch, db, who, key=key or db != 0.0)
    return played, drops, ducks, focus


def envelope(n, t0, marks, attack, release):
    """낮춤 곡선 (선형 배율)."""
    db = np.zeros(n)
    for t, d, hold in marks:
        a = int((t - t0) * SR)
        b, c = a + int(attack * SR), a + int((attack + hold) * SR)
        e = c + int(release * SR)
        if e <= 0 or a >= n:
            continue
        x = np.arange(max(a, 0), min(e, n))
        y = np.interp(x, [a, b, c, e], [0, d, d, 0])
        db[x] = np.maximum(db[x], y)
    return 10 ** (-db / 20)


def limit(x, ceil_db=-1.0, look=0.004, rel=0.1):
    from scipy.ndimage import maximum_filter1d
    c = 10 ** (ceil_db / 20)
    env = maximum_filter1d(np.abs(x), int(look * SR) * 2 + 1)
    need = np.minimum(1.0, c / np.maximum(env, 1e-9))
    g, out, k = 1.0, np.empty_like(need), np.exp(-1 / (rel * SR))
    for i, v in enumerate(need):
        g = v if v < g else 1 - (1 - g) * k if 1 - (1 - g) * k < v else v
        out[i] = g
    return x * out


def mix(played, ducks, focus, bank, music, a, b, music_at=20.0):
    n = int((b - a) * SR)
    main, crowd = np.zeros(n), np.zeros(n)
    for t, end, kind, res, p, gain, _w, _pr, low in played:
        if end <= a or t >= b:
            continue
        x = load(res)
        m = int(len(x) / p)
        x = np.interp(np.arange(m) * p, np.arange(len(x)), x)
        cut = int((end - t) * SR)
        if cut < m:
            x = x[:cut].copy()
            f = min(cut, int(0.005 * SR))
            x[cut - f:] *= np.linspace(1, 0, f)  # 엔진도 끊을 때 짧게 줄인다 (딱 소리 없음)
        s = int((t - a) * SR)
        i, j = max(s, 0), min(s + len(x), n)
        if j > i:
            (crowd if low else main)[i:j] += x[i - s:j - s] * 10 ** ((gain + SETTING) / 20)
    sfx = main + crowd * envelope(n, a, focus, 0.03, 0.25)
    mu = np.zeros(n)
    if music:
        x = np.resize(load(music)[int(music_at * SR):], n)
        mu = x * 10 ** ((MUSIC_DB + SETTING) / 20) * envelope(n, a, ducks, 0.05, 0.4)
    return main, crowd, sfx, mu


def lufs(x):
    import pyloudnorm as pyln
    return pyln.Meter(SR).integrated_loudness(np.asarray(x, float))


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("log")
    ap.add_argument("--bank", default=os.path.join(ROOT, "data/audio/sfx_bank.tres"))
    ap.add_argument("--moments", default=os.path.join(ROOT, "data/audio/big_moments.tres"))
    ap.add_argument("--voices", type=int, default=16, help="Feedback.sfx_voices (12-24 전은 12)")
    ap.add_argument("--music", default="")
    ap.add_argument("--from", dest="a", type=float)
    ap.add_argument("--to", dest="b", type=float)
    ap.add_argument("--out")
    ap.add_argument("--who", action="store_true", help="부른 곳마다 종류")
    o = ap.parse_args()
    bank, moments, ev = Bank(o.bank), tres(o.moments)["moments"], parse(o.log)
    played, drops, ducks, focus = schedule(ev, bank, moments, voices_n=o.voices)
    a = o.a if o.a is not None else ev[0][0]
    b = o.b if o.b is not None else ev[-1][0] + 1
    main, crowd, sfx, mu = mix(played, ducks, focus, bank, o.music, a, b)
    raw = sfx + mu
    over = int((np.abs(raw) > 1).sum())
    y = limit(raw) if bank.limiter else np.clip(raw, -1, 1)
    print(f"부탁 {len(ev)} · 난 것 {len(played)} · 거름 {dict(drops.most_common(14))}")
    print(f"{a:.0f}~{b:.0f}초: 효과 {lufs(sfx):.1f} LUFS · 떼 {lufs(crowd):.1f} · 음악 {lufs(mu):.1f} · 꼭대기 {20*np.log10(np.abs(raw).max()+1e-9):.1f} dB · 1 넘은 표본 {over}")
    times = np.arange(a, b, 0.05)
    act = np.array([sum(1 for v in played if v[0] <= t < v[1]) for t in times])
    print(f"함께 울리는 수: 가운데 {np.median(act):.0f} · 95% {np.percentile(act,95):.0f} · 최대 {act.max()}")
    print("많이 난 종류:", Counter(v[2] for v in played).most_common(20))
    if o.who:
        w = defaultdict(Counter)
        for e in ev:
            w[e[6] if not e[2].startswith("moment:") else e[2]][e[2]] += 1
        for k in sorted(w):
            print(" ", k, dict(w[k]))
    if o.out:
        sf.write(o.out, y.astype(np.float32), SR, subtype="PCM_16")
        print("썼다", o.out)
