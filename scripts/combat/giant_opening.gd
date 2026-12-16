class_name GiantOpening
extends RefCounted
## 거인 발 구르기 뒤 빈틈 (StompOpeningData, 12-17 조사 §6): 친 직후 time초 동안 받는 피해 × mult.
## 열기 = EnemyActions(공격 결과), 줄이기 = BossStaging (우두머리 틱), 배율 = EnemyDamage.update_mult. 상태는 적 메타 하나.

const LEFT := &"giant_opening_left"
const MULT := &"giant_opening_mult"
## 열린 횟수 (시험·시뮬 기록).
const COUNT := &"giant_openings"


static func on_strike(e: Enemy, d: EnemyAttackData) -> void:
	if d == null or d.opening == null or d.opening.time <= 0.0:
		return
	e.set_meta(LEFT, d.opening.time)
	e.set_meta(MULT, d.opening.mult)
	e.set_meta(COUNT, int(e.get_meta(COUNT, 0)) + 1)
	EnemyDamage.update_mult(e)  # 배율은 바뀔 때만 새로 건다
	var fb := Feedback.instance
	if fb and fb.fx and d.opening.label != "" and not GameTime.clock.is_valid():
		fb.fx.add_label(e.global_position + Vector2(0, -e.body_radius * EnemySprite.look(e) * 0.9), d.opening.label, Ink.PAPER, d.opening.label_size, d.opening.label_dur_mult)  # 가슴께 밝은 종이색 (머리 위는 거인이면 화면 위 체력띠에 걸리고, 먹색은 검은 몸에 묻힘)


static func tick(e: Enemy, delta: float) -> void:
	if not e.has_meta(LEFT):
		return
	var left := float(e.get_meta(LEFT)) - delta
	if left <= 0.0:
		e.remove_meta(LEFT)
		e.remove_meta(MULT)
		EnemyDamage.update_mult(e)
	else:
		e.set_meta(LEFT, left)


static func open(e: Enemy) -> bool:
	return e.has_meta(LEFT)


static func mult(e: Enemy) -> float:
	return float(e.get_meta(MULT, 1.0)) if e.has_meta(LEFT) else 1.0
