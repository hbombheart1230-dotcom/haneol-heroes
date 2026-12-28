#!/usr/bin/env bash
# 게임 둘을 같은 봇 25·같은 씨앗·같은 사람으로 (docs/design/player_panel.md 39절). 한 난이도와 정한 칸만 돌린다.
#   run  <바탕 SHA> <새 SHA> <전장-영웅.전장-영웅> <normal|hard|hell> [나눔 3] [한 갈래의 판 수/칸 72]
#        두 SHA는 봇 가지에 그 게임을 합친 커밋이어야 한다. 런 둘이 차례로 걸린다 (자리는 나눔 하나만큼).
#   read <바탕 런> <새 런>   짝 차이, 맞은 공격, 진 자리
# HH_PAIR_SCRIPT 따위 덤 환경은 EXTRA="HH_…=…"로.
set -euo pipefail
R=hbombheart1230-dotcom/haneol-heroes
C=4,HH_AP_PORTRAIT=1,HH_VS_PORTRAIT=1,HH_AP_MISS=0,HH_FIXED_FPS=240,HH_AP_STATE=1,HH_AP_CLOCK=game,HH_PAIR_JOBS=4,HH_PAIR_BASE=11,HH_PAIR_PER=1,HH_PAIR_TURN=1,HH_PAIR_HAND=v25,HH_PAIR_ARMS=bot25,HH_AP_SEED_BASE=11
here=$(cd "$(dirname "$0")" && pwd)
case ${1:-} in
run)
	for ref in "$2" "$3"; do
		while [ "$(gh run list -R $R -L 100 --json status --jq '[.[]|select(.status!="completed")]|length')" -ge 16 ]; do sleep 90; done
		out=$(gh workflow run gdunit.yml -R $R --ref main -f ref="$ref" -f sims=none -f scripts=res://tools/sim/ap/pair_run.gd -f seed_shards="${6:-3}" \
			-f hh_env="$C,HH_PAIR_CELLS=$4,HH_AP_DIFFICULTY=$5,HH_AP_SEED_N=${7:-72}${EXTRA:+,$EXTRA}" 2>&1)
		id=$(grep -oE 'runs/[0-9]+' <<<"$out" | cut -d/ -f2); [ -n "$id" ] || { echo "못 검: $out"; exit 1; }
		echo "$ref $id"; sleep 60
		while [ "$(gh run view "$id" -R $R --json status --jq .status || true)" != completed ]; do sleep 60; done
	done ;;
read)
	d=$(mktemp -d); trap 'rm -r "$d"' EXIT
	gh run download "$2" -R $R -n gdunit-merged -D "$d/a"; gh run download "$3" -R $R -n gdunit-merged -D "$d/b"
	sed 's/\bbot25\b/before/g' "$d/a/gdunit-scripts.txt" > "$d/a.txt"
	python -I -X utf8 "$here/people_read.py" pair before bot25 "$d/a.txt" "$d/b/gdunit-scripts.txt" ;;
*) sed -n 2,7p "$0"; exit 1 ;;
esac
