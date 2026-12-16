class_name SetPieceHush
extends RefCounted
## 역사 장면 동안의 고요 (12-16 안 가): 장면이 예고를 시작하면 hush_time초 동안 적은 새 예고를 시작하지 않고
## (EnemyAttackPhase.begin — 이미 시작한 예고·이어치기는 끝까지), 다른 전장 사건도 새 예고를 미룬다 (StageHazards.event_free).
## 판 시계(EnemyAttack.now_sec, 시뮬은 시뮬 시간) 기준. 판을 새로 열면 reset.

static var until_sec: float = -1000.0


static func begin(seconds: float) -> void:
	until_sec = maxf(until_sec, EnemyAttack.now_sec() + maxf(seconds, 0.0))


static func holding() -> bool:
	return EnemyAttack.now_sec() < until_sec


static func reset() -> void:
	until_sec = -1000.0
