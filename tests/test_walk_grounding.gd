extends GdUnitTestSuite
## F3 "허공을 걷는 느낌": 달리기 동작 배율(발이 땅에 붙게), 전장마다 걸음 먼지, 영웅마다 내닫기 흔적, 먹 번짐 그림자 값.

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
const STAGES := ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo"]


func _seal_red(c: Color) -> bool:
	return c.r >= 0.6 and c.g <= 0.35 and c.b <= 0.3


func test_heroes_have_stride_scale_and_dash_trail() -> void:
	for id in HEROES:
		var h := load("res://data/heroes/%s.tres" % id) as HeroData
		assert_float(h.run_anim_scale).override_failure_message(id).is_between(0.4, 1.2)
		assert_object(h.dash_trail).override_failure_message(id).is_not_null()
		assert_object(h.dash_trail.flavor_vfx).override_failure_message(id).is_not_null()
		for c: Color in [h.dash_trail.stroke_color, h.dash_trail.ink_color, h.dash_trail.flavor_vfx.color]:
			assert_bool(_seal_red(c)).override_failure_message("%s %s" % [id, c]).is_false()


func test_stages_have_small_step_dust() -> void:
	for id in STAGES:
		var st := load("res://data/stages/%s.tres" % id) as StageTheme
		assert_object(st.step_fx).override_failure_message(id).is_not_null()
		assert_int(st.step_fx.step_vfx.count).override_failure_message(id).is_less_equal(4)  # 아주 작게 (예고를 가리지 않게)
		assert_float(st.step_fx.step_vfx.size.y).override_failure_message(id).is_less_equal(12.0)
		assert_object(st.step_fx.dash_vfx).override_failure_message(id).is_not_null()


func test_run_anim_speed_uses_hero_scale() -> void:
	GameSettings.settings_path = GameSettings.test_path()  # 사용자 설정을 건드리지 않게 (test_boss와 같은 준비)
	GameSettings.hero_picked = true
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.intro_seen = true
	GameSettings.tutorial_done = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.stage_picked = true
	GameSettings.stage_id = &"hansan_1592"
	GameSettings.hero_id = &"yi_sun_sin"
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	var p := main.get_node("Player") as Player
	var view := p.get_node("PlayerView")
	var base: float = view.call("run_anim_speed")
	var keep := p.hero.run_anim_scale
	p.hero.run_anim_scale = keep * 0.5
	assert_float(view.call("run_anim_speed")).is_equal_approx(base * 0.5, 0.001)
	p.hero.run_anim_scale = keep
	assert_int(main.find_children("PlayerGroundFx", "", false, false).size()).is_equal(1)  # 무대 입히기를 여러 번 해도 하나
	get_tree().paused = false
	main.queue_free()
	await get_tree().process_frame


func test_shadow_values_in_feel_data() -> void:
	var f := load("res://data/feel/combat_feel.tres") as CombatFeelData
	assert_float(f.shadow_squash).is_between(0.2, 0.8)
	assert_float(f.boss_shadow_scale).is_greater_equal(1.0)
	assert_float(f.boss_shadow_alpha).is_greater_equal(1.0)
