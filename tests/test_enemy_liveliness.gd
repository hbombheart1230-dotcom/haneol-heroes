extends GdUnitTestSuite
## 적 생기 (12-09, 사용자 "기마병은 회전목마"): 기마 돌진 지나가기(GallopRun)·걸음 맞춤·몸 돌림 무게 (EnemyMotion).

const RIDERS := ["manchuria_ring_rider", "yodong_ring_rider"]


func test_gallop_turns_with_a_cap_and_slows_in_the_turn() -> void:
	var d := GallopData.new()
	var g := GallopRun.new()
	g.heading = Vector2.RIGHT
	g.speed = 300.0
	g.steer(Vector2.LEFT, 0.1, d, 260.0)  # 등 뒤로: 한 걸음에 상한만큼만 돈다
	assert_float(rad_to_deg(Vector2.RIGHT.angle_to(g.heading)) * signf(Vector2.RIGHT.angle_to(g.heading))).is_equal_approx(d.turn_rate_deg * 0.1, 0.5)
	assert_float(g.speed).is_less(300.0)  # 등지면 느려진다
	assert_bool(g.aligned(Vector2.LEFT, d)).is_false()


func test_gallop_speeds_up_when_lined_up() -> void:
	var d := GallopData.new()
	var g := GallopRun.new()
	g.heading = Vector2.RIGHT
	g.speed = 130.0
	for i in 60:
		g.steer(Vector2.RIGHT, 1.0 / 60.0, d, 260.0)
	assert_float(g.speed).is_greater(130.0 + 100.0)  # 1초 안에 줄 맞추고 빨라짐
	assert_bool(g.aligned(Vector2.RIGHT, d)).is_true()
	for i in 120:
		g.steer(Vector2.RIGHT, 1.0 / 60.0, d, 260.0)
	assert_float(g.speed).is_equal_approx(260.0 * d.run_mult, 0.01)


func test_wide_turn_radius() -> void:
	var d := GallopData.new()
	var r := 260.0 * d.turn_mult / deg_to_rad(d.turn_rate_deg)
	assert_float(r).is_greater(60.0)  # 도는 중 가장 느릴 때도 제자리 휙 돌기가 아님


func test_riders_gallop_and_charge_through() -> void:
	for id in RIDERS:
		var e := load("res://data/enemies/%s.tres" % id) as EnemyData
		assert_object(e.behaviour).override_failure_message(id).is_not_null()
		assert_object(e.behaviour.gallop).override_failure_message(id).is_not_null()
		assert_bool(e.behaviour.uses_token).is_false()
		assert_int(e.attack.kind).is_equal(EnemyAttackData.Kind.CHARGE)
		assert_float(e.attack.length).is_greater(e.attack.trigger_range)  # 영웅을 지나 넘쳐 나간다
		assert_int(e.attack.damage).is_equal(15)


func test_stride_fix_only_moves_outliers() -> void:
	var d := EnemyMotionData.new()
	assert_float(EnemyMotion.stride_fix(0.8, d)).is_equal(1.0)
	assert_float(EnemyMotion.stride_fix(2.3, d)).is_equal_approx(2.0, 0.001)  # 미끄러짐: 빨리 걷는다
	assert_float(EnemyMotion.stride_fix(0.275, d)).is_equal_approx(0.5, 0.001)  # 제자리 뜀: 천천히


func test_turn_toward_caps_the_step() -> void:
	var out := EnemyMotion.turn_toward(Vector2.RIGHT, Vector2.LEFT, deg_to_rad(30.0))
	assert_float(absf(rad_to_deg(Vector2.RIGHT.angle_to(out)))).is_equal_approx(30.0, 0.01)
	assert_vector(EnemyMotion.turn_toward(Vector2.ZERO, Vector2.UP * 3.0, 0.1)).is_equal_approx(Vector2.UP, Vector2.ONE * 0.001)


func test_elites_get_more_step_in_than_grunts() -> void:
	var d := BossMotionData.get_default()
	assert_float(d.elite_mult).is_greater(0.0)
	assert_float(d.grunt_mult).is_greater(0.0)
	assert_float(d.grunt_mult).is_less(d.elite_mult)
	var e: Enemy = auto_free(Enemy.new())
	e.data = EnemyData.new()
	e.data.is_elite = true
	assert_float(BossMotion.weight(e)).is_equal_approx(d.elite_mult, 0.0001)


func test_gallop_breaks_off_before_turning() -> void:
	var d := GallopData.new()
	var g := GallopRun.new()
	g.heading = Vector2.RIGHT
	assert_bool(g.break_off(d.close_px - 1.0, d)).is_true()  # 붙으면 빠져나감
	g.run_out = true
	assert_bool(g.break_off(d.runout_px - 1.0, d)).is_true()  # 멀어질 때까지 곧게
	assert_bool(g.break_off(d.runout_px + 1.0, d)).is_false()


func test_rhythm_groups_and_off_beat_leader() -> void:
	var d := EnemyMotionData.new()
	var grunt: Enemy = auto_free(Enemy.new())
	grunt.data = EnemyData.new()
	var lead: Enemy = auto_free(Enemy.new())
	lead.data = EnemyData.new()
	lead.data.is_elite = true
	assert_bool(EnemyMotion.leader(lead)).is_true()
	assert_float(EnemyMotion.jitter(lead, d)).is_equal(d.leader_rate)
	var g := EnemyMotion.group(grunt, d)
	assert_int(g).is_between(0, d.rhythm_groups - 1)
	assert_float(EnemyMotion.jitter(grunt, d)).is_between(1.0 - d.rate_jitter, 1.0 + d.rate_jitter)


## 12-13 사용자 '발이 미끄러져 다닌다': 잰 보폭(StrideTable)으로 걷기 재생을 실제 빠르기에 맞춘다 (발/몸 = 1).
## 12-14: 보폭은 디딘 발 방식(contact_of, MountStride) — 합 방식은 걷기도 짧게 재서 발이 몸보다 빨랐다.
func test_run_rate_puts_feet_on_the_ground() -> void:
	var d := EnemyMotionData.get_default()
	var data := load("res://data/enemies/waegun_soldier.tres") as EnemyData
	var sheet := data.sprite_sheet
	var stride := StrideTable.get_default().contact_of(sheet)
	assert_float(stride).override_failure_message("디딘 발 보폭 표에 왜군 졸병").is_greater(0.0)
	var e: Enemy = auto_free(Enemy.new())
	e.data = data
	var loop := EnemyMotion.loop_sec(sheet, "run")
	var world := stride * data.sprite_scale * e.size_mult
	var need := data.move_speed * loop / world
	assert_float(need).override_failure_message("재생 배율이 상한 안이어야 시험이 뜻이 있다").is_between(d.mount_rate_min, MountStride.rate_cap(sheet))
	var rate := EnemyMotion.run_rate(e, data.move_speed)
	assert_float(world / loop * rate / data.move_speed).is_equal_approx(1.0, 0.02)  # 발이 몸과 같이 간다 (흩기 없이)
	assert_float(EnemyMotion.run_rate(e, data.move_speed * 0.5)).is_equal_approx(clampf(need * 0.5, d.mount_rate_min, MountStride.rate_cap(sheet)), 0.02)  # 느리면 느리게


func test_unmeasurable_strides_fall_back() -> void:  # 긴 옷자락 (발이 안 잡힘): 잰 값이 너무 작으면 믿지 않는다
	var d := EnemyMotionData.get_default()
	var sheet := (load("res://data/enemies/myeong_dark_ninja.tres") as EnemyData).sprite_sheet
	var s := StrideTable.get_default().stride_of(sheet)
	assert_bool(s < float(sheet.cell_size(sheet.anim_names.find("run"))) * d.stride_min_share).is_true()
