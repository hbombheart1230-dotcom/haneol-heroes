extends GdUnitTestSuite
## 대장 원소 (12-20 와키 바람): 스위치 '대장 원소' 지금(기본)/새로, 부채꼴 획은 판정 호 안에서 그어지고(사임당 틀) 등급만큼 획·가루가 는다.

var _was := false


func before_test() -> void:
	_was = BossElementSwitch.is_on()


func after_test() -> void:
	BossElementSwitch.set_on(_was)
	VfxRng.reset()


func _wind() -> BossElementSet:
	return load("res://data/vfx/element/waki_wind.tres") as BossElementSet


func test_switch_default_now() -> void:
	var t := load("res://data/feel/test_toggles.tres") as TestTogglesData
	var found := false
	for it in t.items:
		if String(it.get("id", "")) == "boss_element":
			found = true
			assert_int(int(it["default"])).is_equal(0)
			assert_array(it["parts"][0]["values"]).is_equal([false, true])
	assert_bool(found).is_true()
	assert_bool((load(BossElementSwitch.PATH) as BossElementSwitch).on).is_false()


func test_waki_set_has_wind_cone() -> void:
	var fx := load("res://data/vfx/enemy/waki_fx.tres") as EnemyFxSet
	assert_object(fx.element).is_not_null()
	assert_str(String(fx.element.element)).is_equal("wind")
	assert_object(fx.element.strike_for(EnemyAttackData.Kind.CONE)).is_not_null()
	assert_object(fx.element.strike_for(EnemyAttackData.Kind.SLAM)).is_null()


## 사임당 틀 곡선 1-(1-k)², 칼 닿음 박자 (12-20 메인 A): 닿는 순간 85% 그어져 있고, 정점은 +33ms 안팎.
func test_saimdang_timing() -> void:
	var c := _wind().cone
	assert_float(StrokeReveal.progress(c.start_age(), c.draw_on)).is_equal_approx(0.85, 0.01)
	assert_float(c.draw_on - c.start_age()).is_between(0.025, 0.04)
	assert_float(c.start_age()).is_between(0.04, 0.06)  # 닿기 0.05초 전부터 그어진 셈
	assert_float(c.grow).is_greater(1.0)


## 등급: 보통(3) < 어려움·지옥(4) — 획 수·가루 수로만.
func test_tier_adds_strokes_and_dust() -> void:
	var c := _wind().cone
	assert_int(c.strokes(4)).is_greater(c.strokes(3))
	assert_int(c.dust(4)).is_greater(c.dust(3))


## 획은 부채 반지름 안 (판정 밖 영웅을 덮지 않게): 길 위 모든 점이 반지름 × 1.1 안, 반각 × sweep_k 안.
func test_cone_stroke_stays_in_fan() -> void:
	var c := _wind().cone
	var parent := Node2D.new()
	add_child(parent)
	var strokes := ElementStrokeFx.cone(parent, c, Vector2.ZERO, Vector2.DOWN, 190.0, 100.0, 1.0, 4)
	assert_int(strokes.size()).is_equal(c.strokes(4))
	for k in strokes.size():  # 바람 줄(뒤따르는 획)은 앞질러 나가니 각은 본 획만
		var s := strokes[k]
		for i in 11:
			var p := s.point(i / 10.0)
			assert_float(p.length()).is_less_equal(190.0 * (1.07 + c.echo_flare))  # 바람 줄은 바깥으로 벌어짐 (echo_flare)
			if k == 0:
				assert_float(absf(p.angle_to(Vector2.DOWN))).is_less_equal(deg_to_rad(50.0) * c.sweep_k + 0.01)
	parent.free()


## 번갈아 쓸림 (3연 베기).
func test_side_alternates() -> void:
	var n := Node.new()
	var a := BossElementFx.next_side(n)
	var b := BossElementFx.next_side(n)
	assert_float(a).is_equal(-b)
	n.free()


## 지금이면 원소 획을 걸지 않는다.
func test_off_draws_nothing() -> void:
	BossElementSwitch.set_on(false)
	assert_bool(BossElementFx.strike(null, EnemyAttackData.new(), load("res://data/vfx/enemy/waki_fx.tres"), Vector2.ZERO,
		3, 1.0)).is_false()
