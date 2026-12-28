extends GdUnitTestSuite
## 등급 사다리 (12-09 사용자 'A·등급 규칙 응', Codex 표): 1장 밖 전장만 켜고, 등급마다 테두리·빛·몸 값이 갈린다.

const LADDER := preload("res://data/feel/tier_look.tres")
const CH1 := ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo"]
const ON := ["myeongnyang_1597", "noryang_1598", "tsushima_1419", "four_garrisons_1443", "yodong_402",
	"silla_relief_400", "chochungdo2_garden", "mukpodo_garden"]


func _stage(id: String) -> StageTheme:
	return load("res://data/stages/%s.tres" % id) as StageTheme


func _e(id: String) -> EnemyData:
	return load("res://data/enemies/%s.tres" % id) as EnemyData


func after() -> void:
	EnemyLook.tier_look = null


func test_only_stages_outside_chapter_one_use_it() -> void:
	for id: String in ON:
		assert_object(_stage(id).tier_look).override_failure_message(id).is_same(LADDER)
	for id: String in CH1:
		assert_object(_stage(id).tier_look).override_failure_message(id).is_null()


func test_tiers_come_from_the_data_flags() -> void:
	assert_int(TierLookData.tier(_e("noryang_ashigaru"))).is_equal(0)
	assert_int(TierLookData.tier(_e("ny_twin_blade"))).is_equal(1)
	assert_int(TierLookData.tier(_e("noryang_lantern"))).is_equal(2)
	assert_int(TierLookData.tier(_e("noryang_shimazu"))).is_equal(3)


## 테두리는 등급마다 두꺼워지고 (화면 px), 정예는 한 단계 어둡고 발이 덜 비치며, 중간 우두머리 테두리는 발 불꽃보다 어둡다.
func test_rim_and_body_follow_the_ladder() -> void:
	var ids := ["noryang_ashigaru", "ny_twin_blade", "noryang_lantern"]
	var plain: Array[ShaderMaterial] = []
	var laddered: Array[ShaderMaterial] = []
	for id: String in ids:
		EnemyLook.tier_look = null
		plain.append(EnemyLook.material_for(_e(id), null))
		EnemyLook.tier_look = LADDER
		laddered.append(EnemyLook.material_for(_e(id), null))
	for t in ids.size():
		var d := _e(ids[t])
		var screen_px := float(laddered[t].get_shader_parameter("rim_width")) * d.sprite_scale
		assert_float(screen_px).override_failure_message(ids[t]).is_equal_approx(LADDER.rim_px[t], 0.001)
	var lift := func(m: ShaderMaterial) -> float: return float(m.get_shader_parameter("body_lift"))
	assert_float(lift.call(laddered[1])).is_equal_approx(lift.call(plain[1]) - 0.05, 0.001)
	var foot := func(m: ShaderMaterial) -> float: return (m.get_shader_parameter("ghost_color") as Color).a
	assert_float(foot.call(laddered[1])).is_equal_approx(foot.call(plain[1]) * LADDER.foot_ghost[1], 0.001)
	var mid_rim := laddered[2].get_shader_parameter("rim_color") as Color
	assert_float(mid_rim.v).is_less(0.5)
	assert_float((laddered[1].get_shader_parameter("rim_color") as Color).v).is_greater(0.8)


## 크기: 정예는 노량 대표 졸병(왜군 갑주 보병) 키의 대략 1.15배 (겉 크기만 — 몸 반지름은 tier_sizes가 건드리지 않는다).
func test_elite_is_a_step_above_the_stage_grunt() -> void:
	var grunt := _e("noryang_ashigaru")
	var elite := _e("ny_twin_blade")
	var h := func(d: EnemyData) -> float:
		var sum := 0.0  # 쉬기 온 방향 평균: 한 칸만 보면 긴 무기가 어느 쪽을 가리키느냐에 흔들린다 (12-29)
		for dir in d.sprite_sheet.directions:
			var r := d.sprite_sheet.frame_texture("idle", dir, 0).get_image().get_used_rect()
			sum += float(maxi(r.size.x, r.size.y))
		return sum / d.sprite_sheet.directions * d.sprite_scale
	var ratio: float = h.call(elite) / h.call(grunt)
	assert_float(ratio).is_between(1.05, 1.25)


## 정예 성질(affix) 테두리는 사다리가 덮지 않는다 (성질이 눈에 보여야 한다).
func test_affix_rim_survives_the_ladder() -> void:
	var affix := EliteAffixData.new()
	affix.id = &"tier_test"
	affix.rim_color = Color(0.2, 0.9, 0.3, 1.0)
	affix.rim_width_add = 2.0
	EnemyLook.tier_look = LADDER
	var d := _e("ny_twin_blade")
	var m := EnemyLook.material_for(d, affix)
	assert_that(m.get_shader_parameter("rim_color")).is_equal(affix.rim_color)
	assert_float(float(m.get_shader_parameter("rim_width")) * d.sprite_scale).is_equal_approx(LADDER.rim_px[1] + 2.0 * d.sprite_scale, 0.001)


## 판이 끝나 Main이 나가면 전장 겉모습 전역 값(또렷하게·등급 사다리·우두머리 대비색)이 모두 비워진다 (19.1.1 Codex low).
func test_main_exit_clears_stage_look_globals() -> void:
	var main := Node2D.new()
	main.set_script(load("res://scripts/game/main.gd"))
	EnemyLook.clarity = load("res://data/stages/noryang_1598.tres").enemy_clarity
	EnemyLook.tier_look = LADDER
	BossInk.stage_color = Color(0.8, 0.6, 0.2, 1.0)
	main.notification(Node.NOTIFICATION_EXIT_TREE)
	main.free()
	assert_object(EnemyLook.clarity).is_null()
	assert_object(EnemyLook.tier_look).is_null()
	assert_that(BossInk.stage_color).is_equal(Color(0, 0, 0, 0))
