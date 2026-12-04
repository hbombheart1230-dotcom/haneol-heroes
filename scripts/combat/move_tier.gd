class_name MoveTier
extends RefCounted
## 한 수 단계 (EnemyData.move_read_from·move_ally_from·move_rhythm, 사용자 2026-12-04 '가'):
## 보통 = 압박 판(영웅을 안 보고 move_rhythm초마다 그 수), 어려움 = 영웅 기술 보고 맞받아(지금 방식), 지옥 = 거기에 아군과 합.
## 규칙: build/plan/boss_difficulty_tools_12-04.md. 점검 표: 노트 v05_moves_difficulty_audit.md.

const RHYTHM_NEXT := &"move_rhythm_next"


## 영웅을 보고 맞받아 쓰는 단계인가.
static func reads(e: Enemy) -> bool:
	return e == null or e.data == null or e.difficulty_mode >= e.data.move_read_from


## 아군과 합을 쓰는 단계인가.
static func allies(e: Enemy) -> bool:
	return e == null or e.data == null or e.difficulty_mode >= e.data.move_ally_from


## 압박 판 박자: 영웅을 안 보는 단계이고 move_rhythm초가 지났으면 true (부른 쪽이 그 수를 쓰면 mark()).
static func due(e: Enemy, now: float) -> bool:
	if reads(e) or e.data.move_rhythm <= 0.0:
		return false
	if not e.has_meta(RHYTHM_NEXT):
		e.set_meta(RHYTHM_NEXT, now + e.data.move_rhythm)  # 나오자마자 쓰지 않게 한 박자 기다림
		return false
	return now >= float(e.get_meta(RHYTHM_NEXT))


static func mark(e: Enemy, now: float) -> void:
	e.set_meta(RHYTHM_NEXT, now + e.data.move_rhythm)
