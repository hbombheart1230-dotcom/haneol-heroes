extends GdUnitTestSuite
## 띄워서 패기 '위로' 읽기 (AirLook, 20.9 사용자 "위로 띄워야지 몹을"): 그림만 커지고 체공 시간·높이 물리는 그대로,
## 순신 살짝 뜸은 그대로, 그림자 작고 옅게·몸 살짝 크게, 뇌진격 무리 높이 엇갈림 (좌우 없음), 띄울 때 흙기둥,
## 공중 몸은 넉백에도 옆으로 안 감 (12-17 곧장 위), 시험 스위치 없음 (기본).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const DT := 1.0 / 60.0
const SOLDIER := "res://data/enemies/waegun_soldier.tres"


func before_test() -> void:
	AirJuggle.data().enabled = true
	GameTime.reset()  # 남은 멈춤이 Engine.time_scale을 낮추면 move_and_slide 거리가 준다 (20.11 전체 실행: 끌림 -60 → -20)


func after_test() -> void:
	AirJuggle.data().enabled = true
	EnemyAttack.active_windups = 0


func _enemy(at := Vector2.ZERO) -> Enemy:
	var d := (load(SOLDIER) as EnemyData).duplicate() as EnemyData
	d.move_speed = 0.0
	d.max_hp = 100000
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = d
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = at
	return e


## [물리 꼭대기, 그린 꼭대기, 내려앉은 틱] — 띄운 뒤 땅에 닿을 때까지.
func _fly(e: Enemy) -> Array:
	var peak := 0.0
	var drawn := 0.0
	for i in 200:
		e._physics_process(DT)
		peak = maxf(peak, AirJuggle.height(e))
		drawn = maxf(drawn, AirLook.height(e))
		if not AirJuggle.flying(e):
			return [peak, drawn, i]
	return [peak, drawn, -1]


func test_drawn_higher_same_air_time() -> void:
	var d := AirJuggle.data()
	var a := _enemy()
	AirJuggle.launch(a, 70.0)
	var on := _fly(a)
	assert_float(float(on[0])).is_equal_approx(70.0, 1.0)  # 물리 높이 그대로 (박자·상한 그대로)
	assert_float(float(on[1])).is_between(140.0, d.up_max_px)  # 위로: 몸 하나 반 넘게, 꼭대기 아래로 눌림


func test_lift_curve_soft_cap() -> void:
	var d := AirJuggle.data()
	assert_float(AirLook.lift(10.0)).is_greater(10.0 * d.up_mult * 0.95)  # 낮을 땐 거의 up_mult배
	assert_float(AirLook.lift(1000.0)).is_less_equal(d.up_max_px)  # 아무리 높아도 up_max_px 아래
	assert_float(AirLook.lift(125.0)).is_greater(AirLook.lift(70.0))  # 다시 띄우면 더 높이


func test_pop_unchanged() -> void:
	var e := _enemy()
	AirJuggle.pop(e, 35.0)
	for i in 10:
		e._physics_process(DT)
	assert_float(AirLook.height(e)).is_equal_approx(AirJuggle.height(e), 0.001)  # 순신 칼바람: 그대로
	assert_float(AirLook.rise(e)).is_equal(0.0)


func test_shadow_and_body_follow_height() -> void:
	var e := _enemy()
	assert_vector(AirLook.shadow(e)).is_equal(Vector2.ONE)
	assert_float(AirLook.body_scale(e)).is_equal(1.0)
	AirJuggle.launch(e, 70.0)
	for i in 18:  # 꼭대기 근처
		e._physics_process(DT)
	var s := AirLook.shadow(e)
	assert_float(s.x).is_less(0.8)
	assert_float(s.y).is_less(0.7)
	assert_float(AirLook.body_scale(e)).is_greater(1.05)


## 뇌진격 무리: 가운데가 더 높고 (엇갈림), 좌우로는 안 비킨다. 내려앉으면 자리 지움.
func test_fan_height_only() -> void:
	var l := _enemy(Vector2(-30, 0))
	var m := _enemy(Vector2(0, 40))
	var r := _enemy(Vector2(30, -40))
	AirLook.fan([r, l, m])
	for e in [l, m, r]:
		AirJuggle.launch(e, 70.0)
	for i in 18:
		for e in [l, m, r]:
			e._physics_process(DT)
	assert_float(AirLook.height(m)).is_greater(AirLook.height(l))  # 가운데 더 높이
	_fly(l)
	assert_bool(l.has_meta(AirLook.SIDE)).is_false()


## 곧장 위: 뜨는 순간 남은 넉백을 지우고, 공중에서 맞은 넉백·바깥 날려 뜸에도 땅 자리 그대로. 영웅 쪽 끌림은 남는다.
func test_air_body_never_moves_away() -> void:
	var hero := Node2D.new()
	add_child(auto_free(hero))
	hero.global_position = Vector2(-200, 0)
	var e := _enemy()
	e.target = hero
	e.knockback = Vector2(400, 0)
	e.launch.start(Vector2.RIGHT, 120.0, 0.0, 0.3)  # 바깥 (영웅 반대)
	AirJuggle.launch(e, 70.0)
	assert_vector(e.knockback).is_equal(Vector2.ZERO)
	var p0 := e.global_position
	for i in 20:
		e.apply_knockback(Vector2(300, 0))
		e._physics_process(DT)
	assert_float(e.global_position.distance_to(p0)).is_less(1.0)
	var f := _enemy(Vector2(0, 200))
	f.target = hero
	AirJuggle.launch(f, 70.0)
	f.launch.start(Vector2.LEFT, 60.0, 0.0, 0.2)  # 영웅 쪽 끌림
	GameTime.reset()  # 실행 중에 늦게 걸린 멈춤도 지운다 (거리 시험)
	await get_tree().physics_frame  # 물리 한 칸을 새 배율로 (손으로 굴리는 move_and_slide가 앞 시험의 느린 칸 delta를 쓰지 않게)
	for i in 20:
		f._physics_process(DT)
	assert_float(f.global_position.x).is_less(-40.0)


## 끌려 오며 뜬 몸 (뇌진격): 끌림 동안 낮게 그리고, 끌림이 끝나면 gate_rise초 안에 제 높이로 (모였다가 곧장 위).
func test_pulled_body_drawn_low_then_rises() -> void:
	var hero := Node2D.new()
	add_child(auto_free(hero))
	hero.global_position = Vector2(-300, 0)
	var e := _enemy()
	e.target = hero
	e.launch.start(Vector2.LEFT, 100.0, 0.0, 0.18)  # 영웅 쪽 끌림
	AirJuggle.launch(e, 70.0)
	var free := _enemy(Vector2(0, 300))
	AirJuggle.launch(free, 70.0)
	GameTime.reset()  # 실행 중에 늦게 걸린 멈춤도 지운다 (거리 시험)
	await get_tree().physics_frame  # 물리 한 칸을 새 배율로 (손으로 굴리는 move_and_slide가 앞 시험의 느린 칸 delta를 쓰지 않게)
	for i in 6:  # 0.1초: 아직 끌려 오는 중
		e._physics_process(DT)
		free._physics_process(DT)
	assert_float(AirLook.height(e)).is_less(AirLook.height(free) * 0.3)
	for i in 12:  # 끌림 끝 + gate_rise
		e._physics_process(DT)
		free._physics_process(DT)
	assert_float(AirLook.height(e)).is_equal_approx(AirLook.height(free), 1.0)
	assert_float(e.global_position.x).is_less(-60.0)  # 끌림은 거의 다 왔다 (손으로 굴린 물리 자리는 CI·로컬이 조금 다름)


## 처음 뜰 때만 흙기둥 (공중 다시 띄움엔 없음).
func test_launch_column_only_from_ground() -> void:
	for c in get_children():  # 앞 시험이 남긴 그림 (제 _process에서 지워짐) 은 세지 않게
		if c is AirSlamFx:
			remove_child(c)
			c.queue_free()
	var e := _enemy(Vector2(-300, 0))
	AirJuggle.launch(e, 70.0)
	assert_int(_columns(e)).is_equal(1)
	AirJuggle.launch(e, 70.0)  # 공중 다시 날림
	assert_int(_columns(e)).is_equal(1)


func _columns(e: Enemy) -> int:
	var n := 0
	for c in e.get_parent().get_children():
		if c is AirSlamFx:
			for m in (c as AirSlamFx)._marks:
				if bool(m[3]) and (m[0] as Vector2) == e.global_position:
					n += 1
	return n


## 시험 스위치 없음 (12-17 '위로'가 기본): 화면 시험 스위치 목록에 띄워서 패기가 없다.
func test_no_toggle() -> void:
	for it in TestToggles.items():
		assert_str(String(it.get("id", &""))).is_not_equal("air_juggle")
