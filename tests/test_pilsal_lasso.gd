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
		a.turned = PilsalLassoAnswer.wind(a.turned, a0, a1, dist, a.rule.wrap_min_px)


func _answer() -> PilsalLassoAnswer:
	var a := PilsalLassoAnswer.new()
	a.rule = _d()
	a.need = deg_to_rad(240.0)
	a.latched = true
	return a


func test_either_way_round_ties_the_horse() -> void:
	for side: float in [1.0, -1.0]:
		var a := _answer()
		_go(100.0, 235.0 * side, 240.0, a)
		assert_bool(a.done()).is_false()
		_go(100.0 + 235.0 * side, 9.0 * side, 240.0, a)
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


## 만주 세 구역 어디에 붙어 있어도 물러선 자리에서 다 감을 만큼 돈다.
func test_room_to_circle_everywhere() -> void:
	var st := load("res://data/stages/manchuria_395.tres") as StageTheme
	var areas: Array[PackedVector2Array] = [st.walk_area]
	for z in st.zones:
		if z and z.walk_area.size() >= 3:
			areas.append(z.walk_area)
	assert_int(areas.size()).is_greater_equal(3)
	var d := _d()
	var need := ceili(240.0 / 360.0 * PilsalLassoAnswer.AROUND)  # 가장 많이 도는 난이도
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
	var d := _d()
	assert_float(d.wrap_room_px).is_greater(d.wrap_min_px)
	assert_array(Array(d.wrap_deg_by_mode)).is_equal([200.0, 240.0, 240.0])
	for mode in 3:  # 걸림 뒤 1초 만에 알아채고, 걷기만으로, 감기는 거리보다 40px 바깥(엄지로 흔들린 길)을
		for id in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
			var h := load("res://data/heroes/%s.tres" % id) as HeroData
			var ring := d.wrap_min_px + 40.0
			var walk := ((ring - 80.0) + deg_to_rad(d.wrap_deg_at(mode)) * ring) / h.move_speed
			var left := d.time_for(mode) - d.lasso_at - d.lasso_flight - 1.0 - walk
			print("[lasso-walk] mode %d %s walk %.2f left %.2f" % [mode, id, walk, left])
			assert_float(left).override_failure_message("%d %s" % [mode, id]).is_greater([2.5, 1.5, 0.8][mode])


## 달릴 길은 막히지 않은 쪽으로 그어 보인다. 둘 다 트였으면 가던 쪽.
func test_path_points_to_the_open_side() -> void:
	var s := PilsalPushPlan.Space.new()
	s.rocks = PackedVector3Array([Vector3(0, 235, 60)])
	assert_float(PilsalLassoAnswer.roomy_side(s, Vector2.ZERO, 0.0, 235.0, Vector2.ZERO)).is_equal(-1.0)
	s.rocks = PackedVector3Array([Vector3(0, -235, 60)])
	assert_float(PilsalLassoAnswer.roomy_side(s, Vector2.ZERO, 0.0, 235.0, Vector2.ZERO)).is_equal(1.0)
	s.rocks = PackedVector3Array()
	assert_float(PilsalLassoAnswer.roomy_side(s, Vector2.ZERO, 0.0, 235.0, Vector2(0, 300))).is_equal(1.0)  # 아래로 = 각이 느는 쪽
	assert_float(PilsalLassoAnswer.roomy_side(s, Vector2.ZERO, 0.0, 235.0, Vector2(0, -300))).is_equal(-1.0)


## 1/3마다 한 겹: 휘청은 늘 때만, 되돌면 겹이 준다.
func test_one_layer_each_third() -> void:
	assert_int(PilsalLassoAnswer.layers(0.32)).is_equal(0)
	assert_int(PilsalLassoAnswer.layers(1.0 / 3.0)).is_equal(1)
	assert_int(PilsalLassoAnswer.layers(1.0)).is_equal(3)
	var b := PilsalLassoBody.new()
	assert_bool(b.wrap(1, -50.0)).is_true()
	assert_float(b.side).is_equal(-1.0)
	assert_bool(b.wrap(1, 50.0)).is_false()
	assert_bool(b.wrap(0, 50.0)).is_false()
	assert_float(b.side).is_equal(-1.0)


## 넘어지는 몸: 서 있다가 눕고, 일어나면 똑바로.
func test_body_falls_and_rises() -> void:
	assert_float(PilsalLassoBody.turn_at(INF, 1.0, -1.0, -1.0)).is_equal(0.0)
	assert_float(PilsalLassoBody.turn_at(INF, -1.0, 2.5, -1.0)).is_equal_approx(-PilsalLassoBody.DOWN_TURN, 0.01)
	assert_float(PilsalLassoBody.turn_at(INF, 1.0, 3.0, PilsalLassoBody.RISE)).is_equal_approx(0.0, 0.001)


## 땅에 끌리는 밧줄: 늘어지면 땅에 닿고 뚫지 않으며, 팽팽하면 뜬다.
func test_slack_rope_lies_on_the_ground() -> void:
	var a := Vector2(0, -20)
	var b := Vector2(230, -40)
	var r := DragRope.make(a, b, 15)
	r.set_length(a.distance_to(b) * 1.2)
	for i in 120:
		r.drag(1.0 / 60.0, a, b, Vector2(0, 2), Vector2(230, 2), 0.35)
	assert_int(r.touching.size()).is_greater(2)
	for p in r.points:
		assert_float(p.y).is_less_equal(2.01)
	r.set_length(a.distance_to(b))
	for i in 120:
		r.drag(1.0 / 60.0, a, b, Vector2(0, 2), Vector2(230, 2), 0.35)
	assert_int(r.touching.size()).is_equal(0)


## 창 동안 카메라는 둘 사이 가운데 (메인 12-24). 갈로한은 넘어진 자리에 그대로.
func test_camera_goes_midway_and_he_stays_down() -> void:
	assert_vector(PilsalMidCam.at(Vector2(100, 0), Vector2(100, -240), 1.0)).is_equal(Vector2(0, (-240.0 - PilsalMidCam.BOSS_TALL) * 0.5 - PilsalMidCam.LOW))  # 두 몸의 머리까지
	assert_vector(PilsalMidCam.at(Vector2(100, 0), Vector2(100, -240), 0.0)).is_equal(Vector2.ZERO)
	assert_float(_d().slump_gap).is_equal(0.0)


## 답 창 카메라 → 기꺾 카메라로 이어받으면 하나만 남고, 돌아갈 자리는 영웅.
func test_groggy_camera_takes_over() -> void:
	var cam: Camera2D = auto_free(Camera2D.new())
	add_child(cam)
	assert_bool(PilsalMidCam.hand_over(cam)).is_false()
	var n := PilsalMidCam.new()
	n.name = PilsalMidCam.NODE
	n.cam = cam
	n.set_process(false)
	cam.add_child(n)
	assert_bool(PilsalMidCam.hand_over(cam)).is_true()
	assert_object(cam.get_node_or_null(PilsalMidCam.NODE)).is_null()


## 고리는 두 정강이를 함께 두른다: 어느 쪽을 보고 서도, 벌려 서도, 누워도 (12-24 사용자 "얼라인이 잘 안맞네").
func test_the_ring_goes_round_both_shins() -> void:
	var stands := {
		"앞": [Vector2(-22, 0), Vector2(-18, -50), Vector2(24, 3), Vector2(19, -48)],
		"옆": [Vector2(-34, -4), Vector2(-14, -52), Vector2(30, 8), Vector2(16, -46)],
		"뒤": [Vector2(20, 2), Vector2(17, -50), Vector2(-22, -3), Vector2(-18, -50)],
	}
	for k: String in stands:
		var s := PackedVector2Array(stands[k])
		for level in 3:
			var hull := PackedVector2Array()
			for i in 24:
				hull.append(LassoLegs.ring(s, 16.0, TAU * i / 24.0, level))
			var t := lerpf(LassoLegs.UP.x, LassoLegs.UP.y, level / 2.0)
			for at: Vector2 in [s[0].lerp(s[1], t), s[2].lerp(s[3], t)]:
				assert_bool(Geometry2D.is_point_in_polygon(at, hull)).override_failure_message("%s 겹 %d" % [k, level]).is_true()


## 넘어져 다리를 접어도 네 자리의 가운데를 몸이 누운 방향으로 두른다.
func test_the_ring_lies_down_with_him() -> void:
	var s := PackedVector2Array([Vector2(-60, -10), Vector2(-20, -30), Vector2(-50, -34), Vector2(-14, -8)])
	var mid := (s[0] + s[1] + s[2] + s[3]) * 0.25
	var a := LassoLegs.lying(s, 32.0, 1.38, 0.0, 1.0)
	var b := LassoLegs.lying(s, 32.0, 1.38, PI, 1.0)
	assert_vector((a + b) * 0.5).is_equal_approx(mid, Vector2.ONE * 0.01)
	assert_float(absf(a.y - b.y)).is_greater(absf(a.x - b.x))  # 누운 몸엔 세로 고리


## 앞쪽 반은 몸 앞(보는 쪽, 아래)에 온다.
func test_the_front_half_is_in_front() -> void:
	var s := PackedVector2Array([Vector2(-22, 0), Vector2(-18, -50), Vector2(24, 0), Vector2(19, -50)])
	assert_float(LassoLegs.ring(s, 16.0, PI * 0.5, 0.0).y).is_greater(LassoLegs.ring(s, 16.0, -PI * 0.5, 0.0).y)
	assert_float(LassoLegs.ring(s, 16.0, 0.0, 0.0).x).is_greater(LassoLegs.ring(s, 16.0, PI, 0.0).x)


## 안쪽에 머물면 천천히 풀리고, 잠깐 스치면 그대로다 (12-24).
func test_staying_inside_lets_it_slip() -> void:
	var d := _d()
	assert_float(d.wrap_slip_deg).is_greater(0.0)
	assert_float(rad_to_deg(PilsalLassoAnswer.slipped(deg_to_rad(120.0), 1.0, 60.0))).is_equal_approx(60.0, 0.1)
	assert_float(rad_to_deg(PilsalLassoAnswer.slipped(deg_to_rad(-20.0), 1.0, 60.0))).is_equal_approx(0.0, 0.1)
	var a := _answer()
	a.turned = deg_to_rad(100.0)
	for i in 20:  # 0.33초
		a._slip(100.0, 10.0 + i / 60.0)
	assert_float(rad_to_deg(a.turned)).is_equal_approx(100.0, 0.1)
	for i in range(20, 90):
		a._slip(100.0, 10.0 + i / 60.0)
	assert_float(rad_to_deg(a.turned)).is_less(70.0)
	var left := a.turned
	a._slip(200.0, 12.0)
	assert_float(a.turned).is_equal(left)


## 길은 영웅 발밑에서 시작해 둘레에 닿고, 줄곧 바깥으로 나간다.
func test_the_path_leads_out_from_the_feet() -> void:
	for way: float in [1.0, -1.0]:
		var feet := Vector2(30, 80)
		assert_vector(LassoPathArt.lead_spot(feet, 175.0, way, 0.0)).is_equal_approx(feet, Vector2.ONE * 0.01)
		assert_float(LassoPathArt.lead_spot(feet, 175.0, way, 1.0).length()).is_equal_approx(175.0, 0.01)
		var was := feet.length()
		for i in range(1, 11):
			var at := LassoPathArt.lead_spot(feet, 175.0, way, i / 10.0)
			assert_float(at.length()).is_greater(was)
			was = at.length()


## 안쪽에서 헛돈 각만큼 시작 각이 따라 옮겨 온다: 밧줄·길은 늘 지금 영웅 쪽에서 이어진다.
func test_the_start_follows_wasted_turns() -> void:
	var b := auto_free(load("res://scenes/enemy.tscn").instantiate()) as Enemy
	b.data = load("res://data/enemies/boss_general.tres")
	add_child(b)
	b.set_physics_process(false)
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	p.set_physics_process(false)
	b.target = p
	var a := _answer()
	for deg: float in [0.0, 40.0, 80.0]:  # 붙어서 80도 헛돎
		p.global_position = b.global_position + Vector2.from_angle(deg_to_rad(deg)) * 90.0
		a.tick(b)
	assert_float(a.turned).is_equal(0.0)
	assert_float(rad_to_deg(a.start_angle)).is_equal_approx(80.0, 0.5)
	for deg: float in [80.0, 100.0, 130.0]:  # 밖에서 50도
		p.global_position = b.global_position + Vector2.from_angle(deg_to_rad(deg)) * 180.0
		a.tick(b)
	assert_float(rad_to_deg(a.start_angle + a.turned)).is_equal_approx(130.0, 0.5)
	assert_float(rad_to_deg(a.start_angle)).is_equal_approx(80.0, 0.5)
