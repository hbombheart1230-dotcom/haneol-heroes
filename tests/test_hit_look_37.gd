extends GdUnitTestSuite
## 37 맞는 획 손질: 만주 호의 두 톤 · 모든 전장의 찌르기가 원소 획 · 흰 바닥에서 보이는 영웅.

const STAGES := ["hansan_1592", "myeongnyang_1597", "noryang_1598", "silla_relief_400", "tsushima_1419", "manchuria_395", "yodong_402",
	"four_garrisons_1443", "gyeongbokgung_1433", "chochungdo", "chochungdo2_garden", "mukpodo_garden"]


func _stage(id: String) -> StageTheme:
	return load("res://data/stages/%s.tres" % id) as StageTheme


## 만주만 앞날이 밝고 뒤가 짙다. 나머지 전장은 한 톤 그대로.
func test_only_manchuria_has_a_lit_edge() -> void:
	var d := TroopHitData.get_default()
	for id: String in STAGES:
		var edge := TroopHitFx.edge_tone(d, _stage(id).element)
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
		seen[b.cut.body_tex] = true
	assert_int(seen.size()).is_greater(6)


## 묵포도만 맞은 뒤 깜빡임이 덜 옅고, 넝쿨 그늘에서도 몸이 보인다. 다른 무대는 공용 값.
func test_hero_stays_visible_on_white_paper() -> void:
	var d := HitReactionData.new()
	assert_float(HeroHitFlash.blink_alpha(d, null)).is_equal(d.blink_alpha)
	for id: String in STAGES:
		var a := HeroHitFlash.blink_alpha(d, _stage(id))
		assert_float(a).override_failure_message(id).is_equal_approx(0.7 if id == "mukpodo_garden" else d.blink_alpha, 0.001)
	for i in [1, 2, 3]:
		var g := load("res://data/stages/hazards/mukpodo_vine_%d.tres" % i) as GrassData
		assert_float(g.hidden_alpha).is_between(0.75, 0.95)
