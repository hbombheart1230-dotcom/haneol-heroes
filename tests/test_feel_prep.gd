extends GdUnitTestSuite
## 아침에 사용자가 고를 안 미리 깔기 (2026-12-02, 메인): 모두 기본 꺼짐 — 게임은 지금 그대로, 켜면 바로.
## 큰 한 방 (BigHitFeelData: 깎인 몫·흔들림·멈춤·느려짐), 피격 가장자리 색 칸 (HitReactionData.vignette_ink),
## 짝패 보이기 (SynergyMark: 방울·센 타 튐·단추 빛남, SynergyMarkLayer).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const MARKS := ["yi_sun_sin_wet", "gwanggaeto_shock", "sejong_starlit", "shin_saimdang_inked"]


func after_test() -> void:
	SynergyState.reset()
	SynergyMarkLayer.instance = null
	GameTime.reset()


func _on() -> BigHitFeelData:
	var d := BigHitFeelData.get_default().duplicate() as BigHitFeelData
	d.enabled = true
	return d


## 들어간 값 (2026-12-02 사용자가 추천대로 고름): 큰 한 방 '다+가', 가장자리 먹빛, 네 표식 짝 '다' (흰 거품·빛나는 단추),
## 영웅 체력 막대는 빨강이 아님 (빨강은 적 예고 전용).
func test_chosen_values_are_on() -> void:
	var bh := BigHitFeelData.get_default()
	assert_bool(bh.enabled and bh.lost_chunk and bh.shake_stop).is_true()
	assert_bool(bh.slow).is_false()
	assert_bool(BigHitFeel.new().on_hp(100, 10, 100)).is_true()
	var rd := Feedback.feel_data().reaction_data()
	# 16.1 사용자 안 '다' (2026-12-05): 먹빛 가장자리는 어두운 바닥에서 안 보여 한지 금빛으로 — 여전히 빨강은 아님.
	assert_bool(rd.vignette_ink).is_false()
	var ec := rd.edge_color()
	assert_that(ec).is_equal(rd.vignette_color)
	assert_bool(ec.r > ec.g * 1.6 and ec.r > 0.4).override_failure_message(str(ec)).is_false()
	for f in MARKS:
		var m := (load("res://data/upgrades/synergies/%s.tres" % f) as SynergyDef).effect as SynergyMark
		assert_bool(m.show_drips and m.show_splash and m.glow_button).override_failure_message(f).is_true()
	var st := InkUiStyle.default()
	for col: Color in [st.hero_fill, st.hero_hurt_fill]:
		assert_bool(col.r < col.g).override_failure_message("hero bar is reddish %s" % col).is_true()


## (다) 깎인 몫: 큰 한 방이면 맞기 전 자리까지 남았다가 빠진다. 작은 한 방은 아무 일 없음.
func test_big_hit_leaves_the_lost_chunk_then_drains() -> void:
	var b := BigHitFeel.new(_on())
	assert_bool(b.on_hp(100, 90, 100)).is_false()  # 10% < 20%
	assert_float(b.lost_end()).is_equal(-1.0)
	assert_bool(b.on_hp(100, 60, 100)).is_true()
	assert_float(b.lost_end()).is_equal_approx(1.0, 0.001)
	b.tick(b.data.lost_hold + b.data.lost_drain * 0.5)
	assert_float(b.lost_end()).is_equal_approx(0.8, 0.02)  # 빠지는 중
	b.tick(b.data.lost_drain)
	assert_float(b.lost_end()).is_equal(-1.0)


## 칸으로 나뉜다: 깎인 몫만 끄면 남는 몫이 없다 (흔들림·멈춤만).
func test_options_are_separate_switches() -> void:
	var d := _on()
	d.lost_chunk = false
	var b := BigHitFeel.new(d)
	assert_bool(b.on_hp(100, 50, 100)).is_true()
	assert_float(b.lost_end()).is_equal(-1.0)


class Bar extends Control:
	var b: BigHitFeel

	func _draw() -> void:
		b.draw(self, Rect2(20, 140, 130, 18))


func test_chunk_draws_without_error_and_is_not_red() -> void:
	var c: Bar = auto_free(Bar.new())
	c.b = BigHitFeel.new(_on())
	c.b.on_hp(200, 140, 200)
	add_child(c)
	c.queue_redraw()
	await get_tree().process_frame
	var col := c.b.data.lost_color
	assert_bool(col.r > 0.8 and col.g < 0.35 and col.b < 0.35).is_false()
	var hb := FileAccess.get_file_as_string("res://scripts/ui/hero_badge.gd")
	assert_bool(hb.contains("big.on_hp(") and hb.contains("big.draw(c, r)")).is_true()


## 가장자리 색 칸: 먹빛을 고르면 빨강이 아니다.
func test_edge_colour_switch() -> void:
	var rd := Feedback.feel_data().reaction_data().duplicate() as HitReactionData
	rd.vignette_ink = true
	var c := rd.edge_color()
	assert_that(c).is_equal(rd.vignette_ink_color)
	assert_bool(c.r > 0.5 and c.g < 0.35).is_false()
	assert_bool(FileAccess.get_file_as_string("res://scripts/ui/hurt_vignette.gd").contains("edge_color()")).is_true()


func _enemy() -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = SOLDIER
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.health.max = 99999
	e.health.current = 99999
	return e


func _ctx(id: StringName, fx: FxLayer) -> SkillContext:
	var ctx := SkillContext.new()
	ctx.world = self
	ctx.hit_stop_enabled = false
	var d := SkillDef.new()
	d.id = id
	ctx.skill = d
	ctx.fx = fx
	return ctx


## 짝패 보이기: 켜면 표식 적을 쫓아 그리고, 센 기술 단추에 '표식 있는 적 있음'을 알린다. 센 타마다 튐.
func test_synergy_marks_track_glow_and_splash() -> void:
	var m := ((load("res://data/upgrades/synergies/yi_sun_sin_wet.tres") as SynergyDef).effect as SynergyMark).duplicate() as SynergyMark
	var fx: FxLayer = auto_free(FxLayer.new())
	add_child(fx)
	var en := _enemy()
	m.show_drips = false
	m.show_splash = false
	m.glow_button = false
	m.adjust(_ctx(m.mark_skill, fx), en, 10)  # 꺼져 있으면 쫓지 않음
	assert_bool(SynergyMarkLayer.any_marked(m.bonus_skill)).is_false()
	m.show_drips = true
	m.show_splash = true
	m.glow_button = true
	m.adjust(_ctx(m.mark_skill, fx), en, 10)
	assert_object(SynergyMarkLayer.instance).is_not_null()
	assert_bool(SynergyMarkLayer.any_marked(m.bonus_skill)).is_true()
	assert_bool(SynergyMarkLayer.any_marked(m.mark_skill)).is_false()  # 다른 기술 단추는 안 빛남
	await get_tree().process_frame  # 방울 그리기 오류 없음
	var before := fx.count()
	var dmg := m.adjust(_ctx(m.bonus_skill, fx), en, 10)
	assert_int(dmg).is_equal(15)
	assert_int(fx.count()).is_greater(before + m.splash_count - 1)  # 고리 + 방울
	var again := fx.count()
	m.adjust(_ctx(m.bonus_skill, fx), en, 10)
	assert_int(fx.count()).is_greater(again)  # 두 번째 센 타도 튄다 (지금은 첫 번만 글)
	en.set_meta(&"syn_wet", -1.0)  # 표식이 끝나면 빛남도 끝
	assert_bool(SynergyMarkLayer.any_marked(m.bonus_skill)).is_false()
	assert_bool(FileAccess.get_file_as_string("res://scripts/ui/skill_button_drawer.gd").contains("_draw_synergy_glow(canvas, def, center, r)")).is_true()


## 짝패 방울·웅덩이와 큰 한 방 깎인 몫은 붓 그림 (2026-12-02 규칙: 기본 도형 없음, 그리는 양 — 원 하나는 도형 수십 개).
func test_drips_and_lost_chunk_have_no_plain_shapes() -> void:
	for f in ["res://scripts/fx/synergy_mark_layer.gd", "res://scripts/ui/big_hit_feel.gd"]:
		var src := FileAccess.get_file_as_string(f)
		for call in ["draw_circle(", "draw_rect(", "draw_arc(", "draw_line("]:
			assert_bool(src.contains(call)).override_failure_message("%s has %s" % [f, call]).is_false()
