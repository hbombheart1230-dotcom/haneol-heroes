extends GdUnitTestSuite
## 강화 패 가독성: 종류 띠 낱말(우리말)·색, 값 "지금 → 고른 뒤"가 패 데이터와 이번 판 수치로 맞게, 큰 변형은 설명,
## 패 화면이 떠 있는 동안 전투 글자(연타·대사·피해 숫자)를 숨기고 닫으면 되돌린다.

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
const WIDE_STEP := 20.4  # 넓은 물결 한 장 = 기본 반경 170의 12% (12-23, 곱이 아니라 더하기)

var main: Node


func after_test() -> void:
	if main:
		main.queue_free()
		main = null
	get_tree().paused = false
	FxLayer.numbers_hidden = false


func _build(hero: String) -> RunBuild:
	var b := RunBuild.new()
	b.hero = (load("res://data/heroes/%s.tres" % hero) as HeroData).duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	return b


func _up(b: RunBuild, id: StringName) -> UpgradeDef:
	for u in b.hero.upgrade_pool.upgrades:
		if u.id == id:
			return u
	return null


## 왜 size_for인가 (12-25): 화면 글(UpgradeEffect.real)은 기술마다 정한 growth_size를 쓴다 (칼바람 0.88→1.03 …). 공통 size_at로 셈하면 시험 식이 화면 글과 달라진다.
func test_values_follow_data_and_current_build() -> void:
	var b := _build("yi_sun_sin")
	var g := SkillGrowthData.get_default()
	var u := _up(b, &"haeryong_wide")
	var r0: float = b.hero.kit.tap.radius
	var lv: int = b.hero.kit.tap.vfx_level
	var l := UpgradeReadout.lines(u, b, 1)  # 범위는 실제로 커지는 비율 (모습 단계 배율 포함)
	assert_int(l.size()).is_equal(1)
	assert_str(l[0]["label"]).is_equal("범위")
	assert_str(l[0]["text"]).is_equal(UpgradeReadout.pct(r0 * g.size_for(b.hero.kit.tap, lv), (r0 + WIDE_STEP) * g.size_for(b.hero.kit.tap, lv + 1)))
	b.apply(u)  # 한 번 고른 뒤에는 지금 값이 오른다
	var l2 := UpgradeReadout.lines(u, b, 2)  # 두 단계 한 번에
	assert_str(l2[0]["text"]).is_equal(UpgradeReadout.pct((r0 + WIDE_STEP) * g.size_for(b.hero.kit.tap, lv + 1), (r0 + 3.0 * WIDE_STEP) * g.size_for(b.hero.kit.tap, lv + 3)))
	var more := UpgradeReadout.lines(_up(b, &"pado_more"), b, 1)  # 정수 더하기
	assert_str("%s → %s" % [more[0]["from"], more[0]["to"]]).is_equal("%d → %d" % [b.hero.kit.dash.hit_count, b.hero.kit.dash.hit_count + 1])
	assert_str(more[1]["label"]).is_equal("폭")  # 연타 패도 기술 모습 단계를 올려 폭이 같이 커진다
	var deep := UpgradeReadout.lines(_up(b, &"haeryong_deep"), b, 1)  # 겹물결: 숨은 피해 % 대신 한 번 더 벤다
	assert_str(deep[0]["label"]).is_equal("타수")
	assert_str("%s → %s" % [deep[0]["from"], deep[0]["to"]]).is_equal("1 → 2")


## 4타 마무리 패 (순신; 광개토는 12-15부터 끌어모음 — 아래 시험): 숨은 "마무리 피해 %" 대신 맞은 적이 더 멀리 날아간다 (사용자 2026-12-01).
func test_finisher_cards_launch_farther() -> void:
	for pair in [["yi_sun_sin", &"haeryong_finish"]]:
		var b := _build(pair[0])
		var u := _up(b, pair[1])
		assert_object(u).is_not_null()
		var tap := b.hero.kit.tap
		var before: float = tap.get(&"launch_px")
		var mult := b.hero.kit.combo_finisher_mult
		b.apply(u)
		assert_float(b.hero.kit.combo_finisher_mult).is_equal_approx(mult, 0.0001)  # 피해 배율은 그대로
		assert_float(before).is_greater(0.0)  # 0이면 ×1.4가 아무것도 안 한다
		assert_float(tap.get(&"launch_px")).is_equal_approx(before * 1.4, 0.01)
		assert_bool(UpgradeEffect.useful(_build(pair[0]), u)).is_true()


func test_major_cards_fall_back_to_description() -> void:
	var b := _build("yi_sun_sin")
	for u in b.hero.major_pool.upgrades:
		assert_int(UpgradeReadout.lines(u, b, 1).size()).is_equal(0)


func test_every_normal_card_has_a_korean_kind_word_and_numbers() -> void:
	var d := UpgradeReadout.data()
	var hangul := RegEx.create_from_string("^[가-힣 ]+$")
	for h in HEROES:
		var b := _build(h)
		for u in b.hero.upgrade_pool.upgrades:
			if u.weight <= 0.0:
				continue  # 더 안 나오는 패 (id만 남김)
			var w := d.word(UpgradeReadout.kind(u))
			assert_bool(hangul.search(w) != null).override_failure_message("%s: 띠 낱말 '%s'" % [u.id, w]).is_true()
			assert_int(UpgradeReadout.lines(u, b, 1).size()).override_failure_message("%s: 값 줄 없음" % u.id).is_greater(0)
	for kd in d.kind_colors:  # 순적색(적 위험 전용) 피함: 붉은 띠는 초록·파랑이 있어야
		var c: Color = d.kind_colors[kd]
		assert_bool(c.r > 0.75 and c.g < 0.3 and c.b < 0.3).is_false()


## 안 바뀌는 값은 줄로 안 보인다: 네 영웅 모든 패, 한 장째부터 일곱 장째까지 "+0%"가 없다. 줄을 뺀 화폭 패도 빈 패가 아니다.
func test_no_card_shows_plus_zero() -> void:
	for h in HEROES:
		for u0 in _build(h).hero.upgrade_pool.upgrades:
			var b := _build(h)
			var u := _up(b, u0.id)
			for i in 7:
				for l in UpgradeReadout.lines(u, b, 1):
					assert_str(String(l.get("text", ""))).override_failure_message("%s %s %d장째: %s" % [h, u.id, i + 1, l]).is_not_equal("+0%")
				b.apply(u)
	var sa := _build("shin_saimdang")
	assert_str(UpgradeReadout.lines(_up(sa, &"canvas_dmg"), sa, 1)[0]["label"]).is_equal("조이는 횟수")
	var c := sa.hero.kit.charge as CanvasSkill
	var r0 := c.max_radius
	sa.apply(_up(sa, &"canvas_wide"))
	assert_float(c.max_radius).is_greater(r0)


func test_battle_text_hidden_while_cards_open() -> void:
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.hero_picked = true
	GameSettings.want_stage_list = false
	GameSettings.tutorial_enabled = false
	GameSettings.tutorial_done = true
	GameSettings.stage_picked = false
	GameSettings.hero_id = &"yi_sun_sin"
	GameSettings.save_settings()
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	var combo: ComboCounter = main.get_node("HUD/ComboCounter")
	combo.add_hits(5)
	assert_bool(combo.visible).is_true()
	assert_object(main.seal_choice.cards.build).is_same(main.build)
	var ups: Array[UpgradeDef] = [main.build.hero.upgrade_pool.upgrades[0]]
	main.seal_choice.open(ups, Vector2.ZERO, false, {})
	assert_bool(combo.visible).is_false()
	assert_bool(main.hero_lines.visible).is_false()
	assert_bool(FxLayer.numbers_hidden).is_true()
	main.seal_choice.close()
	assert_bool(combo.visible).is_true()
	assert_bool(main.hero_lines.visible).is_true()
	assert_bool(FxLayer.numbers_hidden).is_false()


## 광개토 '끌어모음' (메인 12-15 (나)): 장마다 맞는 원 바깥 끌어모으는 폭이 늘고, 피해 배율은 그대로.
func test_gwanggaeto_gather_card_widens_pull() -> void:
	var b := _build("gwanggaeto")
	var u := _up(b, &"quake_finish")
	var tap := b.hero.kit.tap as QuakeSkill
	assert_float(tap.gather_px).is_equal(0.0)
	var mult := b.hero.kit.combo_finisher_mult
	b.apply(u)
	assert_float(tap.gather_px).is_equal_approx(60.0, 0.01)
	assert_float(b.hero.kit.combo_finisher_mult).is_equal_approx(mult, 0.0001)
	assert_bool(UpgradeEffect.useful(_build("gwanggaeto"), u)).is_true()
