"""고른 소리 후보를 묶음에 끼운다 (SoundSlots 자리, 12-24). 자리마다 변형 셋 (높이 0.96·1·1.05배, 잡음 씨앗도 다르게).

  python tools/audio/install_sounds.py skill_drum=a answer_ok=b …     # 고른 자리만
  python tools/audio/install_sounds.py --remove skill_drum            # 빼면 지금 소리로 돌아감
자리: skill_drum answer_ok answer_fail blast bind unbind floor_wet floor_snow heartbeat dial_tick tell_iron tell_water tell_fire tell_wind card_seal
"""
import hashlib
import os
import random
import re
import sys

import numpy as np
import soundfile as sf

import gugak_candidates as gc
import level_bank as lb

R = gc.ROOT
BANK = os.path.join(R, "data/audio/sfx_bank.tres")
DIR = "assets/audio/sfx_new"
# 자리: (후보 이름 앞, 갈래 뒤, 목표 크기 LUFS(묶음 dB까지), 우선순위, 동시 수, 떼 소리인가)
SLOTS = {
    "skill_drum": ("1_skill_drum_%s", -28, 3, 2, True), "answer_ok": ("2_answer_ok_%s", -11, 4, 1, False),
    "answer_fail": ("3_answer_fail_%s", -15, 4, 1, False), "blast": ("4_blast_%s", -17, 4, 2, False),
    "bind": ("5_bind_%s", -20, 4, 1, False), "unbind": ("5_free_%s", -20, 4, 1, False),
    "floor_wet": ("6_wet_%s", -18, 3, 1, False), "floor_snow": ("6_snow_%s", -18, 3, 1, False),
    "heartbeat": ("7_heart_%s", -17, 4, 1, False), "dial_tick": ("8_tick_%s", -34, 1, 2, True),
    "tell_iron": ("9_iron_%s", -18, 3, 1, False), "tell_water": ("9_water_%s", -18, 3, 1, False),
    "tell_fire": ("9_fire_%s", -18, 3, 1, False), "tell_wind": ("9_wind_%s", -18, 3, 1, False),
    "card_seal": ("10_seal_%s", -22, 5, 1, False),
}
MATERIAL = {"a": "a_rope", "b": "b_chain"}
ALPHA = "abcdefghijklmnopqrstuvwxy"


def put(t, field, key, val):
    m = re.search(r"^%s = \{(.*)\}$" % field, t, re.M)
    return t[:m.start()] + '%s = {&"%s": %s, %s}' % (field, key, val, m[1]) + t[m.end():]


def remove(t, slot):
    t = re.sub(r'^\[ext_resource [^\n]*id="new_%s_\d+"\]\n' % slot, "", t, flags=re.M)
    t = re.sub(r'&"%s": \[[^\]]*\], ' % slot, "", t)
    t = re.sub(r'&"%s": -?[\d.]+, ' % slot, "", t)
    t = t.replace('&"%s", ' % slot, "")
    for n in (1, 2, 3):
        for e in ("", ".import"):
            p = os.path.join(R, DIR, "%s_%d.wav%s" % (slot, n, e))
            if os.path.exists(p):
                os.remove(p)
    return t


def import_text(name):
    t = open(os.path.join(R, "assets/audio/sfx/hit_1.wav.import"), encoding="utf-8").read()
    res = "res://%s/%s" % (DIR, name)
    uid = "uid://" + random.choice("bcd"[:2]) + "".join(random.choice(ALPHA + "012345678") for _ in range(12))
    t = re.sub(r'uid="[^"]+"', 'uid="%s"' % uid, t).replace("res://assets/audio/sfx/hit_1.wav", res)
    return re.sub(r"hit_1\.wav-[0-9a-f]{32}", "%s-%s" % (name, hashlib.md5(res.encode()).hexdigest()), t)


def main(args):
    t = open(BANK, encoding="utf-8").read()
    if args[0] == "--remove":
        for s in args[1:]:
            t = remove(t, s)
    else:
        os.makedirs(os.path.join(R, DIR), exist_ok=True)
        picks = dict(a.split("=") for a in args)
        takes = []
        for n in range(3):
            gc.rng = np.random.default_rng(1224 + 100 * n)
            takes.append(gc.build())
        for slot, c in picks.items():
            name, target, prio, mx, crowd = SLOTS[slot]
            key = name % (MATERIAL[c] if slot in ("bind", "unbind") else c)
            t = remove(t, slot)
            louds, ext = [], ""
            for n, k in enumerate((1.0, 0.96, 1.05)):
                f = "%s_%d.wav" % (slot, n + 1)
                x = gc.speed(takes[n][key].astype(float), k)
                sf.write(os.path.join(R, DIR, f), gc.unit(x) * 0.89, gc.R, subtype="PCM_16")
                open(os.path.join(R, DIR, f + ".import"), "w", encoding="utf-8", newline="\n").write(import_text(f))
                louds.append(lb.loud("res://%s/%s" % (DIR, f)))
                ext += '[ext_resource type="AudioStream" path="res://%s/%s" id="new_%s_%d"]\n' % (DIR, f, slot, n + 1)
            i = t.index("\n[resource]")
            t = t[:i].rstrip("\n") + "\n" + ext + t[i:]
            db = target - 10 * np.log10(np.mean([10 ** (v / 10) for v in louds]))
            t = put(t, "sounds", slot, "[%s]" % ", ".join('ExtResource("new_%s_%d")' % (slot, n) for n in (1, 2, 3)))
            t = put(put(put(t, "volume_db", slot, "%.1f" % db), "priority", slot, prio), "max_voices", slot, mx)
            if crowd:
                t = t.replace("crowd = Array[StringName]([", 'crowd = Array[StringName]([&"%s", ' % slot)
            print(slot, key, "%.1f dB" % db)
    open(BANK, "w", encoding="utf-8", newline="\n").write(t)


if __name__ == "__main__":
    main(sys.argv[1:])
