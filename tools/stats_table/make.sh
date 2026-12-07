#!/usr/bin/env bash
# 수치 관리표 다시 뽑기 (tools/stats_table/README.md).
#   bash tools/stats_table/make.sh                      # 기본: v17 = test/17 32317f62, v18 = test/18 e598161e (1~3장 합본), v18.1 = test/18.1 끝
#   bash tools/stats_table/make.sh "이름=가지" ...       # 판을 직접 고르기 (예: "0.4.7=origin/int/0.4.7")
# 판마다 .claude/worktrees/stats-src-<이름>에 읽기 전용 checkout을 두고 (없으면 만들고, 있으면 그 가지 끝으로 옮김)
# Godot 헤드리스로 data/ 리소스를 load해 build/stats_table/parts/<이름>.json → stats.json + index.html.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$HERE/../.." && pwd)"
COMMON="$(cd "$REPO" && cd "$(git rev-parse --git-common-dir)/.." && pwd)"
OUT="$REPO/build/stats_table"
GODOT="${GODOT:-$(ls "$LOCALAPPDATA"/Microsoft/WinGet/Packages/GodotEngine*/Godot_v*_console.exe 2>/dev/null | head -1)}"
[ -x "$GODOT" ] || { echo "Godot를 못 찾음: GODOT=<console exe 경로> 로 알려 주세요" >&2; exit 1; }
if [ $# -eq 0 ]; then set -- "v17=32317f62" "v18=e598161e" "v18.1=cc31f57a" "v18.1b=bacde6de" "b18-boltbase=41475cff" "c18.2-auto=e67932f1" "c18.2-herocc=b6939c16" "c18.2-brace=340e6aff" "c18.2-boltlong=81c6c65b" "c18.2-boltwide=4d5ab94f" "v18.2=ade4abdd7e15406c390e10a5928ce430f3b962e2"; fi  # test/17 가지는 치워져 SHA로 고정. c18.2- = 18.2 후보 (calc.js CAND_BASE), b = 후보 바탕
git -C "$REPO" fetch -q origin || true
mkdir -p "$OUT/parts"
for pair in "$@"; do
  key="${pair%%=*}"; ref="${pair#*=}"
  src="$COMMON/.claude/worktrees/stats-src-$key"
  sha="$(git -C "$REPO" rev-parse "$ref^{commit}")"
  if [ -d "$src" ]; then
    git -C "$src" checkout -q --detach "$sha"
  else
    git -C "$COMMON" worktree add -q --detach "$src" "$sha"
  fi
  date="$(git -C "$src" log -1 --format=%cs HEAD)"
  # 가져오기(import)는 늘 먼저: 처음 checkout이면 몇 분, 다음부터는 바뀐 것만 (가지 끝이 옮겨 가면 새 class_name을
  # 클래스 목록에 넣어야 한다 — 빼먹으면 'Identifier not declared'로 기술 스크립트가 안 읽혀 표가 빈다, 12-06 test/17).
  "$GODOT" --headless --path "$src" --import >/dev/null 2>&1 || true
  "$GODOT" --headless --path "$src" --script "$HERE/extract.gd" -- \
    "out=$OUT/parts/$key.json" "label=$key" "ref=$ref" "sha=$sha" "date=$date" 2>&1 | grep -E "stats_table|SCRIPT ERROR|Parse Error" || true
done
"$GODOT" --headless --path "$src" --script "$HERE/bundle.gd" -- "parts=$OUT/parts" "tpl=$HERE/viewer.html" "out=$OUT" 2>&1 | grep -E "stats_table|ERROR" || true
python -I "$HERE/bundle_evidence.py" "$OUT" || true
echo "→ $OUT/index.html"
