class_name GroupCharge
extends Node
## 떼 함성 돌격 (GroupChargeData): 고참의 자식. 영웅이 trigger_px 안이면 외치고(shout 몸짓), shout_time초 뒤 둘레 졸병과 함께
## 돌진 하나씩을 바꿔 끼워(AttackSwap) 같은 순간 예고를 시작한다. 돌진이 끝나 다시 쉬면 원래 공격으로 되돌린다.
## 예고 중·숨음·기절인 졸병은 빼고, 돌진 피해는 그 졸병의 원래 공격 피해.

const NODE := &"GroupCharge"

var enemy: Enemy
var data: GroupChargeData
var _wait := 0.0
var _shout := -1.0
var charges: int = 0


static func setup(e: Enemy) -> void:
	if e.data == null or e.data.group_charge == null or e.data.group_charge.charge == null:
		return
	var n := GroupCharge.new()
	n.name = String(NODE)
	n.enemy = e
	n.data = e.data.group_charge
	n._wait = n.data.first
	e.add_child(n)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(enemy) or enemy.health == null or enemy.health.is_dead() or enemy.has_meta(EnemyDeathPose.META):
		return
	var hero := MetaRef.valid(enemy.target) as Player
	if hero == null:
		return
	if _shout >= 0.0:
		_shout -= delta
		if _shout < 0.0:
			charge_now(hero)
		return
	_wait -= delta
	if _wait > 0.0 or enemy.global_position.distance_to(hero.global_position) > data.trigger_px or BossHush.holds(enemy):  # 우두머리 큰 한 방 숨죽임 동안은 안 외침 (독립 검토)
		return
	_shout = data.shout_time
	_wait = data.every
	enemy.set_meta(&"pose", ["shout", EnemyAttack.now_sec() + data.shout_time])  # 외치는 몸짓 (EnemySprite.pose_anim, 칸이 없으면 그대로)


## 둘레 졸병(고참 포함) count명이 한꺼번에 돌진 예고를 시작한다.
func charge_now(hero: Player) -> void:
	var group: Array[Enemy] = [enemy]
	var host := enemy.get_parent()
	if host:
		for c in host.get_children():
			if group.size() >= data.count:
				break
			if c is Enemy and c != enemy and c.data and data.ally_ids.has(String(c.data.id)) \
					and (c as Enemy).global_position.distance_to(enemy.global_position) <= data.ally_radius:
				group.append(c)
	var lane := (hero.global_position - enemy.global_position).normalized()
	for e in group:
		var a := e.attack
		if a == null or a.state != EnemyAttack.State.READY or EnemyLeap.is_hidden(e) or e._stun_left > 0.0 or e.is_frozen() 				or (e.reaction and e.reaction.is_down()) or e.has_node(String(Back.NODE)):  # 넘어진 졸병·다른 고참이 이미 바꾼 졸병은 빼고 (독립 검토)
			continue
		var d := data.charge.duplicate() as EnemyAttackData
		d.damage = a.data.damage if a.data else d.damage
		var was := a.data
		if not AttackSwap.to(a, d):
			continue
		a.hold_left = 0.0
		a._cooldown = 0.0
		if a.begin_windup(e.global_position, hero):
			if data.parallel and lane != Vector2.ZERO:  # 나란한 띠 (영웅 쪽으로 모이지 않게) — 띠 시작도 새 방향으로 (독립 검토)
				a.aim_dir = lane
				a.aim_origin = e.global_position + lane * a.walkup_px
				a.target_point = e.global_position + lane * d.length
			EnemyActions.on_windup(e)
			var back := Back.new()  # 되돌리기는 졸병이 맡는다 (고참이 먼저 사라져도 돌진이 끝난 뒤 되돌림)
			back.name = String(Back.NODE)
			back.charge = d
			back.orig = was
			e.add_child(back)
			charges += 1
		else:
			AttackSwap.restore(a, was)


## 바꿔 낀 졸병의 자식: 돌진이 끝나 다시 쉬면(READY) 원래 공격으로 되돌리고 사라진다. 그새 다른 공격으로 바뀌었으면 그냥 사라진다.
class Back extends Node:
	const NODE := &"GroupChargeBack"
	var charge: EnemyAttackData
	var orig: EnemyAttackData

	func _physics_process(_delta: float) -> void:
		var e := get_parent() as Enemy
		if e == null or e.attack == null or e.attack.data != charge:
			queue_free()
			return
		if e.attack.state == EnemyAttack.State.READY:
			AttackSwap.restore(e.attack, orig)
			queue_free()
