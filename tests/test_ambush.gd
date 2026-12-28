extends GdUnitTestSuite
## 4군 숲 매복 (33, 메인 12-28): 양옆 풀숲이 먼저 흔들리고 숨을 멈춘 뒤, 양쪽에서 튀어나온 군사가 저마다 한 적을 획이 닿는 때에 찌르고 반대쪽으로 사라진다.

const EVENT := preload("res://data/stages/setpieces/four_garrisons_pajeo.tres")
const SIZE := Vector2(660, 1174)


func _d() -> AmbushSceneData:
	return EVENT.show.scene as AmbushSceneData


func _foes() -> Array[Vector2]:
	return [Vector2(90, 300), Vector2(250, 420), Vector2(300, 800), Vector2(410, 350), Vector2(600, 640)]


func test_damage_and_call_values_stay() -> void:
	assert_int(EVENT.enemy_damage).is_equal(60)
	assert_float(EVENT.commander_scale).is_equal(0.5)
	assert_int(EVENT.hero_damage).is_equal(0)
	assert_float(EVENT.warn_time).is_equal(2.6)
	assert_float(EVENT.fill_alpha.y).is_equal(0.0)


func test_bushes_shake_first_then_hold_breath_then_burst() -> void:
	var d := _d()
	var burst := EVENT.sweep.strokes[0].from_u
	assert_float(d.bush_shake).is_equal_approx(0.3, 0.05)
	assert_float(d.bush_lead - d.bush_shake).override_failure_message("숨 멈춤").is_between(0.15, 0.5)
	assert_float(EVENT.warn_time + burst - d.bush_lead).override_failure_message("풀숲도 예고 안에서").is_greater(0.0)
	for m in AmbushPlan.make(d, EVENT.sweep, _foes(), SIZE):
		assert_float(m.go_u).is_greater(burst - 0.35)


## 화면 어디나 큰 타 전에 획이 닿고 (맞는 범위 그대로), 양옆이 먼저 · 가운데가 나중.
func test_whole_screen_is_swept_from_both_sides() -> void:
	for y in [0.0, 0.5, 1.0]:
		var edge := EVENT.sweep.land_u(Vector2(5, SIZE.y * y), SIZE)
		var mid := EVENT.sweep.land_u(Vector2(SIZE.x * 0.5, SIZE.y * y), SIZE)
		assert_float(edge).is_less(mid)
		assert_float(mid).is_less(0.0)
		assert_float(EVENT.sweep.land_u(Vector2(SIZE.x - 5, SIZE.y * y), SIZE)).is_equal_approx(edge, 0.01)
	assert_float(EVENT.sweep.blow(Vector2(100, 500), SIZE).x).is_greater(0.9)  # 군사가 달려온 쪽에서 밀려
	assert_float(EVENT.sweep.blow(Vector2(560, 500), SIZE).x).is_less(-0.9)


func test_each_foe_gets_a_man_whose_blade_lands_when_it_falls() -> void:
	var d := _d()
	var men := AmbushPlan.make(d, EVENT.sweep, _foes(), SIZE)
	assert_int(men.size()).is_between(16, 20)
	assert_int(men.filter(func(m: AmbushPlan.Man) -> bool: return m.side > 0.0).size()).is_equal(men.size() / 2)
	for p in _foes():
		var near := men.filter(func(m: AmbushPlan.Man) -> bool: return m.target and m.hit.distance_to(p) < d.stand_off + 10.0)
		assert_int(near.size()).is_equal(1)
		assert_float(near[0].hit_u).is_equal_approx(EVENT.sweep.land_u(p, SIZE), 0.001)
		assert_int(AmbushPlan.cut_cell(d, near[0], near[0].hit_u + 0.001)).is_equal(d.cut_strike)


func test_men_start_and_end_off_screen() -> void:
	var d := _d()
	for m in AmbushPlan.make(d, EVENT.sweep, _foes(), SIZE):
		assert_bool(Rect2(Vector2.ZERO, SIZE).has_point(AmbushPlan.foot(d, m, m.go_u, 1.0))).is_false()
		var end := AmbushPlan.foot(d, m, d.after, 1.0 - d.crowd.uneven_speed).x
		assert_bool(end < 0.0 or end > SIZE.x).override_failure_message("끝나기 전에 다 빠져나간다").is_true()


## 정예·중장은 큰 타에 피해가 들어가므로 그때 양쪽에서 칼이 떨어진다.
func test_strong_foe_is_cut_from_both_sides_at_the_big_blow() -> void:
	var men := AmbushPlan.make(_d(), EVENT.sweep, _foes(), SIZE, [Vector2(330, 500)] as Array[Vector2])
	var on := men.filter(func(m: AmbushPlan.Man) -> bool: return m.target and m.hit_u == 0.0)
	assert_int(on.size()).is_equal(2)
	assert_float(on[0].side * on[1].side).is_equal(-1.0)


## 큰 타를 맡은 군사도, 넓은 화면에서도 끝나기 전에 다 나간다.
func test_men_on_strong_foes_leave_in_time_on_wide_screens() -> void:
	var d := _d()
	for w in [660.0, 1100.0]:
		var at: Array[Vector2] = [Vector2(w * 0.1, 400), Vector2(w * 0.5, 600), Vector2(w * 0.9, 800)]
		for m in AmbushPlan.make(d, EVENT.sweep, _foes(), Vector2(w, 1174), at):
			var x := AmbushPlan.foot(d, m, d.after - 0.15, 1.0 - d.crowd.uneven_speed).x
			assert_bool(x < 0.0 or x > w).override_failure_message("폭 %d: x %d" % [w, x]).is_true()


## 영웅이 달려 화면이 움직이면 숨은 자리는 화면 끝을 따라가고, 적 앞자리는 땅에 남는다.
func test_hiding_place_follows_the_screen() -> void:
	var d := _d()
	var m := AmbushPlan.make(d, EVENT.sweep, _foes(), SIZE)[0]
	var lag := Vector2(200, 0)
	assert_vector(AmbushPlan.foot(d, m, m.go_u, 1.0, lag)).is_equal_approx(m.from + lag, Vector2.ONE)
	assert_vector(AmbushPlan.foot(d, m, m.hit_u, 1.0, lag)).is_equal_approx(m.hit, Vector2.ONE)


## 적이 한곳에 몰려도 군사는 서로 34px 넘게 떨어진다 (메인 12-28).
func test_men_keep_apart_even_on_a_tight_crowd() -> void:
	var d := _d()
	var foes: Array[Vector2] = [Vector2(170, 180), Vector2(230, 240), Vector2(120, 260), Vector2(480, 200), Vector2(520, 250), Vector2(560, 300)]
	var men := AmbushPlan.make(d, EVENT.sweep, foes, SIZE)
	for u in [-1.1, -0.9, -0.75, -0.6, -0.45, -0.3]:
		var at := PackedVector2Array()
		for m in men:
			at.append(AmbushPlan.foot(d, m, u, 1.0))
		var push := AmbushPlan.apart(at, d.gap)
		for i in at.size():
			for k in range(i + 1, at.size()):
				var far := (at[i] + Vector2(0, push[i])).distance_to(at[k] + Vector2(0, push[k]))
				assert_float(far).override_failure_message("u %.2f: %d·%d 사이 %.0f" % [u, i, k, far]).is_greater(34.0)


## 찌른 군사는 서지 않고 적을 지나쳐 달린다.
func test_men_run_through_after_the_thrust() -> void:
	var d := _d()
	for m in AmbushPlan.make(d, EVENT.sweep, _foes(), SIZE):
		var a := AmbushPlan.foot(d, m, m.hit_u + 0.01, 1.0).x
		assert_float((AmbushPlan.foot(d, m, m.hit_u + 0.11, 1.0).x - a) * m.side).is_greater(35.0)


## 무리를 복사해 붙인 듯 보이지 않게: 치는 때·나오는 때·크기가 저마다 다르다.
func test_men_differ() -> void:
	var d := _d()
	assert_float(d.crowd.uneven_size).is_equal_approx(0.06, 0.001)
	assert_float(d.hero_clear).is_greater_equal(100.0)
	var hits := {}
	var goes := {}
	for m in AmbushPlan.make(d, EVENT.sweep, _foes(), SIZE):
		hits[snappedf(m.hit_u, 0.01)] = true
		goes[snappedf(m.go_u, 0.005)] = true
	assert_int(hits.size()).is_greater(9)
	assert_int(goes.size()).is_greater(9)
