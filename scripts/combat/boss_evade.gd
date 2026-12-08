class_name BossEvade
extends RefCounted
## 우두머리 회피 내닫기 (C, BossFeelData.evade — 메인 12-08 사용자 승인, 어려움·지옥만): 영웅이 seen초 넘게 기술을 모으는 중이면
## 그 모으기 한 번에 한 번만 chance 확률로 옆으로 side_px 비켜 선다 (헛치게 해 손맛을 꺾지 않게 낮게 시작). 평타·짧은 기술은 안 봄.
## 공격이 아니라 붉은 예고 없음. 비킬 때 대형 하나 (D). 공격 예고·공격 중·기절·다른 내닫기 중엔 안 함.

const ROLLED := &"evade_rolled"
const READY_AT := &"evade_ready_at"
const CHARGE_AT := &"evade_charge_at"


static func tick(e: Enemy) -> void:
	var d: BossEvadeData = e.data.boss_feel.evade if e.data and e.data.boss_feel else null
	if d == null or e.health.is_dead():
		return
	var mode := e.difficulty_mode
	var chance := BossBreakoutData.at(d.chance_by_mode, mode)
	if chance <= 0.0:
		return
	var p := MetaRef.valid(e.target) as Player
	var c: SkillCaster = p.get_node_or_null("SkillCaster") as SkillCaster if p else null
	if c == null or c.input.state != SkillInput.State.CHARGING:
		if e.has_meta(CHARGE_AT):
			e.remove_meta(CHARGE_AT)
		if e.has_meta(ROLLED):
			e.remove_meta(ROLLED)
		return
	var now := EnemyAttack.now_sec()
	if not e.has_meta(CHARGE_AT):
		e.set_meta(CHARGE_AT, now)
	if e.has_meta(ROLLED) or now - float(e.get_meta(CHARGE_AT)) < d.seen or now < float(e.get_meta(READY_AT, -INF)):
		return
	if e.is_stunned() or BossLeap.busy_of(e) or e.phase_invuln > 0.0 or (e.attack and e.attack.state != EnemyAttack.State.READY):
		return
	e.set_meta(ROLLED, true)
	if randf() >= chance:
		return
	var off := e.global_position - p.global_position
	var side := off.orthogonal().normalized() if off.length_squared() > 1.0 else Vector2.RIGHT
	if randf() < 0.5:
		side = -side
	if BossLeap.of(e).start(side, d.side_px, 0.0, d.speed, BossLeap.Look.NONE):
		e.set_meta(READY_AT, now + BossBreakoutData.at(d.cooldown_by_mode, mode))
		var bd: BossBreakoutData = e.data.boss_feel.breakout
		BossBreakout.call_one(e, BossBreakoutData.at(d.call_chance_by_mode, mode), bd.call_max if bd else 2)
