"""효과음 묶음의 크기 재기·고르기 (소리 점검 12-24).

LUFS = K 가중 뒤 가장 큰 0.4초 (짧은 소리는 0.4초로 채움). 종류마다 변형들의 에너지 평균에 맞추는 dB(trim_db)를 낸다
→ 종류의 평균 크기는 그대로, 파일끼리의 들쭉날쭉만 없앤다. 올림은 +10dB까지, 올린 파일의 꼭대기는 +4dB까지 (효과음 기본이 -8dB라 하나로는 0을 안 넘는다).

  python tools/audio/level_bank.py           # 표
  python tools/audio/level_bank.py --write   # data/audio/sfx_bank.tres의 trim_db를 새로 씀
"""
import re
import sys

import numpy as np
import pyloudnorm as pyln

import mix_trace as mt

PATH = mt.os.path.join(mt.ROOT, "data/audio/sfx_bank.tres")


def loud(res):
    x = mt.load(res).astype(float)
    for f in pyln.Meter(mt.SR)._filters.values():
        x = f.apply_filter(x)
    n = int(0.4 * mt.SR)
    x = np.pad(x, (0, max(n - len(x), 0)))
    c = np.cumsum(np.r_[0, x * x])
    return -0.691 + 10 * np.log10(max(((c[n:] - c[:-n]) / n).max(), 1e-12))


def main():
    bank, trims = mt.Bank(PATH), {}
    rows = []
    for k, files in bank.v.items():
        l = [loud(f) for f in files]
        pks = [20 * np.log10(np.abs(mt.load(f)).max() + 1e-9) for f in files]
        mean = 10 * np.log10(np.mean([10 ** (v / 10) for v in l]))
        t = [round(float(np.clip(mean - v, -10, min(10, max(4 - p, 0)))), 1) for v, p in zip(l, pks)]
        if max(l) - min(l) > 1.5:
            trims[k] = t
        pk = max(p + g for p, g in zip(pks, t))
        rows.append((mean + bank.db.get(k, 0.0), k, len(files), max(l) - min(l), pk + bank.db.get(k, 0.0)))
    if "--write" in sys.argv:
        s = open(PATH, encoding="utf-8").read()
        body = ", ".join('&"%s": %s' % (k, v) for k, v in sorted(trims.items()))
        s = re.sub(r"^trim_db = .*\n", "", s, flags=re.M).rstrip("\n") + "\ntrim_db = {%s}\n" % body
        open(PATH, "w", encoding="utf-8", newline="\n").write(s)
    print("크기(묶음 dB까지) 종류 변형수 변형끼리차이 꼭대기")
    for r in sorted(rows, reverse=True):
        print("%6.1f  %-15s %2d  %4.1f  %5.1f" % r)


if __name__ == "__main__":
    main()
