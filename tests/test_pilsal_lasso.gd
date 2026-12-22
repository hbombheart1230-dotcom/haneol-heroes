extends GdUnitTestSuite
## 갈로한 '올가미 감기' (12-22 사용자): 크게 돌면 감기고, 되돌면 그만큼만 풀리고, 붙어 있으면 안 감긴다. 전장 끝에서도 돌 자리가 난다.

const DATA := "res://data/combat/pilsal_answer/galohan_lasso.tres"


func _d() -> PilsalAnswerData:
	return load(DATA) as PilsalAnswerData


func _go(from_deg: float, by_deg: float, dist: float, a: PilsalLassoAnswer) -> void:
	var steps := int(absf(by_deg) / 3.0)
	for i in steps:
		var a0 := deg_to_rad(from_deg + by_deg * i / steps)
		var a1 := deg_to_rad(from_deg + by_deg * (i + 1) / steps)
		a.turned = PilsalLassoAnswer.wind(a.turned, a0, a1, dist, a.data.wrap_min_px)


func _answer() -> PilsalLassoAnswer:
	var a := PilsalLassoAnswer.new()
	a.data = _d()
	a.latched = true
	return a


func test_either_way_round_ties_the_horse() -> void:
	for side: float in [1.0, -1.0]:
		var a := _answer()
		_go(100.0, 265.0 * side, 240.0, a)
		assert_bool(a.done()).is_false()
		_go(100.0 + 265.0 * side, 9.0 * side, 240.0, a)
		assert_bool(a.done()).is_true()


## 되돌아가면 돌아간 만큼만 준다 (처음부터 다시가 아님).
func test_going_back_unwinds_only_that_much() -> void:
	var a := _answer()
	_go(0.0, 180.0, 240.0, a)
	_go(180.0, -60.0, 240.0, a)
	assert_float(rad_to_deg(a.turned)).is_equal_approx(120.0, 0.5)


## 붙어 패며 아무리 돌아도 안 감기고, 감아 둔 것이 풀리지도 않는다.
func test_hugging_the_horse_does_nothing() -> void:
	var a := _answer()
	_go(0.0, 90.0, 240.0, a)
	_go(90.0, 720.0, 130.0, a)
	assert_float(rad_to_deg(a.turned)).is_equal_approx(90.0, 0.5)


## 내닫기처럼 한 틱에 크게 움직여도 인정.
func test_a_dash_counts() -> void:
	assert_float(rad_to_deg(PilsalLassoAnswer.wind(0.0, 0.0, deg_to_rad(55.0), 240.0, 200.0))).is_equal_approx(55.0, 0.1)
	assert_float(rad_to_deg(PilsalLassoAnswer.wind(0.0, deg_to_rad(170.0), deg_to_rad(-170.0), 240.0, 200.0))).is_equal_approx(20.0, 0.1)


## 만주 세 구역 어디에 붙어 있어도 물러선 자리에서 270도 넘게 돈다.
func test_room_to_circle_everywhere() -> void:
	var st := load("res://data/stages/manchuria_395.tres") as StageTheme
	var areas: Array[PackedVector2Array] = [st.walk_area]
	for z in st.zones:
		if z and z.walk_area.size() >= 3:
			areas.append(z.walk_area)
	assert_int(areas.size()).is_greater_equal(3)
	var d := _d()
	var need := ceili(d.wrap_deg / 360.0 * PilsalLassoAnswer.AROUND)
	var far := 0.0
	var n := 0
	for area in areas:
		var s := PilsalPushPlan.Space.new()
		s.area = area
		for x in range(-900, 901, 90):
			for y in range(-1400, 1401, 100):
				var at := Vector2(x, y)
				if not WalkArea.contains(area, at):
					continue
				var to := PilsalLassoAnswer.roomy(s, at, d.wrap_room_px)
				far = maxf(far, at.distance_to(to))
				n += 1
				assert_int(PilsalLassoAnswer._open(s, to, d.wrap_room_px)).override_failure_message("%s → %s" % [at, to]).is_greater_equal(need)
	print("[lasso-room] spots %d farthest step back %.0f" % [n, far])


## 못 막은 마지막 돌진은 갈로한 제자리에서 시작한다 (범위 원의 가운데 = 영웅 자리가 아니라, 12-22 검토).
func test_final_ride_starts_from_galohan() -> void:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	p.set_physics_process(false)
	p.global_position = Vector2(0, 300)
	var e := auto_free(load("res://scenes/enemy.tscn").instantiate()) as Enemy
	e.data = load("res://data/enemies/boss_general.tres")
	add_child(e)
	e.set_physics_process(false)
	e.target = p
	var ride := EnemyAttackData.new()
	ride.kind = EnemyAttackData.Kind.CHARGE
	e.attack.data = ride
	e.attack.aim_origin = e.global_position
	e.attack.set_meta(BossPilsalAnswer.ATTACK_MUST, e.get_instance_id())
	PilsalRange.start(e)
	PilsalRange.tick(e)
	assert_vector(e.attack.aim_origin).is_equal(e.global_position)
	PilsalRange.clear(e)


## 소품이 둘레를 막으면 비켜 선다.
func test_room_avoids_solid_props() -> void:
	var s := PilsalPushPlan.Space.new()
	s.rocks = PackedVector3Array([Vector3(235, 0, 40), Vector3(-235, 0, 40)])
	var to := PilsalLassoAnswer.roomy(s, Vector2.ZERO, 235.0)
	assert_int(PilsalLassoAnswer._open(s, to, 235.0)).is_greater_equal(18)


func test_galohan_uses_the_lasso_not_the_bar() -> void:
	var f := load("res://data/combat/boss_frame_galohan.tres") as BossFrameData
	assert_float(f.check_time).is_equal(0.0)
	assert_bool(f.pilsal_must_hit).is_true()
	assert_int(f.pilsal_answer.kind).is_equal(PilsalAnswerData.Kind.LASSO)
	assert_object(f.pilsal_answer.rope).is_not_null()
	var d := _d()
	assert_float(d.wrap_room_px).is_greater(d.wrap_min_px)
	# 가장 느린 영웅(광개토 342px/s)이 걸어서만 270도: 반응 0.6초를 넣고도 창 안
	var walk := deg_to_rad(d.wrap_deg) * d.wrap_room_px / 342.0
	assert_float(d.time - 0.6 - walk).is_greater(0.8)
