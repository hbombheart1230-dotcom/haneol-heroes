class_name PilsalLateBlow
extends RefCounted
## 반드시 맞는 필살이 시작도 못 하고 접힐 때 (BossBigBeat._abort — 영웅이 걸어서 멀리 가 우두머리가 칼을 못 뻗음):
## 그냥 접으면 걸어 도망이 살 길이 된다 (12-17 사용자: 답 아니면 내닫기로 범위 밖만). 그래서 범위를 지금 굳히고
## lock초 뒤 그 범위에 마지막 타를 떨어뜨린다 — 안이면 맞고, 밖(내닫기)이면 '피했다'. 필살은 접힌 그대로 다시 건다 (시계 pending).

const LATE := &"pilsal_late_blow"


## 걸린 반드시 맞는 타가 있으면 늦은 타를 걸고 true (호출자는 범위를 지우지 않는다 — BossPilsalAnswer.clear가 LATE를 본다).
static func start(e: Enemy) -> bool:
	if e == null or not is_instance_valid(e) or not e.has_meta(BossPilsalAnswer.MUST_HIT) or not (PilsalRange.active(e) or e.has_meta(BossPilsalAnswer.SURE)) or not e.is_inside_tree():
		return false
	var p := MetaRef.valid(e.target) as Player
	var dmg := last_damage(e, p)
	e.set_meta(LATE, true)
	PilsalRange.lock_now(e)
	var sure := e.has_meta(BossPilsalAnswer.SURE)  # 못 나가는 필살: 멀리 가도 맞는다
	var f := BossFrame.of(e)
	var ref: WeakRef = weakref(e)
	TickDelay.after(e, (f.pilsal_range_lock if f else 0.8) + 0.05, func() -> void: _land(ref, dmg, sure))  # 판 시계 (TickDelay — 시뮬·멈춤 따름)
	return true


## 필살 마지막 타의 피해. 접힐 때 e.attack.data는 이미 평소 공격으로 돌아가 있어서 (피해 0인 자세·징일 수도) 그것을 쓰면 안 된다 (12-23 검토).
static func last_damage(e: Enemy, p: Player) -> int:
	var b := BossBigBeat.of(e)
	if p == null or e.attack == null:
		return 0
	var last: EnemyAttackData = b.data.attack if b else e.attack.data
	for i in 8:
		if last == null or last.follow_up == null:
			break
		last = last.follow_up
	return BossFrame.hit_damage(e, last, p)


static func _land(ref: WeakRef, dmg: int, sure := false) -> void:
	var o: Object = ref.get_ref()
	if not is_instance_valid(o) or not (o is Enemy):
		return
	var e: Enemy = o
	e.remove_meta(LATE)
	if e.health == null or e.health.is_dead():  # 쓰러진 대장의 늦은 타는 없다
		PilsalRange.clear(e)
		return
	var p := MetaRef.valid(e.target) as Player
	blow(e, p if sure else null)
	if p and not p.is_dead():
		if sure:
			deal(e, p, dmg)
		elif PilsalRange.hits(e, p):
			if dmg > 0 and not p.is_invulnerable():
				deal(e, p, dmg)
		else:
			PilsalResult.dodged(e, p)
	PilsalRange.clear(e)


## 마지막 타를 먹이고 끝을 보여 준다 (맞음 · 막음, PilsalResult).
static func deal(e: Enemy, p: Player, dmg: int) -> EnemyAttack.Result:
	var guards := PilsalResult.guards(p)
	var before := p.health.current if p.health else 0
	GuardStroke.small_word = false  # 막으면 큰 글이 따로 (PilsalResult)
	var hit := p._take_hit(dmg, &"pilsal")
	GuardStroke.small_word = true
	PilsalResult.show(e, p, hit, before - (p.health.current if p.health else 0), PilsalResult.guards(p) < guards)
	return EnemyAttack.Result.HIT if hit else EnemyAttack.Result.MISSED


## 마지막 타 그림. at_hero가 있으면 (못 나가는 필살: 띄운 범위가 없음) 영웅 자리에.
static func blow(e: Enemy, at_hero: Player) -> void:
	if at_hero:
		e.set_meta(PilsalRange.CENTER, at_hero.global_position)
		e.set_meta(PilsalRange.DIR, Vector2.from_angle(PI / 4))  # 작은 필살의 엇갈린 두 줄과 같은 쪽 (선 자리에 따라 안 돌아가게)
	PilsalBlowFx.play(e)
