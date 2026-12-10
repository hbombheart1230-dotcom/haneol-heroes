extends GdUnitTestSuite
## 걸음 기운 (W1, WalkCharge·WalkChargeData·WalkChargeTail): 걸으면 차고, 서면 빠지고, 내닫는 동안은 그대로, 다 차면 긴 내닫기가 쌓이고 내닫을 때 하나씩 씀 (test_long_dash).

const DT := 1.0 / 60.0


func _data() -> WalkChargeData:
	var d := WalkChargeData.new()
	d.fill_time = 1.0
	d.stand_drain = 0.5
	return d


func _run(w: WalkCharge, secs: float, vel: Vector2, dashing := false, charges := 99) -> void:
	for i in roundi(secs / DT):
		w.tick(DT, vel, 380.0, dashing, charges)


func test_default_data_is_on_and_user_values() -> void:
	var d := WalkChargeData.get_default()
	assert_bool(d.enabled).is_true()
	assert_float(d.fill_time).is_equal_approx(0.7, 0.001)  # 사용자 결정 2026-12-01 (1.0 → 0.7, 더 자주 씀)
	assert_float(d.damage_mult).is_equal_approx(2.0, 0.001)
	assert_float(d.dash_mult).is_equal_approx(1.7, 0.001)  # 사용자 결정 2026-12-01 긴 내닫기 1.7배 (부채꼴 +80°·휘청 0.4초는 뺌: 화면을 덜 가리게)
	assert_bool(d.pip_blue.b > d.pip_blue.r and d.pip_blue.b > d.pip_blue.g).is_true()  # 파란 칸 (사용자 결정, 주황은 붉은 적 예고와 헷갈림)
	assert_bool(d.glow.r > 0.8 and d.glow.g < 0.35 and d.glow.b < 0.35).is_false()  # 붉은색 아님 (적 위험 전용)
	assert_bool(d.show_tail).is_false()  # 사용자 결정 2026-12-01 시험판 10 "그 원 지워, 방해돼" (바닥 표시 없음, 기운 셈은 그대로)


func test_walking_fills_in_fill_time_and_standing_drains() -> void:
	var w := WalkCharge.new(_data())
	_run(w, 0.5, Vector2(380, 0))
	assert_float(w.k).is_equal_approx(0.5, 0.03)
	assert_bool(w.full()).is_false()
	_run(w, 0.6, Vector2(380, 0))  # 고리가 다 차면 하나 쌓이고 고리는 0부터 다시
	assert_int(w.stacks).is_equal(1)
	assert_bool(w.full()).is_true()
	assert_float(w.k).is_equal_approx(0.1, 0.03)
	_run(w, 0.3, Vector2.ZERO)  # 서 있으면 고리만 초당 0.5 빠짐 (0에서 멈춤), 쌓인 것은 그대로
	assert_float(w.k).is_equal_approx(0.0, 0.001)
	assert_int(w.stacks).is_equal(1)


## 파란 칸은 찬 내닫기 칸 수까지: 바꿀 노란 칸이 없으면 고리는 가득 찬 채 기다렸다가, 칸이 차면 바로 바꾼다 (숨은 쌓임 없음).
func test_blue_pips_limited_by_filled_charges() -> void:
	var w := WalkCharge.new(_data())
	_run(w, 5.0, Vector2(380, 0), false, 2)
	assert_int(w.stacks).is_equal(2)
	assert_float(w.k).is_equal(1.0)  # 가득 찬 채 기다림
	_run(w, 0.02, Vector2.ZERO, false, 3)  # 칸 하나가 다시 참 → 바로 바꿈
	assert_int(w.stacks).is_equal(3)
	assert_float(w.k).is_equal(0.0)
	_run(w, 0.02, Vector2.ZERO, false, 1)  # 찬 칸이 줄면 파란 칸도 그 수로
	assert_int(w.stacks).is_equal(1)


func test_dashing_keeps_the_charge_and_spend_resets_it() -> void:
	var w := WalkCharge.new(_data())
	_run(w, 1.2, Vector2(380, 0))
	_run(w, 0.3, Vector2.ZERO, true)  # 내닫는 동안 그대로
	assert_int(w.stacks).is_equal(1)
	assert_float(w.spend()).is_equal_approx(2.0, 0.001)
	assert_int(w.stacks).is_equal(0)
	assert_float(w.spend()).is_equal(1.0)  # 없으면 보통


func test_slow_drift_does_not_count_as_walking() -> void:
	var w := WalkCharge.new(_data())
	_run(w, 2.0, Vector2(20, 0))  # 최고 속도의 10% 아래
	assert_float(w.k).is_equal(0.0)


func test_disabled_means_nothing() -> void:
	var d := _data()
	d.enabled = false
	var w := WalkCharge.new(d)
	_run(w, 2.0, Vector2(380, 0))
	assert_bool(w.full()).is_false()
	assert_float(w.spend()).is_equal(1.0)


func test_dash_auto_skill_owns_a_walk_charge_and_ground_fx_draws_the_tail() -> void:
	assert_object(DashAutoSkill.new().walk).is_not_null()
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = load("res://data/heroes/yi_sun_sin.tres")
	add_child(p)
	var fx := PlayerGroundFx.attach(self, p, null)
	var tails := fx.get_children().filter(func(n: Node) -> bool: return n is WalkChargeTail)
	assert_int(tails.size()).is_equal(1)
	fx.queue_free()


## 처음 알려 주기 신호: 가득 찬 순간 한 번(다시 차면 또), 가득 찬 채 쓴 순간.
func test_signals_for_first_time_tip() -> void:
	var w := WalkCharge.new(_data())
	var got := {"filled": 0, "spent": 0}
	w.filled.connect(func() -> void: got["filled"] += 1)
	w.spent_full.connect(func() -> void: got["spent"] += 1)
	_run(w, 1.1, Vector2(380, 0))
	assert_int(got["filled"]).is_equal(1)  # 하나 쌓일 때마다 한 번
	w.spend()
	assert_int(got["spent"]).is_equal(1)
	w.spend()  # 없으면 신호 없음
	assert_int(got["spent"]).is_equal(1)
	_run(w, 1.0, Vector2(380, 0))
	assert_int(got["filled"]).is_equal(2)


## 구역 넘기: 차던 고리만 비우고 쌓인 것은 남긴다 (벌어 둔 것). 쓰러짐: 모두 비운다.
func test_reset_on_death_and_zone_hop() -> void:
	var w := WalkCharge.new(_data())
	_run(w, 1.5, Vector2(380, 0))
	w.reset()
	assert_float(w.k).is_equal(0.0)
	assert_int(w.stacks).is_equal(1)
	w.reset_all()
	assert_int(w.stacks).is_equal(0)
	var src := FileAccess.get_file_as_string("res://scripts/world/zone_hop.gd")
	assert_bool(src.contains("caster.dash_auto.walk.reset()")).is_true()
	var dash := FileAccess.get_file_as_string("res://scripts/skills/dash_auto_skill.gd")
	assert_bool(dash.contains("walk.reset_all()")).is_true()
