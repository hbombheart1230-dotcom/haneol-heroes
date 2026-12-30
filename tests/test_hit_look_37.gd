extends GdUnitTestSuite
## 37 맞는 획 손질: 만주 호의 두 톤 · 모든 전장의 찌르기가 원소 획 · 흰 바닥에서 보이는 영웅.

const STAGES := ["hansan_1592", "myeongnyang_1597", "noryang_1598", "silla_relief_400", "tsushima_1419", "manchuria_395", "yodong_402",
	"four_garrisons_1443", "gyeongbokgung_1433", "chochungdo", "chochungdo2_garden", "mukpodo_garden"]


func _stage(id: String) -> StageTheme:
	return load("res://data/stages/%s.tres" % id) as StageTheme


## 만주만 앞날이 밝고 뒤가 짙다. 나머지 전장은 한 톤 그대로 (한산은 졸병 호가 밝은 은이라 더 진하다, 39).
func test_only_manchuria_has_a_lit_edge() -> void:
	var d := TroopHitData.get_default()
	for id: String in STAGES:
		var edge := TroopHitFx.edge_tone(d, _stage(id).element)
		assert_float(TroopHitFx.arc_tone(d, _stage(id).element).a).override_failure_message(id).is_equal_approx({"manchuria_395": 1.0, "hansan_1592": 0.95}.get(id, d.arc_color.a), 0.001)
		assert_bool(edge.a > 0.0).override_failure_message(id).is_equal(id == "manchuria_395")
	var el := _stage("manchuria_395").element
	assert_float(TroopHitFx.edge_tone(d, el).get_luminance() - TroopHitFx.arc_tone(d, el).get_luminance()).is_greater(0.5)
	assert_float(TroopHitFx.edge_tone(d, null).a).is_equal(0.0)


## 두 톤은 그림 한 장을 나눈 것: 조각 셋이 이어 붙고(겹치지 않음) 바깥 크기는 한 장과 같다.
func test_two_tone_is_one_picture() -> void:
	var one := InkBatch.new()
	var two := InkBatch.new()
	var s := Vector2(200, 100)
	one.stamp(Transform2D.IDENTITY, Rect2(-s * 0.5, s), Color.WHITE)
	PaintFlashLayer.two_tone(two, Transform2D.IDENTITY, s, Color.BLACK, Color.WHITE)
	assert_int(two.points.size()).is_equal(12)
	assert_int(two.uvs.size()).is_equal(12)
	for i in 2:  # 앞 조각의 오른쪽 = 뒤 조각의 왼쪽
		assert_vector(two.points[i * 4 + 1]).is_equal(two.points[i * 4 + 4])
	assert_vector(two.points[0]).is_equal(one.points[0])
	assert_vector(two.points[10]).is_equal(one.points[2])
	assert_vector(two.uvs[10]).is_equal(Vector2.ONE)
	assert_bool(two.colors[0] == Color.BLACK and two.colors[9] == Color.WHITE).is_true()


## 옛 창 그림(흰 심 = 번개 줄)은 어느 전장에서도 정예·중장의 곧은 찌르기에 안 나온다.
func test_every_stage_thrusts_with_its_own_stroke() -> void:
	var seen := {}
	for id: String in STAGES:
		var b := _stage(id).element.elite
		assert_object(b).override_failure_message(id).is_not_null()
		assert_object(b.cut).override_failure_message(id).is_not_null()
		assert_object(b.cut.body_tex).override_failure_message(id).is_not_null()
		assert_float(b.cut_wide).override_failure_message(id).is_between(1.0, 1.35)
		seen[[b.cut.body_tex, b.cut.body_color]] = true
	assert_int(seen.size()).is_greater(6)


## 37에 새로 단 일곱 전장: 묶는 올가미(창2)는 사슬 그림 그대로, 맞기 전부터 긋고, 끝에서 터진다. 먼저 있던 다섯은 그대로.
func test_new_cuts_leave_the_chain_alone() -> void:
	var stab := EnemyAttackData.new()
	stab.kind = EnemyAttackData.Kind.THRUST
	stab.length = 280.0
	stab.width = 70.0
	stab.move_tag = &"창1"
	var chain := stab.duplicate() as EnemyAttackData
	chain.move_tag = &"창2"
	var fresh := 0
	for id: String in STAGES:
		var b := _stage(id).element.elite
		assert_bool(EliteBrush.cuts(b, stab)).override_failure_message(id).is_true()
		assert_bool(EliteBrush.cuts(b, chain)).override_failure_message(id).is_equal(not b.cut_leads)
		if b.cut_leads:
			fresh += 1
			assert_object(b.cut_hit).override_failure_message(id).is_not_null()
	assert_int(fresh).is_equal(7)
	assert_bool(EliteBrush.cuts(null, stab)).is_false()


## 맞은 뒤 가장 옅은 틀에서도 영웅이 바닥에 안 묻힌다: 붉은 옷이 또렷한 세종 무대 셋만 공용 값, 나머지는 더 진하게. 깜빡임은 어디서나 남는다.
## 묵포도는 넝쿨 그늘에서도 몸이 보인다.
func test_hero_stays_visible_while_blinking() -> void:
	var d := HitReactionData.new()
	assert_float(HeroHitFlash.blink_alpha(d, null)).is_equal(d.blink_alpha)
	for id: String in STAGES + ["survival_field"]:
		var a := HeroHitFlash.blink_alpha(d, _stage(id))
		if id in ["tsushima_1419", "four_garrisons_1443", "gyeongbokgung_1433"]:
			assert_float(a).override_failure_message(id).is_equal(d.blink_alpha)
		else:
			assert_float(a).override_failure_message(id).is_between(0.55, 0.7)
	for i in [1, 2, 3]:
		var g := load("res://data/stages/hazards/mukpodo_vine_%d.tres" % i) as GrassData
		assert_float(g.hidden_alpha).is_between(0.75, 0.95)


## 미리 그은 찌르기는 맞는 틀에 끝이 터지고, 맞는 틀에 새로 긋는 찌르기는 붓끝이 거의 다 간 뒤에 터진다 (12-29).
func test_the_tip_burst_waits_for_the_stroke() -> void:
	for id: String in STAGES:
		var b := _stage(id).element.elite
		var wait := EliteBrush.cut_wait(b)
		assert_float(StrokeReveal.progress(wait, b.cut.draw_on)).override_failure_message(id).is_greater_equal(0.74)
		StrikeLead._early = true
		var led := EliteBrush.cut_wait(b)
		StrikeLead._early = false
		assert_float(led).override_failure_message(id).is_equal(0.0)
