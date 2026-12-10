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
		# 시험판 6 사용자 "발걸음에 흙먼지나 느낌이 없음" → 보이게 (안 A, 2026-11-30). 그래도 예고를 가리지 않을 만큼만.
		assert_int(st.step_fx.step_vfx.count).override_failure_message(id).is_between(5, 6)
		assert_float(st.step_fx.step_vfx.size.y).override_failure_message(id).is_less_equal(16.0)
		assert_float(st.step_fx.step_vfx.color.a).override_failure_message(id).is_greater_equal(0.6)
		assert_object(st.step_fx.dash_vfx).override_failure_message(id).is_not_null()


func test_step_dust_colour_per_ground() -> void:
	# 시험판 9 사용자 "회색이 먼지답게 나을지" → 섞어 쓰기 (2026-12-01): 한산 푸른 갑판은 흰 물보라 그대로,
	# 만주 흙·경복궁 돌·초충도 종이는 회갈색 흙먼지 (흰빛은 흙 위에서 먼지 같지 않다).
	var deck := (load("res://data/stages/hansan_1592.tres") as StageTheme).step_fx.step_vfx.color
	assert_float(minf(deck.r, minf(deck.g, deck.b))).is_greater(0.9)
	for id in ["manchuria_395", "gyeongbokgung_1433", "chochungdo"]:
		var c := (load("res://data/stages/%s.tres" % id) as StageTheme).step_fx.step_vfx.color
		assert_bool(c.r > c.g and c.g > c.b and c.v < 0.7).override_failure_message("%s %s" % [id, c]).is_true()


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
	StageApply.stage(main, main.stage_by_id(&"manchuria_395"))  # 무대를 다시 입혀도
	assert_int(main.find_children("PlayerGroundFx", "", false, false).size()).is_equal(1)  # 무대 입히기를 여러 번 해도 하나
	get_tree().paused = false
	main.queue_free()
	await get_tree().process_frame


func test_shadow_values_in_feel_data() -> void:
	var f := load("res://data/feel/combat_feel.tres") as CombatFeelData
	assert_float(f.shadow_squash).is_between(0.2, 0.8)
	assert_float(f.boss_shadow_scale).is_greater_equal(1.0)
	assert_float(f.boss_shadow_alpha).is_greater_equal(1.0)


func test_ground_fx_leaves_with_its_player() -> void:
	# 발밑 흔적은 몸 아래에 그리려고 영웅 옆 칸(main)에 붙지만, 영웅이 나가면 같이 지워진다 (다음 _process를 기다리지 않음).
	var parent: Node2D = auto_free(Node2D.new())
	add_child(parent)
	var p := Player.new()
	parent.add_child(p)
	var fx := PlayerGroundFx.attach(parent, p, null)
	assert_int(fx.get_index()).is_less(p.get_index())  # 영웅보다 먼저 = 영웅 아래에 그린다
	# 그리는 것도 이 노드 아래 제 층에: 공용 이펙트 칸(FxLayer z 5, 영웅 위)으로 가지 않는다.
	p.hero = load("res://data/heroes/yi_sun_sin.tres")
	fx._dash_from = Vector2.ZERO
	p.global_position = Vector2(400, 0)
	fx._on_dash_ended()
	assert_int(fx._ink.count()).is_greater(0)
	assert_int(fx.z_index).is_equal(0)
	assert_bool(fx._ink.get_parent() == fx and fx._decals.get_parent() == fx and fx._puffs.get_parent() == fx).is_true()
	parent.remove_child(p)
	assert_bool(fx.is_queued_for_deletion()).is_true()
	p.free()


func test_fx_layer_idles_without_new_arrays() -> void:
	# 발밑 층(FxLayer)은 늘 있으니 비어 있을 때 프레임마다 새 배열을 만들지 않는다 (Codex 533d381d): 같은 배열에서 지운다.
	var fx: FxLayer = auto_free(FxLayer.new())
	add_child(fx)
	var arr := fx._fx
	fx.add_slash(Vector2.ZERO, Vector2(100, 0), 8.0, 0.2, Color.BLACK)
	fx.add_slash(Vector2.ZERO, Vector2(0, 100), 8.0, 0.5, Color.BLACK)
	fx._process(0.3)
	assert_int(arr.size()).is_equal(1)  # 짧은 것만 지워졌고, 같은 배열 (새로 만들지 않음)
	fx._process(0.3)
	assert_int(fx.count()).is_equal(0)
	assert_int(arr.size()).is_equal(0)
	fx._process(0.1)  # 빈 채로: 그대로
	assert_int(fx.count()).is_equal(0)
