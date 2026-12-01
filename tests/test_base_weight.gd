extends GdUnitTestSuite
## 기본 무게감 (A·B·C): 보이는 무게 (먹 그림자·착지 눌림·멈칫·멈출 때 앞쏠림), 이동 수치 조금 (속도 −10~12%·감속·대시 충전),
## 영웅별 무게 차이 (순신 날렵 · 광개토 묵직 · 세종·사임당 중간). 대시 거리·충전 수·플릭 기준은 그대로.

const HEROES := ["yi_sun_sin", "gwanggaeto", "shin_saimdang", "sejong"]
const DT := 1.0 / 60.0


func _hero(id: String) -> HeroData:
	return load("res://data/heroes/%s.tres" % id) as HeroData


## 기본 무게감(A)에서 −10~12% 내렸던 속도(305·265·295·295)를 F2(사용자 2026-11-29, 테스터 "이동이 답답해 자꾸 대시만")에서
## +15% 올렸다: 정해진 값 그대로인지 본다 (영웅 무게 순서는 아래 시험이 지킨다).
const F2_SPEED := {"yi_sun_sin": 351.0, "gwanggaeto": 305.0, "shin_saimdang": 339.0, "sejong": 339.0}
## 시험판 6 하데스 비교 안 A (2026-11-30): F2 값에서 +12% (달리기 동작을 덜 늦추고 보폭을 맞추려고).
## 사임당은 걷는 영웅이라 걷기 그대로, 너무 느리지 않게 +5% (걷기 동작 배율도 1.05로 같이: 발 미끄러짐 없게, 사용자 2026-11-30).
const A6_SPEED := {"yi_sun_sin": 393.0, "gwanggaeto": 342.0, "shin_saimdang": 356.0, "sejong": 380.0}
const A_SPEED := {"yi_sun_sin": 305.0, "gwanggaeto": 265.0, "shin_saimdang": 295.0, "sejong": 295.0}


func test_speed_after_hades_plan_a_and_softer_stops() -> void:
	var soldier := (load("res://data/enemies/waegun_soldier.tres") as EnemyData).move_speed
	for id in HEROES:
		var h := _hero(id)
		assert_float(h.move_speed).override_failure_message(id).is_equal(A6_SPEED[id])
		var up := 1.05 if id == "shin_saimdang" else 1.12
		assert_float(h.move_speed / float(F2_SPEED[id])).override_failure_message(id).is_equal_approx(up, 0.005)
		assert_float(F2_SPEED[id] / float(A_SPEED[id])).override_failure_message(id).is_equal_approx(1.15, 0.006)
		assert_float(h.move_decel_time).override_failure_message(id).is_greater_equal(0.08)
		assert_float(h.move_speed / soldier).override_failure_message(id).is_greater(1.2)  # 시험판 8 사용자 "1.6은 어떤데?" → 안 16: 잡몹을 안 A의 1.6배로 (두 배 넘게 → 1.2배 넘게, 광개토 342 ÷ 병사 272 ≈ 1.26)


func test_weight_order_nimble_to_heavy() -> void:
	var yi := _hero("yi_sun_sin")
	var gw := _hero("gwanggaeto")
	var sj := _hero("sejong")
	var sm := _hero("shin_saimdang")
	assert_float(yi.move_speed).is_greater(sj.move_speed)
	assert_float(sj.move_speed).is_greater(gw.move_speed)
	assert_float(sm.move_speed).is_greater(gw.move_speed)  # 걷는 사임당도 무거운 광개토보다는 빠르게
	assert_float(gw.move_decel_time).is_greater(sm.move_decel_time)
	assert_float(sm.move_decel_time).is_greater(yi.move_decel_time)
	assert_float(gw.land_trauma).is_greater(0.0)  # 광개토만 착지 흔들림
	assert_float(yi.land_trauma).is_equal(0.0)
	assert_float(gw.land_hold).is_greater(yi.land_hold)
	assert_float(gw.shadow_alpha).is_greater(yi.shadow_alpha)
	assert_int(yi.max_dash_charges).is_equal(4)  # 연속 대시는 그대로
	assert_float(yi.dash_distance).is_equal(260.0)


func _view(id: String) -> PlayerView:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = _hero(id)
	p.apply_hero(p.hero)
	var v := PlayerView.new()
	v.name = "PlayerView"  # main.tscn과 같은 이름 (Player.halt·refresh가 이 이름으로 찾음)
	v.player = p
	p.add_child(v)
	add_child(p)
	return v


## 대시 착지: 발 기준 눌렸다가 돌아오고, 그림이 잠깐 멈춘다 (이동은 그대로).
func test_land_squashes_and_holds_then_recovers() -> void:
	var v := _view("gwanggaeto")
	var h := v.player.hero
	v.on_land()
	v._update_sprite(DT)
	assert_float(v._sprite.scale.y).is_less(h.sprite_scale)
	assert_float(v._sprite.speed_scale).is_equal(0.0)
	for i in ceili(h.land_time / DT) + 2:
		v._update_sprite(DT)
	assert_float(v._sprite.scale.y).is_equal_approx(h.sprite_scale, 0.001)
	assert_float(v._sprite.speed_scale).is_greater(0.0)


## 달리다 손을 떼면 몸이 걷던 쪽으로 살짝 미끄러졌다가 돌아온다 (윗몸은 MoveBody가 뒤로 젖힘: 발 축 회전을 풀고 미끄럼만 본다).
func test_stop_slide_leans_forward_then_settles() -> void:
	var v := _view("yi_sun_sin")
	var p := v.player
	var h := p.hero
	p.set_move_input(Vector2.RIGHT)
	for i in 20:
		p.compute_velocity(DT)
		v._update_sprite(DT)
	p.set_move_input(Vector2.ZERO)
	for i in 3:
		p.compute_velocity(DT)
		v._update_sprite(DT)
	assert_float(v._sprite.rotation).is_less(0.0)  # 오른쪽으로 달리다 멈춤: 윗몸은 뒤(왼쪽)로 젖힘
	var slid := v._sprite.position.rotated(-v._sprite.rotation)  # 발 축 회전을 풀면 미끄럼 + 제자리
	assert_float(slid.x).is_greater(h.sprite_offset.x)
	for i in ceili(maxf(h.stop_slide_time, MoveBodyData.of(h).stop_time) / DT) + 2:
		p.compute_velocity(DT)
		v._update_sprite(DT)
	assert_float(v._sprite.position.x).is_equal_approx(h.sprite_offset.x, 0.01)


## 묶이면(CcGuard.root) 손을 대고 있어도 걸음·숙임 없이 선 자세, 구역 건너뛰기(halt)면 몸무게가 처음으로 (Codex e0b4940e).
func test_rooted_or_halted_body_stands_still() -> void:
	var v := _view("yi_sun_sin")
	var p := v.player
	p.set_move_input(Vector2.RIGHT)
	for i in 20:
		p.compute_velocity(DT)
		v._update_sprite(DT)
	var b := PlayerPose.body_of(v)
	assert_int(b.steps + int(b.phase > 0.0)).is_greater(0)  # 달리는 중엔 디딘다
	assert_bool(p.cc_guard.root(null, 1.0, 0.0)).is_true()
	for i in 12:
		p.compute_velocity(DT)
		v._update_sprite(DT)
	assert_float(b.phase).is_equal(0.0)
	assert_vector(b.offset()).is_equal(Vector2.ZERO)
	assert_float(v._sprite.rotation).is_equal_approx(0.0, 0.001)
	p.cc_guard.free_root()
	for i in 20:
		p.compute_velocity(DT)
		v._update_sprite(DT)
	assert_float(b.phase + b.steps).is_greater(0.0)
	p.halt()
	assert_vector(p.walk_velocity()).is_equal(Vector2.ZERO)
	assert_float(b.phase).is_equal(0.0)
	assert_float(b.lean()).is_equal(0.0)


## 실험 M2 (B안: 출발 시간만 반, 멈춤은 그대로): 출발·꺾기는 멈춤보다 빠르다. 오른쪽 → 왼쪽 바로 뒤집기가 출발 시간 두 배 안에 끝난다
## (꺾기는 Player._walk_velocity에서 "빨라지는 쪽"으로 셈해 출발 시간을 쓴다). 테스터 "이동이 답답해서 대시만 함".
func test_start_and_turn_snappier_than_stop() -> void:
	for id in HEROES:
		var v := _view(id)
		var p := v.player
		var h := p.hero
		assert_float(h.move_accel_time).override_failure_message(id).is_less_equal(h.move_decel_time * 0.5)
		p.set_move_input(Vector2.RIGHT)
		for i in 30:
			p.compute_velocity(DT)
		p.set_move_input(Vector2.LEFT)
		var frames := 0
		while p.walk_velocity().x > -p.move_speed * 0.99 and frames < 60:
			p.compute_velocity(DT)
			frames += 1
		assert_int(frames).override_failure_message(id).is_less_equal(ceili(h.move_accel_time * 2.0 / DT) + 1)
