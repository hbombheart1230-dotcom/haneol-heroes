class_name BossHush
extends RefCounted
## 우두머리 큰 한 방 동안 다른 적은 새 공격을 시작하지 않는다 (BossHushData). EnemySetup이 우두머리 아닌 적의
## EnemyAttack.hush_hold에 걸고, 무리 일제 사격(FormationBrain.why_not)·북 박자(DrumVolley)도 같은 것을 본다.

const DATA := preload("res://data/combat/boss_hush.tres")
const HUSHED := &"boss_hushed"


## EnemyAttack.hush_hold가 부른다: 멈춰야 하면 참. 멈췄다 풀리는 순간엔 release_spread 안에서 흩어진 시간만큼 더 쉰다
## (풀린 적이 한 프레임에 몰려 시작하지 않게). 흩음은 적 씨앗 + 판 시계(EnemyAttack.now_sec, 시뮬은 시뮬 시간)로 정해져 시뮬이 실행마다 같다 (엔진 프레임 수는 시뮬에서 벽시계를 따라 흔들림).
static func gate(e: Enemy, data: BossHushData = DATA) -> bool:
	if holds(e, data):
		e.set_meta(HUSHED, true)
		return true
	if not e.has_meta(HUSHED):
		return false
	e.remove_meta(HUSHED)
	if data.release_spread <= 0.0 or e.attack == null:
		return false
	var k := float(posmod(hash([e._seed_id(), roundi(EnemyAttack.now_sec() * 60.0)]), 1000)) / 1000.0
	e.attack.hold(data.release_spread * k)
	return k > 0.0


## 멈춘 적이 서서 기다릴 거리 (영웅까지, px). 멈추지 않았거나 keep_off 0이면 0.
## 공격 닿는 거리 안쪽으로 잡아 풀리면 바로 칠 수 있다. 접촉 감지 원은 영웅 ContactSensor (없으면 SENSOR_R).
static func keep_dist(e: Enemy, data: BossHushData = DATA) -> float:
	if data == null or data.keep_off <= 0.0 or not e.has_meta(HUSHED) or not holds(e, data):
		return 0.0
	var d := _sensor_r(e.target as Player) + _body_r(e) + data.keep_off
	if e.attack and e.attack.data:
		d = minf(d, e.attack.data.trigger_range - 4.0)
	return d


const SENSOR_R := 30.0


static func _sensor_r(p: Player) -> float:
	if p == null or p.contact_sensor == null:
		return SENSOR_R
	for c in p.contact_sensor.get_children():
		var cs := c as CollisionShape2D
		if cs and cs.shape is CircleShape2D:
			return (cs.shape as CircleShape2D).radius * absf(cs.global_scale.x)
	return SENSOR_R


static func _body_r(e: Enemy) -> float:
	var cs := e.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if cs and cs.shape is CircleShape2D:
		return (cs.shape as CircleShape2D).radius * absf(cs.global_scale.x)
	return e.body_radius * e.size_mult


## 적 e가 지금 새 공격을 시작하면 안 되는가.
static func holds(e: Enemy, data: BossHushData = DATA) -> bool:
	if data == null or not data.enabled or not is_instance_valid(e) or e.data == null or e.data.is_boss:
		return false
	if not data.include_trash and e.data.boss_feel == null and not e.data.is_elite:
		return false
	for n in e.get_tree().get_nodes_in_group(Enemy.BOSS_GROUP):
		var b := n as Enemy
		if b == null or b == e or not b.data or not b.data.is_boss or b.health == null or b.health.is_dead():
			continue
		if data.radius > 0.0 and b.global_position.distance_to(e.global_position) > data.radius:
			continue
		if big_tell(b, data):
			return true
	return false


## 우두머리 b가 큰 한 방을 겨누는 중인가 (또는 친 뒤 tail초 안).
static func big_tell(b: Enemy, data: BossHushData = DATA) -> bool:
	var a := b.attack
	if a == null or a.data == null or not BigHit.is_big(a.data) or not BigHit.applies_to(b):
		return false
	if a.state == EnemyAttack.State.WINDUP:
		return true
	return data.tail > 0.0 and a.state != EnemyAttack.State.READY and a.since_strike() < data.tail
