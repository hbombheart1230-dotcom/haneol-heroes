"""대장전 이김 판정 (12-25 메인): 주인 영웅은 자기 전장 대장에게 셋에 둘 이상 이겨야 한다 (12판 8승과 같은 잣대). 원정은 보고만.
대장전 길이(초)는 가운데값 한 칸으로 적는다: 옛 시뮬의 판 길이 띠를 대신해 눈으로 본다 (판정에는 안 넣음).

옛 대장 시뮬(tests/test_*_bosses_sim.gd)의 완벽히 피하는 손은 답을 모르고 원거리 영웅을 품으로 내몰아 이김을 판정할 수 없었다.
여기는 진짜 판(대장 바로) + 봇 16의 기준 여덟 사람(BotPersona.PANEL) × 셋 = 대장마다 24판 → 16승.

돌리기 (Actions gdunit.yml): scripts=res://tools/sim/ap/boss_idle_run.gd, seed_shards=8 (한 작업 = 한 사람이라 작업마다 씨앗 수 = HH_BOT_PER), sims=none, hh_env=
  HH_AP_STAGES=<전장을 점으로>,HH_AP_RUSH=1,HH_BOT_LIST=v16panel,HH_BOT_PER=3,HH_AP_SEED_BASE=11,HH_AP_SEED_N=24,
  HH_AP_MISS=0,HH_AP_PORTRAIT=1,HH_FIXED_FPS=240   (HH_AP_HERO를 비우면 전장 주인)
판정: python tools/sim/owner_gate.py <받은 폴더>...   기준을 못 넘은 주인 칸, SCRIPT ERROR, 판 수 모자람이 있으면 종료 코드 1.
기준은 통과시키려고 낮추지 않는다 — 낮은 칸은 그대로 빨갛게 둔다.
"""
import collections
import os
import re
import statistics
import sys

OWNER = {"hansan_1592": "yi_sun_sin", "myeongnyang_1597": "yi_sun_sin", "noryang_1598": "yi_sun_sin",
         "manchuria_395": "gwanggaeto", "yodong_402": "gwanggaeto", "silla_relief_400": "gwanggaeto",
         "gyeongbokgung_1433": "sejong", "tsushima_1419": "sejong", "four_garrisons_1443": "sejong",
         "chochungdo": "shin_saimdang", "chochungdo2_garden": "shin_saimdang", "mukpodo_garden": "shin_saimdang"}
NEED = 2.0 / 3.0
MIN_GAMES = 24
GAME = re.compile(r"\[vs-game\] (\w+)/(\w+) miss \d+% seed (\d+): (\w+) total [\d.]+, boss_at [-\d.]+, boss ([\d.]+).*hand=(\S+)")


def read(paths):
    """(전장, 영웅) → {(씨앗, 손): (결과, 대장전 초)}, SCRIPT ERROR 수. 같은 판이 두 파일(조각·모음)에 있으면 하나로."""
    cells, errors = collections.defaultdict(dict), 0
    for top in paths:
        for root, _, names in os.walk(top):
            if "1.txt" not in names:
                continue
            for line in open(os.path.join(root, "1.txt"), encoding="utf-8", errors="replace"):
                errors += "SCRIPT ERROR" in line
                m = GAME.search(line)
                if m:
                    cells[(m[1], m[2])][(int(m[3]), m[6])] = (m[4], float(m[5]))
    return cells, errors


def main(argv):
    sys.stdout.reconfigure(encoding="utf-8")
    cells, errors = read(argv)
    bad = []
    for (stage, hero), games in sorted(cells.items(), key=lambda kv: (OWNER.get(kv[0][0]) != kv[0][1], kv[0])):
        n, wins = len(games), sum(r == "WIN" for r, _ in games.values())
        own = OWNER.get(stage) == hero
        note = "보고만"
        if own:
            note = "모자란 판 (%d판부터)" % MIN_GAMES if n < MIN_GAMES else ("통과" if wins >= n * NEED else "낮음")
            if note != "통과":
                bad.append("%s/%s" % (stage, hero))
        print("[owner-gate] %s %s/%s %d/%d 대장전 가운데값 %.0f초 %s" % ("주인" if own else "원정", stage, hero, wins, n,
              statistics.median(s for _, s in games.values()), note))
    print("[owner-gate] SCRIPT ERROR %d, 못 넘은 칸: %s" % (errors, ", ".join(bad) or "없음"))
    return 1 if bad or errors or not cells else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
