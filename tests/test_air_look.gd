extends GdUnitTestSuite
## 띄워서 패기 '위로' 읽기 (AirLook, 20.9 사용자 "위로 띄워야지 몹을"): 그림만 커지고 체공 시간·높이 물리는 그대로,
## 순신 살짝 뜸은 그대로, 그림자 작고 옅게·몸 살짝 크게, 뇌진격 무리 좌우 부채, 띄울 때 흙기둥, 스위치 20.9 차례는 예전 그림.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const DT := 1.0 / 60.0
const SOLDIER := "res://data/enemies/waegun_soldier.tres"


func before_test() -> void:
	AirJuggle.data().enabled = true
	AirJuggle.data().up_look = true


func after_test() -> void:
	AirJuggle.data().enabled = true
	AirJuggle.data().up_look = true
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
	d.up_look = false
	var b := _enemy()
	AirJuggle.launch(b, 70.0)
	var off := _fly(b)
	assert_int(int(on[2])).is_equal(int(off[2]))  # 같은 틱에 내려앉음 (박자·상한 그대로)
	assert_float(float(on[0])).is_equal_approx(float(off[0]), 0.01)  # 물리 높이 그대로
	assert_float(float(off[1])).is_equal_approx(float(off[0]), 0.01)  # 20.9: 그린 = 물리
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
	AirJuggle.data().up_look = false
	assert_vector(AirLook.shadow(e)).is_equal(Vector2.ONE)
	assert_float(AirLook.body_scale(e)).is_equal(1.0)


## 뇌진격 무리: 땅 x 차례로 왼쪽 끝 -1·오른쪽 끝 +1, 높을수록 그만큼 좌우로; 가운데가 더 높음. 내려앉으면 지움.
func test_fan_sides_by_ground_x() -> void:
	var l := _enemy(Vector2(-30, 0))
	var m := _enemy(Vector2(0, 40))
	var r := _enemy(Vector2(30, -40))
	AirLook.fan([r, l, m])
	for e in [l, m, r]:
		AirJuggle.launch(e, 70.0)
	for i in 18:
		for e in [l, m, r]:
			e._physics_process(DT)
	assert_float(AirLook.side_px(l)).is_less(-30.0)
	assert_float(AirLook.side_px(r)).is_greater(30.0)
	assert_float(absf(AirLook.side_px(m))).is_less(0.01)
	assert_float(AirLook.height(m)).is_greater(AirLook.height(l))  # 분수: 가운데 더 높이
	_fly(l)
	assert_bool(l.has_meta(AirLook.SIDE)).is_false()


## 처음 뜰 때만 흙기둥 (공중 다시 띄움엔 없음). 20.9 차례면 없음.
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
	AirJuggle.data().up_look = false
	var o := _enemy(Vector2(300, 0))
	AirJuggle.launch(o, 70.0)
	assert_int(_columns(o)).is_equal(0)


func _columns(e: Enemy) -> int:
	var n := 0
	for c in e.get_parent().get_children():
		if c is AirSlamFx:
			for m in (c as AirSlamFx)._marks:
				if bool(m[3]) and (m[0] as Vector2) == e.global_position:
					n += 1
	return n


## 시험 스위치 세 차례: 위로 (기본) / 20.9 / 끔.
func test_switch_three_ways() -> void:
	var found := false
	for it in TestToggles.items():
		if StringName(it.get("id", &"")) == &"air_juggle":
			found = true
			assert_array(it["names"]).is_equal(["위로", "20.9", "끔"])
			assert_int(int(it["default"])).is_equal(0)
	assert_bool(found).is_true()
