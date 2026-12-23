extends GdUnitTestSuite
## 머리 위 막힘 방패 (GuardIcon, 12-17): 받을 적 고르기·막힘 글자 빼기·뛰기·자리.


func _enemy(boss: bool, elite: bool, front: float) -> Enemy:
	var e: Enemy = auto_free(Enemy.new())
	e.data = EnemyData.new()
	e.data.is_boss = boss
	e.data.is_elite = elite
	e.data.behaviour = EnemyBehaviourData.new()
	e.data.behaviour.front_guard_deg = front
	e.body_radius = 30.0
	return e


func test_data_default_with_texture() -> void:
	var d := GuardIconData.get_default()
	assert_object(d.texture).is_not_null()
	assert_bool(GuardIconData.enabled()).is_true()


func test_eligible_bosses_and_guarding_commanders_only() -> void:
	assert_bool(GuardIcon.eligible(_enemy(true, false, 0.0))).is_true()
	assert_bool(GuardIcon.eligible(_enemy(false, true, 120.0))).is_true()
	assert_bool(GuardIcon.eligible(_enemy(false, true, 0.0))).is_false()  # 막기 없는 정예
	assert_bool(GuardIcon.eligible(_enemy(false, false, 120.0))).is_false()  # 졸병 (세운 나무 방패 등)
	var heavy := _enemy(false, false, 120.0)
	heavy.data.super_armor = true
	assert_bool(GuardIcon.eligible(heavy)).is_true()  # 중장


func test_attach_adds_one_icon_and_drops_guard_label() -> void:
	var e := _enemy(true, false, 0.0)
	GuardIcon.attach(e)
	assert_bool(GuardIcon.shows(e)).is_true()
	assert_int(GuardIcon.label_bonus(e, HitBonus.GUARD | HitBonus.BACK)).is_equal(HitBonus.BACK)
	var plain := _enemy(false, false, 0.0)
	assert_int(GuardIcon.label_bonus(plain, HitBonus.GUARD)).is_equal(HitBonus.GUARD)


func test_pulse_sets_timer_and_shows() -> void:
	var e := _enemy(true, false, 0.0)
	GuardIcon.attach(e)
	GuardIcon.pulse(e)
	var g := GuardIcon.of(e)
	assert_float(g._pulse).is_equal(GuardIconData.get_default().pulse_time)
	assert_float(g._a).is_greater_equal(0.6)


func test_icon_sits_above_body_without_sprite() -> void:
	var d := GuardIconData.get_default()
	var boss := _enemy(true, false, 0.0)
	assert_float(GuardIcon.head_y(boss, d)).is_less(-boss.body_radius * 3.0)


func test_hud_nudge_moves_down_and_aside_only_near_top() -> void:
	var d := GuardIconData.get_default()
	var off := Vector2(0, -200)
	var top := -200.0 + d.size_px * 0.5 + d.gap_px
	assert_vector(GuardIcon.hud_nudge(off, top, 60.0, 400.0, 1280.0, 1.0, d)).is_equal(off)  # 아래면 그대로
	var n := GuardIcon.hud_nudge(off, top, 60.0, 150.0, 1280.0, 1.0, d)  # 위 칸에 걸림 → 머리 옆, 머리 높이
	assert_float(n.x).is_equal_approx(60.0 + d.size_px * 0.6, 0.01)
	assert_float(n.y).is_equal_approx(top + d.size_px * 0.5, 0.01)
	var hi := GuardIcon.hud_nudge(off, top, 60.0, -100.0, 1280.0, 1.0, d)  # 머리 옆도 걸리면 그만큼 더 내림
	assert_float(hi.y - (off.y + (1280.0 * d.hud_frac + 100.0))).is_greater_equal(-0.01)


func test_number_goes_to_body_when_not_guarding() -> void:
	FxLayer.stack_key = 0  # 앞 묶음의 시험이 남긴 값에 걸리지 않게 (12-23: 묶음 차례가 바뀌자 7이 남아 실패)
	var plain := _enemy(false, false, 0.0)
	assert_vector(GuardIcon.number_begin(plain)).is_equal(Vector2.INF)
	assert_int(FxLayer.stack_key).is_equal(0)
	GuardIcon.number_end(plain, Vector2.INF)
	assert_int(FxLayer.stack_key).is_equal(0)
