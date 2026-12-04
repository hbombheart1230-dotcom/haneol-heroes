class_name FrenzyCry
extends RefCounted
## 광폭 함성 (BossFrenzyData.cry_* · taunt_*, 사용자 2026-12-04 "광폭 모션이랑 함성 막 지르는거 넣어줘"):
## 광폭 외침이 시작될 때(BossFrenzy._roar) 우두머리가 크게 외치면(voice 'frenzy') 둘레 졸개 몇이 엇갈려 따라 외치고,
## 광폭 동안 공격 사이 가끔 우두머리가 짧게 외친다(voice 'taunt') — 졸개 하나둘이 받는다.
## 소리만 (판정·난수·공격 시각을 바꾸지 않는다): 게임 장면(Feedback)에서만, 시뮬·시험 시계에서는 아무것도 하지 않는다.
## 따라 외침은 실제 시간 타이머 (멈춤 연출 FrenzyFreeze 중에도 들리게). 동시에 나는 수는 소리 묶음 max_voices가 막는다.

## 다음 공격 사이 외침까지 남은 판 시간(초).
const TAUNT := &"frenzy_taunt_left"


## 소리를 낼 수 있는 판인가 (Feedback이 있고 시뮬 시계가 아님).
static func live() -> Feedback:
	if FrenzyFreeze.sim_clock():
		return null
	var fb := Feedback.instance
	return fb if fb and is_instance_valid(fb) and fb.is_inside_tree() else null


## 광폭 외침 시작 (BossFrenzy._roar, 우두머리 'frenzy' 외침 바로 뒤): 졸개 따라 외침 + 공격 사이 외침 시계.
static func start(e: Enemy, d: BossFrenzyData) -> void:
	var fb := live()
	if fb == null or d == null or not is_instance_valid(e):
		return
	FrenzyRoarMotion.start(e, d)
	follow(e, d, d.cry_max, d.cry_delay)
	if d.taunt_every.x > 0.0:
		e.set_meta(TAUNT, d.heal_time + VfxRng.range_f(d.taunt_every.x, maxf(d.taunt_every.y, d.taunt_every.x)))


## 둘레 졸개 가운데 가까운 n마리가 delay초(실제 시간) 사이 하나씩 cry_sfx로 외친다. 부른 수.
static func follow(e: Enemy, d: BossFrenzyData, n: int, delay: Vector2) -> int:
	var fb := live()
	if fb == null or d.cry_sfx == &"" or n <= 0 or not e.is_inside_tree():
		return 0
	var near := followers(e, d.cry_radius, n)
	var tree := e.get_tree()
	for m: Enemy in near:
		var t := VfxRng.range_f(delay.x, maxf(delay.y, delay.x))
		tree.create_timer(t, true, false, true).timeout.connect(_cry.bind(m.get_instance_id(), d))  # id로: 그사이 죽어 풀려도 타입 오류 없이
	return near.size()


## 우두머리 둘레 radius 안 살아 있는 졸개(우두머리·정예 아님) 가운데 가까운 순 n마리.
static func followers(e: Enemy, radius: float, n: int) -> Array[Enemy]:
	var out: Array[Enemy] = []
	if not e.is_inside_tree():
		return out
	var r2 := radius * radius
	for node in e.get_tree().get_nodes_in_group(Enemy.GROUP):
		var m := node as Enemy
		if m == null or m == e or m.data == null or m.data.is_boss or m.data.is_elite or m.health == null or m.health.is_dead():
			continue
		if m.global_position.distance_squared_to(e.global_position) <= r2:
			out.append(m)
	out.sort_custom(func(a: Enemy, b: Enemy) -> bool:
		return a.global_position.distance_squared_to(e.global_position) < b.global_position.distance_squared_to(e.global_position))
	out.resize(mini(out.size(), n))
	return out


static func _cry(id: int, d: BossFrenzyData) -> void:
	var fb := live()
	var m := instance_from_id(id) as Enemy
	if fb == null or m == null or m.health == null or m.health.is_dead():
		return
	fb.play(d.cry_sfx, 0.0, VfxRng.range_f(d.cry_pitch.x, maxf(d.cry_pitch.y, d.cry_pitch.x)))


## 매 프레임 (BossStaging): 광폭 중 쉬는 때(READY) 시계가 다 되면 짧게 외치고 졸개 taunt_follow마리가 받는다.
static func tick(e: Enemy, delta: float) -> void:
	if not is_instance_valid(e) or not e.has_meta(TAUNT):
		return
	if e.health == null or e.health.is_dead():
		e.remove_meta(TAUNT)
		return
	var left := float(e.get_meta(TAUNT)) - delta
	var d := BossFrenzy.data_of(e)
	if left > 0.0 or d == null or e.attack == null or e.attack.state != EnemyAttack.State.READY or BossFrenzyRoar.roaring(e) \
			or e.is_stunned() or (e.reaction and e.reaction.is_down()):  # 기절·넘어짐 중엔 외치지 않는다
		e.set_meta(TAUNT, left)
		return
	e.set_meta(TAUNT, VfxRng.range_f(d.taunt_every.x, maxf(d.taunt_every.y, d.taunt_every.x)))
	if e.data.voice and e.data.voice.say(e, &"taunt"):
		follow(e, d, d.taunt_follow, Vector2(0.25, 0.6))
