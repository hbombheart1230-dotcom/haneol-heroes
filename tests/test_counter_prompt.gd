extends GdUnitTestSuite
## 반격 신호 (12-16 '추천' 가): 가운데 아이콘·외침·막대 없이 오른쪽 아래 기술 자리에서만 — 남은 비율, 색 규칙, 그리기.

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]

var caster: SkillCaster


func before_test() -> void:
	caster = auto_free(SkillCaster.new())
	caster.kit = (load("res://data/heroes/yi_sun_sin.tres") as HeroData).kit
	add_child(caster)
	caster.set_physics_process(false)


func test_ratio_is_zero_until_an_evade_opens_the_window() -> void:
	assert_float(SkillButtonDrawer.counter_ratio(caster)).is_equal(0.0)
	caster.open_counter(caster.kit.counter_window)
	assert_float(SkillButtonDrawer.counter_ratio(caster)).is_equal_approx(1.0, 0.001)
	caster.open_counter(0.0)
	caster._counter_left = caster.kit.counter_window * 0.25
	assert_float(SkillButtonDrawer.counter_ratio(caster)).is_equal_approx(0.25, 0.001)


func test_ratio_is_zero_while_the_counter_is_cooling_down() -> void:
	caster.open_counter(caster.kit.counter_window)
	caster._cd[SkillCaster.Slot.COUNTER] = 3.0  # 눌러도 안 나갈 때는 단추가 반격으로 바뀌지 않는다
	assert_float(SkillButtonDrawer.counter_ratio(caster)).is_equal(0.0)


func test_every_counter_hero_has_an_icon_for_the_button() -> void:
	for id in HEROES:
		var kit := (load("res://data/heroes/%s.tres" % id) as HeroData).kit
		assert_object(kit.counter).override_failure_message(id).is_not_null()
		assert_object(kit.counter.icon).override_failure_message(id).is_not_null()


func test_prompt_colours_are_neither_red_nor_gold() -> void:
	var d := load(CounterPromptData.PATH) as CounterPromptData
	assert_object(d).is_not_null()
	for c: Color in [d.halo_color, d.ring_color, d.ring_back, d.burst_color]:
		assert_bool(c.s < 0.15 or c.v < 0.15).is_true()  # 한지빛·먹빛만 (빨강=예고, 금빛=무력화)


func test_face_draws_in_both_modes_without_error() -> void:
	caster.open_counter(caster.kit.counter_window)
	var c: Control = auto_free(Control.new())
	c.size = Vector2(720, 1280)
	add_child(c)
	var drawn := [0]
	c.draw.connect(func() -> void:
		SkillButtonDrawer._draw_counter_face(c, caster, Vector2(600, 1100), 54.0, 0.6)
		SkillButtonDrawer._draw_counter_face(c, caster, Vector2(480, 1200), 35.2, 0.02)
		drawn[0] += 1)
	c.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_int(drawn[0]).is_greater(0)
