class_name TroopFlinch
extends RefCounted
## ① 끊김이 보이게: 대장·중장·정예·버퍼(북·나팔·방울·징…)가 쓰러지면 둘레 졸병이 한꺼번에 움찔한다
## (맞는 동작 + 예고 풀기 + 새 예고 못 함 + 반대로 크게 밀려남). 작은 표시가 아니라 몸짓 (헤일로 사례).
## 쓰러질 때 한 번만 훑는다 (마리마다 매 틀 도는 셈 없음). 이미 움찔 중인 졸병은 건너뛴다.

const PATH := "res://data/combat/troop_morale.tres"
const UNTIL := &"flinch_until"
static var _data: TroopMoraleData = null


static func data() -> TroopMoraleData:
	if _data == null:
		_data = load(PATH) as TroopMoraleData
	return _data


## 쓰러질 때 움찔을 부르는 적인지: 대장·중장·정예·버퍼.
static func triggers(e: Enemy) -> bool:
	if e.data == null:
		return false
	return e.data.is_boss or e.data.is_elite or BossBarOwner.is_mid(e) or TroopLink.data().marks.has(e.data.id)


## 움찔을 받는 졸병인지 (위 넷이 아닌 적).
static func is_soldier(o: Enemy) -> bool:
	return o.data != null and not o.data.is_boss and not o.data.is_elite and not BossBarOwner.is_mid(o)


## Enemy._on_died가 부른다 (이미 무리에서 빠진 뒤).
static func on_died(e: Enemy) -> void:
	if not triggers(e) or not e.is_inside_tree():
		return
	var d := data()
	var now := EnemyAttack.now_sec()
	var r2 := d.flinch_radius * d.flinch_radius
	for n in e.get_tree().get_nodes_in_group(Enemy.GROUP):
		var o := n as Enemy
		if o != null and not o.health.is_dead() and is_soldier(o) \
				and o.global_position.distance_squared_to(e.global_position) <= r2:
			flinch(o, e.global_position, now, d)


## 졸병 하나를 움찔시킨다. 이미 움찔 중이면 하지 않는다 (겹쳐 길어지지 않음). 했으면 true.
static func flinch(o: Enemy, from: Vector2, now: float, d: TroopMoraleData) -> bool:
	if now < float(o.get_meta(UNTIL, -1.0e9)):
		return false
	o.set_meta(UNTIL, now + d.flinch_lock)
	var away := (o.global_position - from).normalized()
	if away == Vector2.ZERO:
		away = Vector2.DOWN
	if o.attack and o.formation == null:  # 대형 줄은 제 박자(북·줄 순서)가 쏘는 때를 정한다: 예고를 건드리지 않고 몸짓만
		o.attack.cancel()
		o.attack.hold(d.flinch_lock)
	if o.reaction:
		o.reaction.anim_left = maxf(o.reaction.anim_left, d.flinch_anim)
		if o.formation == null:  # 줄을 선 졸병은 멈춰 서지 않는다 (줄 박자가 걷고 쏘는 때를 정함)
			o.reaction.add_stagger(d.flinch_anim)
		o.reaction.jolt(away)
	o.apply_knockback(away * d.flinch_push)
	o.queue_redraw()
	return true
