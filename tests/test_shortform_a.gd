extends GdUnitTestSuite
## 숏폼 첫 1초 A안 (사용자 2026-12-04): 광개토 먹 그림자·벽력돌파 먹 번개·낙뢰 굵은 벼락·발묵 먹 꽃·정음진 적 위 글자·파도격 물기둥.
## 그림만 바꾸고 판정·피해는 그대로인지와, 새 그림 경로가 실제로 기록을 남기는지 본다.

const GW := "res://data/heroes/gwanggaeto.tres"


func after_test() -> void:
	Feedback.instance = null


func _skill(hero: String, id: StringName) -> SkillDef:
	var h: HeroData = load(hero)
	for d: SkillDef in [h.kit.tap, h.kit.dash, h.kit.charge, h.kit.counter]:
		if d and d.id == id:
			return d
	return null


func test_gwanggaeto_four_skills_cast_ink_shadow() -> void:
	for f in ["quake", "conqueror", "thunder_trail", "lightning"]:
		var v: SkillVfxData = load("res://data/vfx/skill/gwanggaeto_%s.tres" % f)
		assert_bool(v.has_ink_shadow()).override_failure_message(f).is_true()
		assert_float(v.ink_shadow.r + v.ink_shadow.g + v.ink_shadow.b).is_less(0.5)  # 먹색 (빨강 아님)


func test_decal_and_strip_leave_shadow_records() -> void:
	var dec := VfxDecals.new()
	add_child(auto_free(dec))
	var v: SkillVfxData = load("res://data/vfx/skill/gwanggaeto_lightning.tres")
	dec.burst(v, Vector2.ZERO)
	assert_int(dec.ink_shadow.count()).is_equal(1)
	var t: SkillVfxData = load("res://data/vfx/skill/gwanggaeto_thunder_trail.tres")
	dec.strip_for(t, Vector2.ZERO, Vector2(300, 0))
	assert_int(dec.ink_shadow.count()).is_equal(2)
	dec.ink_shadow.step(5.0)
	assert_int(dec.ink_shadow.count()).is_equal(0)
	var plain: SkillVfxData = load("res://data/vfx/skill/sejong_meteor.tres")  # 그림자 없는 그림은 그대로
	dec.burst(plain, Vector2.ZERO)
	assert_int(dec.ink_shadow.count()).is_equal(0)


func test_bolt_record_keeps_shadow() -> void:
	var fx := FxLayer.new()
	add_child(auto_free(fx))
	fx.add_bolt(Vector2.ZERO, Vector2(0, 100), 10.0, 0.2, Color.WHITE, 6, 20.0, 1.0, Color(0, 0, 0, 0.5), 2.0)
	assert_int(fx.record_count()).is_equal(1)
	fx.queue_redraw()  # 그리기 경로가 오류 없이 돈다
	await await_idle_frame()


func test_thunder_trail_ink_line_is_art_only() -> void:
	var s := _skill(GW, &"thunder_trail") as ThunderTrailSkill
	assert_float(s.dash_ink_width).is_greater(0.0)
	assert_int(s.damage).is_equal(35)  # 피해 그대로
	var lt := _skill(GW, &"lightning") as LightningSkill
	assert_int(lt.damage).is_equal(40)
	var lv: SkillVfxData = load("res://data/vfx/skill/gwanggaeto_lightning.tres")
	assert_float(lv.bolt_width).is_greater_equal(24.0)
	assert_float(lv.ground_time).is_greater(0.0)  # 그을음


func test_ink_bleed_blooms_scheduled_on_ticks() -> void:
	var s := _skill("res://data/heroes/shin_saimdang.tres", &"ink_bleed") as InkBleedSkill
	assert_object(s.bloom_vfx).is_not_null()
	assert_object(s.end_bloom_vfx).is_not_null()
	var ctx := SkillContext.new()
	assert_int(s.blooms(ctx, Vector2.ZERO, Vector2(300, 0))).is_equal(0)  # 영웅 없으면 아무것도 안 함


func test_orbit_glyphs_over_enemies_and_write_ticks() -> void:
	var s := _skill("res://data/heroes/sejong.tres", &"jeongeum") as JeongeumSkill
	assert_int(s.over_z).is_greater_equal(0)
	var o := OrbitGlyphs.new()
	o.over_z = s.over_z
	o.glyphs = "ㄱㄴㄷ"
	o.duration = 100.0
	add_child(auto_free(o))
	assert_bool(o.z_as_relative).is_false()
	assert_int(o.z_index).is_equal(s.over_z)
	o._age = 10.0
	assert_int(o._write_sounds()).is_equal(3)
	assert_int(o._write_sounds()).is_equal(3)  # 한 글자 한 번씩


func test_pado_pillar_art_only() -> void:
	var s := _skill("res://data/heroes/yi_sun_sin.tres", &"pado") as PadoSkill
	assert_object(s.pillar_vfx).is_not_null()
	assert_int(s.damage_per_hit).is_equal(10)
	var bare := PadoSkill.new()
	assert_bool(bare.pillar(SkillContext.new(), Vector2.ZERO)).is_false()


## 성좌진 (사용자 2026-12-04): 별 1.4배, 꼬리 별비로 내리는 시간 길게 (맞는 때는 그대로), 별빛 선 굵게.
func test_constellation_bigger_longer_thicker_art_only() -> void:
	var s := _skill("res://data/heroes/sejong.tres", &"constellation") as ConstellationSkill
	assert_float(s.rain_sizes[0]).is_greater_equal(220.0)
	assert_float(s.rain_linger).is_greater(0.0)
	assert_float(s.fall_delay).is_equal_approx(0.16, 0.001)  # 맞는 때 그대로
	assert_float(s.line_core).is_greater(6.0)
	assert_float(s.line_width).is_equal_approx(62.0, 0.001)  # 판정 폭 그대로
