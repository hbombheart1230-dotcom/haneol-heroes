extends GdUnitTestSuite
## 기술 모습 3·4단계 모양 (SkillStageLook · StageAccent · StageLookFx): 영웅마다 안 가·나, 고른 안은 data/feel/stage_look/<영웅>.tres pick.

const HEROES := {
	"yi_sun_sin": "res://data/vfx/skill/yi_sun_sin_haeryong.tres",
	"gwanggaeto": "res://data/vfx/skill/gwanggaeto_lightning.tres",
	"sejong": "res://data/vfx/skill/sejong_jeongeum.tres",
	"shin_saimdang": "res://data/vfx/skill/shin_saimdang_canvas.tres",
}


func _look(hero: String) -> SkillStageLook:
	return load("res://data/feel/stage_look/%s.tres" % hero) as SkillStageLook


func _accent(from: int, pts: PackedVector2Array, size_k := 0.5, delay := 0.0, step := 0.0) -> StageAccent:
	var a := StageAccent.new()
	a.from_stage = from
	a.vfx = SkillVfxData.new()
	a.points = pts
	a.size_k = size_k
	a.delay = delay
	a.step = step
	return a


## 사용자가 고른 안 (2026-12-02, 아침 결정 4번 추천대로): 순신 가, 광개토 가, 세종 가, 사임당 나.
## 순신은 12-14 '추천' S3 '한 장 연속'으로 끔 (해룡참 얹기 그림 없이, 강화는 크기·밝기로).
const PICKED := {
	"yi_sun_sin": SkillStageLook.Pick.OFF,
	"gwanggaeto": SkillStageLook.Pick.A,
	"sejong": SkillStageLook.Pick.A,
	"shin_saimdang": SkillStageLook.Pick.B,
}


func test_every_hero_uses_the_user_pick_and_is_wired_to_its_skill_art() -> void:
	for hero in HEROES:
		var look := _look(hero)
		assert_object(look).override_failure_message(hero).is_not_null()
		assert_int(look.pick).override_failure_message("%s pick must match the user's choice" % hero).is_equal(PICKED[hero])
		var v := load(HEROES[hero]) as SkillVfxData
		assert_bool(v.growth).is_true()
		assert_str(v.stage_look.resource_path).is_equal(look.resource_path)


## 그림 판 대신 글자 조각만 흩는 얹기 (세종 정음진 12-15 '가+나': 앙부일구 판이 해시계와 헷갈려 뺌).
const GLYPH_ONLY := ["res://data/vfx/stage_look/sj_glyph_spark.tres"]


func test_both_options_have_stage_3_and_4_art_from_existing_pictures() -> void:
	for hero in HEROES:
		var look := _look(hero)
		for opt in [look.a, look.b]:
			var stages := {}
			for acc: StageAccent in opt:
				stages[acc.from_stage] = true
				assert_object(acc.vfx).override_failure_message(hero).is_not_null()
				assert_object(acc.vfx.stage_look).override_failure_message("%s accent must not stack looks" % hero).is_null()
				assert_bool(acc.points.size() > 0).is_true()
				if GLYPH_ONLY.has(acc.vfx.resource_path):  # 판 없이 글자 조각만 (작은 수)
					assert_bool(acc.vfx.has_decal()).override_failure_message("%s glyph accent has a plate" % hero).is_false()
					assert_int(acc.vfx.shape).is_equal(SkillVfxData.Shape.GLYPH)
					assert_int(acc.vfx.count).is_between(1, 10)
					continue
				assert_bool(acc.vfx.has_decal()).override_failure_message("%s accent has no picture" % hero).is_true()
				assert_int(acc.vfx.count).override_failure_message("%s accent adds no particles" % hero).is_equal(0)
				assert_str(acc.vfx.decal.resource_path).starts_with("res://assets/vfx/")
				var g := acc.vfx.glow_color
				assert_bool(g.r - maxf(g.g, g.b) < 0.2).override_failure_message("%s glow must not be red" % hero).is_true()
			assert_bool(stages.has(3) and stages.has(4)).override_failure_message("%s needs stage 3 and 4 art" % hero).is_true()


func test_active_follows_pick_and_stage() -> void:
	var look := SkillStageLook.new()
	var a3 := _accent(3, PackedVector2Array([Vector2.ZERO]))
	var a4 := _accent(4, PackedVector2Array([Vector2.ZERO]))
	var b3 := _accent(3, PackedVector2Array([Vector2.ZERO]))
	look.a = [a3, a4]
	look.b = [b3]
	assert_array(look.active(4)).is_empty()  # OFF
	look.pick = SkillStageLook.Pick.A
	assert_array(look.active(2)).is_empty()
	assert_array(look.active(3)).contains_exactly([a3])
	assert_array(look.active(4)).contains_exactly([a3, a4])
	look.pick = SkillStageLook.Pick.B
	assert_array(look.active(4)).contains_exactly([b3])


func test_plan_places_art_around_the_hit_with_delays() -> void:
	var look := SkillStageLook.new()
	look.pick = SkillStageLook.Pick.A
	look.base_radius = 100.0
	var acc := _accent(3, PackedVector2Array([Vector2(1, 0), Vector2(0, -0.5)]), 0.4, 0.1, 0.05)
	look.a = [acc]
	var p := StageLookFx.plan(look, 3, Vector2(10, 20), Vector2.LEFT, 200.0)
	assert_int(p.size()).is_equal(2)
	assert_vector(p[0]["pos"]).is_equal(Vector2(210, 20))
	assert_vector(p[1]["pos"]).is_equal(Vector2(10, -80))
	assert_float(p[0]["fit"]).is_equal_approx(80.0, 0.001)
	assert_float(p[0]["delay"]).is_equal_approx(0.1, 0.001)
	assert_float(p[1]["delay"]).is_equal_approx(0.15, 0.001)
	assert_vector(p[0]["dir"]).is_equal(Vector2.LEFT)  # KEEP
	var q := StageLookFx.plan(look, 3, Vector2.ZERO, Vector2.ZERO, 0.0)  # 판정 반경 모름 → base_radius
	assert_vector(q[0]["pos"]).is_equal(Vector2(100, 0))
	acc.dir_mode = StageAccent.Dir.OUT
	var o := StageLookFx.plan(look, 3, Vector2.ZERO, Vector2.LEFT, 100.0)
	assert_vector(o[1]["dir"]).is_equal(Vector2.UP)
	assert_array(StageLookFx.plan(look, 2, Vector2.ZERO, Vector2.ZERO, 100.0)).is_empty()


func test_real_looks_plan_more_at_stage_4_than_3_for_both_options() -> void:
	for hero in HEROES:
		var look := _look(hero).duplicate() as SkillStageLook
		for pick in [SkillStageLook.Pick.A, SkillStageLook.Pick.B]:
			look.pick = pick
			var n2 := StageLookFx.plan(look, 2, Vector2.ZERO, Vector2.ZERO, 100.0).size()
			var n3 := StageLookFx.plan(look, 3, Vector2.ZERO, Vector2.ZERO, 100.0).size()
			var n4 := StageLookFx.plan(look, 4, Vector2.ZERO, Vector2.ZERO, 100.0).size()
			# 2단계 얹기 0개 단언은 뺌 (시험 기준 변경 12-17, 메인: yi 효과 균형 판이 정음진 1·2단계에 작은 자모를 얹음) — 3·4단계 늘어남은 그대로
			assert_int(n2).is_less_equal(n3 if n3 > 0 else 0)
			assert_bool(n3 > 0 and n4 > n3).override_failure_message("%s pick %d: %d / %d" % [hero, pick, n3, n4]).is_true()


func test_play_without_feedback_is_safe() -> void:
	var v := load(HEROES["yi_sun_sin"]) as SkillVfxData
	StageLookFx.play(v, Vector2.ZERO, Vector2.ZERO, 99, 100.0)
	Feedback.vfx_burst(v, Vector2.ZERO, Vector2.ZERO, 99, 100.0)
	assert_bool(true).is_true()


func test_gwanggaeto_dims_old_bolts_only_from_stage_4_and_only_when_picked() -> void:
	var look := _look("gwanggaeto").duplicate() as SkillStageLook
	assert_float(look.bolt_alpha).is_less(1.0)
	assert_float(look.bolt_alpha_at(3)).is_equal(1.0)
	assert_float(look.bolt_alpha_at(4)).is_equal(look.bolt_alpha)
	look.pick = SkillStageLook.Pick.OFF
	assert_float(look.bolt_alpha_at(4)).is_equal(1.0)
	for hero in ["yi_sun_sin", "sejong", "shin_saimdang"]:  # 다른 영웅은 그대로
		assert_float(_look(hero).bolt_alpha_at(4)).is_equal(1.0)


func test_fx_layer_bolt_keeps_the_dim_alpha() -> void:
	var fx := FxLayer.new()
	fx.add_bolt(Vector2.ZERO, Vector2(0, 100), 10.0, 0.3, Color.GOLD, 4, 10.0, 0.35)
	fx.add_bolt(Vector2.ZERO, Vector2(0, 100), 10.0, 0.3, Color.GOLD)
	var recs: Array = fx.get("_fx")
	assert_float(float(recs[0]["a"])).is_equal_approx(0.35, 0.001)
	assert_float(float(recs[1]["a"])).is_equal(1.0)
	fx.free()
