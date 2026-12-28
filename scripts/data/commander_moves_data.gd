class_name CommanderMovesData
extends Resource
## 적장 행동 (메인 12-20 '적장이 봇처럼 싸우기'): 정예·중장·대장이 영웅을 읽고 D 기 모으기 끊기·A 끝 무렵 피하기·B 마지막 내닫기 칸 벌주기·
## C 사거리 끝 지키기를 한다. 값은 data/combat/commander_moves.tres. 행동마다 반응(사람 0.2~0.35초) → 보이는 티(몸 낮춤) → 행동, 놓침 몫.
## 대장 = 중장 값 그대로 (사용자 12-20 최종: 대장 난이도는 '대장 빠르기' 스위치로 맞춤). 설계: side-session-notes commander_bot_12-20.md.

@export_group("반응·티 (봇과 같은 사람 한계)")
@export var react_min: float = 0.2
@export var react_max: float = 0.35
## 읽은 뒤 행동 전에 보이는 몸 낮춤 (초).
@export var tell_min: float = 0.15
@export var tell_max: float = 0.2
## 몸 낮춤 배율 (발 기준, 가로·세로). 앞 tell_drop 몫에 확 낮추고 끝까지 버팀 (Codex 영상 검토 12-20: 0.88은 안 보임).
@export var tell_squash: Vector2 = Vector2(1.14, 0.8)
@export_range(0.05, 1.0) var tell_drop: float = 0.3

@export_group("벌주기 문")
## 적장 모두가 함께 쓰는 벌주기 틈 (B·D·큰 기술 뒤·내닫기 직후 중 하나만, astra).
@export var punish_gap: float = 1.2

@export_group("A 피하기")
## 영웅 4타 마무리 고리를 볼 때 피할 자리 반지름 (영웅 둘레).
@export var finisher_radius: float = 170.0
@export var step_margin: float = 30.0
@export var step_time: float = 0.3
## 비키는 방향을 바깥에서 옆으로 이만큼(도) 돌림 — 곧장 뒤로면 밀려난 것처럼 보인다 (Codex 영상 검토 12-20).
@export var step_side_deg: float = 35.0

@export_group("D 다가가기")
## 사거리 판정 여유 (적 공격 trigger_range 배).
@export var range_mult: float = 1.1
## 다가가는 최대 초.
@export var approach_max: float = 1.2

@export_group("C 사거리 끝")
## 남은 쿨이 이 초 넘을 때만.
@export var c_min_cooldown: float = 0.6
## 한 번에 최대 초.
@export var c_max: float = 0.7
## 영웅 평타 사거리 + 이만큼 밖.
@export var c_margin: float = 15.0
## 쿨 끝 이 초 전엔 그만두고 들어온다.
@export var c_return: float = 0.3

@export_group("붙기 차례 (12-21 '붙어서 안 침')")
## 켜면 C 대신: 기술이 준비될 때만 표 하나를 받아 파고들고, 쉬는 중엔 영웅 칼 거리 + ring_margin 둘레를 돌며 영웅이 붙으면 물러난다 (CommanderEngage, 사용자 12-21 '가').
@export var engage_on: bool = true
## 남은 쿨이 이 초 이하일 때 표를 받는다 (들어오는 동안 쿨이 끝난다).
@export var engage_lead: float = 0.35
## 표를 쥐고 못 치면 이 초 뒤 놓는다.
@export var engage_max: float = 2.5
## 치고 나서(또는 못 치고 놓은 뒤) 다시 표를 못 받는 초 = 빠지는 동안.
@export var engage_rest: float = 1.0
## 쥔 적이 바쁜 채(예고·회복) 이만큼 더 지나면 빈 표로 본다.
@export var stale_extra: float = 3.0
## 대장전 옆 적장 (12-29 "근접 정예가 못 친다"): 이 난이도부터 (0 보통 · 1 어려움 · 2 지옥, 9 = 끔; 보통은 재기가 확실치 않아 뺌, 메인 12-29) 대장과 따로 표 하나를 쓰고,
## 표를 쥐면 side_run배로 뛰어 들어온다 (1.6까지: 넘으면 CommanderFormation.part가 내닫기로 보고 몸 간격을 안 건다). 표를 쥐는 동안 뛰어 닿을 거리의 side_reach 몫 안에서만 받는다 (영웅이 움직이는 몫).
@export var side_from: int = 1
@export var side_run: float = 1.55
## 화면 밖에서 따라붙는 배수 (12-29: 정예 초당 125px가 영웅 340~390을 못 따라 대장전 시간의 33%를 화면 밖에서 보냈다). 보이면 바로 side_run.
@export var side_run_off: float = 3.2
@export var side_reach: float = 0.8
## 둘레 = 영웅 칼 거리 + 이만큼 (한두 걸음).
@export var ring_margin: float = 45.0
## 둘레 두께 (±).
@export var ring_band: float = 25.0
## 칼이 없는 영웅일 때 둘레 바탕 거리.
@export var ring_default: float = 130.0
## 둘레 위에서 도는 빠르기 (걸음 빠르기 배).
@export var orbit_k: float = 0.45
## 영웅이 먼저 붙으면 (기술 쉬는 중) 바깥으로 물러나는 거리 (step_time 동안). 0 = 끔.
@export var back_px: float = 110.0
## 물러남 사이 최소 초.
@export var back_cooldown: float = 1.2
## 물러나는 방향을 바깥에서 옆으로 돌림 (도).
@export var back_side_deg: float = 30.0
## 맞아 멈춘 동안에도 공격 쉬는 시계가 간다 (몸·예고는 멈춤).
@export var freeze_clock: bool = true

## [정예 보통·어려움·지옥, 중장 보통·어려움·지옥, 대장 보통·어려움·지옥].
@export var rows: Array[CommanderMovesRow] = []


func row(tier: int, mode: int) -> CommanderMovesRow:
	var i := tier * 3 + clampi(mode, 0, 2)
	return rows[i] if i >= 0 and i < rows.size() else null
