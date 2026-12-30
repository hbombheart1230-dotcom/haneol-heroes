extends GdUnitTestSuite
## 늦은 틀에서도 시계는 같다 (EnemyThink.own_clock, 12-30): 같은 시간을 한 그리기 틀 1걸음씩과 3걸음씩으로 돌려 기마의 각·빠르기·기다림과 방패 벽이 같다.
## 싸움 시계는 진짜처럼 그리기 틀마다 한 번만 흐른다.

const DT := 1.0 / 60.0
const HEAVY := ["fg_rider", "gu_yan_rider", "yodong_rider"]
const LIGHT := ["manchuria_ring_rider", "yodong_ring_rider"]

var hero: Player
var sp: EnemySpawner
var now := 100.0


func after_test() -> void:
	_drop()


func _drop() -> void:
	if is_instance_valid(sp):
		sp.free()
	if is_instance_valid(hero):
		hero.free()
	ShieldMarch.clear()
	AttackTokens.clear()
	CommanderFormation.reset()
	BossSim.reset_globals()


func _world(hero_at: Vector2) -> void:
	_drop()
	hero = Player.new()
	var h := Health.new()
	h.name = "Health"
	hero.add_child(h)
	add_child(hero)
	hero.set_physics_process(false)
	hero.health.max = 100000
	hero.health.current = 100000
	hero.global_position = hero_at
	sp = EnemySpawner.new()
	sp.enemy_scene = preload("res://scenes/enemy.tscn")
	sp.target = hero
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	now = 100.0
	EnemyAttack.clock = func() -> float: return now


func _put(id: String, at: Vector2) -> Enemy:
	var e: Enemy = sp.spawn_at(load("res://data/enemies/%s.tres" % id), at)
	e.global_position = at
	e.set_physics_process(false)
	return e


## steps걸음을 한 그리기 틀에 per걸음씩.
func _run(list: Array, steps: int, per: int) -> void:
	for i in steps:
		if i % per == 0:
			now += DT * per
		for e: Enemy in list:
			e.think_pf = -1 if i % per == 0 else Engine.get_process_frames()
			e.think_ph = -1  # 물리 틀 번호는 걸음마다 다르다
			e._physics_process(DT)


## 옆을 보던 기마를 0.25초와 0.5초에 본다: [각, 빠르기, 선 지, 미룬 초, 자리] 둘.
func _ride(id: String, far: float, per: int) -> Array:
	_world(Vector2(0, far))
	var e := _put(id, Vector2.ZERO)
	var s := RiderStance.of(e)
	s.heading = Vector2.RIGHT
	e.attack.hold_left = 0.0
	e.attack._cooldown = DT * 3.0
	var out := []
	for half in 2:
		_run([e], 15, per)
		out.append([s.heading.angle(), s.speed, s.stood, s._waited, e.global_position])
	return out


func test_a_rider_turns_speeds_up_and_waits_the_same_on_late_frames() -> void:
	for id: String in HEAVY + LIGHT:
		for far: float in [300.0, 900.0]:  # 서서 돌아서기 · 멀리서 달려오기
			var one := _ride(id, far, 1)
			var three := _ride(id, far, 3)
			for k in 2:
				var why := "%s %d %d: %s / %s" % [id, far, k, one[k], three[k]]
				assert_float(three[k][0]).override_failure_message("각 " + why).is_equal_approx(one[k][0], 0.12)
				assert_float(three[k][1]).override_failure_message("빠르기 " + why).is_equal_approx(one[k][1], 15.0)
				assert_float(three[k][2]).override_failure_message("선 지 " + why).is_equal_approx(one[k][2], 0.06)
				assert_float(three[k][3]).override_failure_message("기다림 " + why).is_equal_approx(one[k][3], 0.06)
				assert_vector(three[k][4]).override_failure_message("자리 " + why).is_equal_approx(one[k][4], Vector2(8, 8))
			var last := "%s %d: %s" % [id, far, one[1]]
			assert_float(one[1][0]).override_failure_message("돌지 않음 " + last).is_greater(1.0)  # 견줄 만큼 움직였나
			if far > 500.0:
				assert_float(one[1][1]).override_failure_message("안 빨라짐 " + last).is_greater(50.0)
			else:
				assert_float(one[1][3]).override_failure_message("안 기다림 " + last).is_greater(0.3)


## 방패 벽은 제 시계(싸움 시계의 차)로 나아가 원래 같다: 그대로인지 지킨다.
func test_the_shield_wall_marches_the_same_on_late_frames() -> void:
	var got := []
	for per: int in [1, 3]:
		_world(Vector2(200, 0))
		var g: Array = []
		for i in 3:
			g.append(_put("yodong_shieldman", Vector2(-120 + 120 * i, -470)))
		for x: float in [-60.0, 60.0]:
			g.append(_put("waegun_soldier", Vector2(x, -620)))
		_run(g, 90, per)
		var b := ShieldMarch.band_of(g[0])
		assert_object(b).is_not_null()
		var from := b.at
		hero.global_position = Vector2(-300, 0)  # 줄이 돌아서게
		_run(g, 90, per)
		b = ShieldMarch.band_of(g[0])
		assert_object(b).is_not_null()
		got.append([b.at, b.front.angle(), b.clock, b.shields.size(), b.at.distance_to(from), g[1].global_position])
	var why := "%s / %s" % got
	assert_vector(got[1][0]).override_failure_message(why).is_equal_approx(got[0][0], Vector2(12, 12))
	assert_float(got[1][1]).override_failure_message(why).is_equal_approx(got[0][1], 0.08)
	assert_float(got[1][2]).override_failure_message(why).is_equal_approx(got[0][2], 0.06)
	assert_int(got[1][3]).override_failure_message(why).is_equal(got[0][3])
	assert_vector(got[1][5]).override_failure_message(why).is_equal_approx(got[0][5], Vector2(15, 15))
	assert_float(got[0][4]).override_failure_message(why).is_greater(20.0)


## 비켜서기·물러남은 하는 동안과 끝난 바로 뒤 걸음까지 새로 센다 (끝난 빠르기로 더 가지 않게). 보통 졸병은 예전처럼 건너뛴다.
func test_measured_moves_are_never_reused() -> void:
	_world(Vector2(0, 900))
	var e := _put("waegun_soldier", Vector2.ZERO)
	EnemyThink.fresh(e, false)
	assert_bool(_late(e)).is_false()
	for key: StringName in [BossFrameStep.STEP, BossFallBack.META]:
		e.set_meta(key, {})
		assert_bool(_late(e)).override_failure_message(key).is_true()
		e.remove_meta(key)
		assert_bool(_late(e)).override_failure_message(key).is_true()
		assert_bool(_late(e)).override_failure_message(key).is_false()
	e.set_meta(BossEscortWalk.YIELD, [now + 1.0, Vector2.RIGHT, Vector2.ZERO])  # 호위에게 자리를 내주는 동안만 (12-30)
	assert_bool(_late(e)).is_true()
	now += 2.0
	assert_bool(_late(e)).is_true()
	assert_bool(_late(e)).is_false()


## 같은 그리기 틀의 다음 걸음.
func _late(e: Enemy) -> bool:
	e.think_ph = -1
	return EnemyThink.fresh(e, false)
