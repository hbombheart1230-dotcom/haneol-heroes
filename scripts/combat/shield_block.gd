class_name ShieldBlock
extends RefCounted
## 세우는 방패 (EnemyBehaviourData.hold_facing, 신라 구원 '왜 궁수 장' 나무 방패 2026-12-04 사용자 "허접" → 막고 되쏘기 + 앞만 막고 뒤 열림).
## 앞면은 세울 때 영웅 쪽으로 고정. 앞에서 친 타는 정면 막기(front_guard_mult) + '막힘' + 세운 이가 되쏨, 뒤에서 치면 한 방에 쓰러지고 세운 이가 멈칫.
## 수치(체력·피해·예고 길이)는 그대로.

const FACE := &"shield_face"
const OWNER := &"shield_owner"
const RIPOSTE_AT := &"shield_riposte_at"


static func holds(e: Enemy) -> bool:
	return e != null and e.data != null and e.data.behaviour != null and e.data.behaviour.hold_facing


## 받는 배율·'막힘'에 쓰는 앞쪽: 세운 방패면 고정된 앞면, 아니면 fallback.
static func facing(e: Enemy, fallback: Vector2) -> Vector2:
	if ShieldGrunt.is_down(e, EnemyAttack.now_sec()):
		return Vector2.ZERO  # 방패를 내림: 앞면 없음 (막지 않음)
	return e.get_meta(FACE) if e.has_meta(FACE) else fallback


## EnemyActions.plant가 세운 뒤: 앞면을 front(세운 이 → 영웅 쪽)로 고정하고 세운 이를 적어 둔다.
static func planted(w: Enemy, by: Enemy, front: Vector2) -> void:
	if not holds(w) or front.length_squared() < 0.0001:
		return
	w.set_meta(FACE, front.normalized())  # guarded는 앞쪽(facing) 각 안에 영웅이 있으면 막는다 → 앞 = 영웅 쪽
	w.set_meta(OWNER, weakref(by))


static func owner_of(e: Enemy) -> Enemy:
	var r: WeakRef = e.get_meta(OWNER) if e.has_meta(OWNER) else null
	var o := MetaRef.valid(r.get_ref() if r else null) as Enemy
	return o if o and not o.health.is_dead() else null


## 지금 영웅이 앞면 쪽에 있는가 (막는가).
static func blocking(e: Enemy) -> bool:
	return e.brain != null and e.brain.guarded(e.attack, facing(e, Vector2.ZERO), EnemySteer.dir_to_target(e))


## 살아 있는 채 맞았을 때 (EnemyHits.on_hit).
static func on_hit(e: Enemy, now: float, heavy: bool = false) -> void:
	if ShieldGrunt.active(e):
		ShieldGrunt.on_hit(e, now, heavy)
	if not holds(e):
		return
	var beh := e.data.behaviour
	var by := owner_of(e)
	if blocking(e):
		if by and by.attack and MoveTier.reads(by) and beh.block_riposte_gap > 0.0 and now - float(e.get_meta(RIPOSTE_AT, -99.0)) >= beh.block_riposte_gap:
			e.set_meta(RIPOSTE_AT, now)
			by.attack.hurry(0.0)  # 쉬는 중이면 바로 겨눔 (예고는 원래 그대로)
		return
	if beh.back_break:
		if by and beh.back_break_stun > 0.0:
			by.stun(beh.back_break_stun)
		e.health.kill.call_deferred()  # 맞는 중(Health._damage 안)에 죽이면 died가 두 번 난다 (검토 cdaaf8ab)
