class_name PilsalSequence
extends RefCounted
## 답 물체 하나씩 (모용희 얼음 도장, 12-22 메인: 빛나는 하나만 깨짐, 깨면 반대쪽): 하나가 서 있고, 깨지면 대장 반대편에 다음 것이 솟는다.
## 여러 개가 한꺼번에 서지 않아 넓은 기술 하나로 다 쓸리지 않고, 어디로 가야 하는지가 늘 하나다.

const MORE := &"pilsal_seq_more"  # 아직 안 솟은 수
const LAST := &"pilsal_seq_last"  # 마지막에 선 자리


static func start(e: Enemy, d: PilsalAnswerData, sp: EnemySpawner, p: Player) -> Array[Enemy]:
	var s := PilsalPushPlan.space_of(e, p)
	var at := PilsalFarSpot.pick(e.global_position, p.global_position - e.global_position, d.min_boss_px, d.min_boss_px * 0.95, PilsalAnswerSpots.view_rect(), s, p.global_position, AnswerView.reach(), AnswerView.strip())
	var list: Array[Enemy] = []
	var w := _spawn(e, d, sp, at if at.is_finite() else p.global_position)
	if w:
		list.append(w)
		e.set_meta(MORE, maxi(d.count - 1, 0))
	return list


static func _spawn(e: Enemy, d: PilsalAnswerData, sp: EnemySpawner, at: Vector2) -> Enemy:
	var w := sp.spawn_at(d.target, at)
	if w:
		e.set_meta(LAST, at)
		PilsalAnswerStart.dress(e, w, d)
	return w


## 아직 안 솟은 답 물체 수.
static func more(e: Enemy) -> int:
	return int(e.get_meta(MORE, 0))


## 매 틱 (BossPilsalAnswer.tick, 남은 수를 보기 전): 서 있던 것이 깨졌으면 반대편에 다음 것.
static func tick(e: Enemy) -> void:
	if more(e) <= 0:
		return
	var list: Array = e.get_meta(BossPilsalAnswer.TARGETS, [])
	for w: Variant in list:
		if is_instance_valid(w) and not (w as Enemy).health.is_dead():
			return
	var d := BossPilsalAnswer.data_of(e)
	var sp := e.get_parent() as EnemySpawner
	var p := MetaRef.valid(e.target) as Player
	if d == null or sp == null or p == null:
		return
	e.set_meta(MORE, more(e) - 1)
	var from: Vector2 = e.get_meta(LAST, p.global_position)
	var at := PilsalFarSpot.pick(e.global_position, e.global_position - from, d.min_boss_px, d.min_boss_px * 0.95, AnswerView.reach(), PilsalPushPlan.space_of(e, p), p.global_position)
	var far := at
	var fake := false
	if d.fake_seal and at.is_finite():  # 지옥: 늘 솟던 맞은편에는 금 간 가짜가, 진짜는 영웅에게 더 가까운 옆에
		var near := PilsalFakeSeal.split(far, e.global_position, p.global_position, d, func(dir: Vector2) -> Vector2:
			return PilsalFarSpot.pick(e.global_position, dir, d.min_boss_px, d.min_boss_px * 0.95, AnswerView.reach(), PilsalPushPlan.space_of(e, p), p.global_position))
		fake = near.is_finite()
		at = near if fake else far
	var w := _spawn(e, d, sp, at if at.is_finite() else from)
	if w:
		if d.payoff_color.a > 0.0:  # 깨진 자리 → 다음 자리로 금이 달려간다 (어디로 가야 하는지)
			PilsalPayoff.crack(from, w.global_position, d.payoff_color)
		var next: Array[Enemy] = [w]
		e.set_meta(BossPilsalAnswer.TARGETS, next)
		if fake:
			PilsalFakeSeal.stand(e, w, far, p, d)


static func clear(e: Enemy) -> void:
	e.remove_meta(MORE)
	e.remove_meta(LAST)
	PilsalFakeSeal.clear(e)
