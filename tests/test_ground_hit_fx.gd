extends GdUnitTestSuite
## 바닥이 맞은 순간 (GroundHitFx, 12-24): 바닥 종류마다 조각 수, 중력·두 번 튐, 0.35초 안에 사라짐, 전장마다 바닥 종류.

const STAGES := ["hansan_1592", "myeongnyang_1597", "noryang_1598", "manchuria_395", "yodong_402", "silla_relief_400",
	"gyeongbokgung_1433", "four_garrisons_1443", "tsushima_1419", "chochungdo", "chochungdo2_garden", "mukpodo_garden"]


func _fx() -> GroundHitFx:
	VfxRng.seed_for_test(3)
	return auto_free(GroundHitFx.new())


func test_every_kind_throws_six_to_ten_pieces_and_clears_in_time() -> void:
	var d := GroundHitData.get_default()
	assert_float(d.life).is_less_equal(0.35)
	for id: StringName in d.kinds:
		var k := d.kind(id)
		assert_object(k.piece_art).override_failure_message(id).is_not_null()
		# 12-24 메인: 흙은 각진 덩이 4~5, 종이 먹 방울은 반 (3~5) — 나머지는 여섯에서 열
		assert_int(k.pieces.x).override_failure_message(id).is_greater_equal(3 if id in [&"earth", &"paper"] else 6)
		assert_int(k.pieces.y).override_failure_message(id).is_less_equal(10)
		assert_float(k.once_time).override_failure_message(id).is_less_equal(d.life)
		var fx := _fx()
		fx.hit(id, Vector2.ZERO, 80.0, true)
		assert_int(fx.live_count()).override_failure_message(id).is_greater_equal(k.pieces.y)
		for i in 22:  # 0.367초
			fx.step(1.0 / 60.0)
		assert_int(fx.live_count()).override_failure_message(id).is_equal(0)  # 바닥에 남는 것 없음


func test_pieces_rise_fall_and_bounce() -> void:
	var fx := _fx()
	fx.hit(&"wood", Vector2.ZERO, 60.0)
	var top := 0.0
	var landed := false
	var rose_again := false
	for i in 20:
		fx.step(1.0 / 60.0)
		var h := fx.height_of(0)
		top = maxf(top, h)
		if top > 5.0 and h <= 0.01:
			landed = true
		elif landed and h > 0.1:
			rose_again = true
	assert_float(top).is_greater(5.0)
	assert_bool(landed).is_true()
	assert_bool(rose_again).is_true()


func test_unknown_floor_falls_back_and_stages_name_a_known_kind() -> void:
	var d := GroundHitData.get_default()
	assert_object(d.kind(&"")).is_same(d.kind(d.fallback))
	for id: String in STAGES:
		var t := load("res://data/stages/%s.tres" % id) as StageTheme
		assert_bool(d.kinds.has(t.floor_kind)).override_failure_message(id).is_true()


func test_zone_floor_overrides_the_stage_floor() -> void:
	GroundHitFx.stage = load("res://data/stages/myeongnyang_1597.tres") as StageTheme
	GroundHitFx.zone_kind = &""
	assert_str(String(GroundHitFx.floor_kind())).is_equal("earth")  # 뭍 (무대 그림)
	GroundHitFx.zone_kind = &"wood"  # 난파선·대장선 갑판 (ZoneLook.apply)
	assert_str(String(GroundHitFx.floor_kind())).is_equal("wood")
	GroundHitFx.zone_kind = &""
	GroundHitFx.stage = null


func test_paper_drops_stay_on_the_floor_side() -> void:
	var fx := _fx()
	var at := Vector2(200, 200)
	fx.hit(&"paper", at, 60.0, true)
	for i in fx._n:
		if fx._t[i] >= 0.0 and fx._mode[i] == 0:
			assert_float(fx._vel[i].y).is_greater_equal(0.0)  # 화면 아래쪽으로만 (치마 위에 먹점이 안 앉게)


func after_test() -> void:
	VfxRng.reset()  # 고정한 연출 난수를 다음 묶음에 넘기지 않는다


## 34: 졸병 내려찍기 조각은 전장 원소 색. 바닥 종류 색이 맞는 곳(만주 흙 등)은 비워 둔다. 누런 조각이 원소와 어긋나는 전장에 없다.
func test_troop_floor_follows_the_stage_element() -> void:
	var own := ["hansan_1592", "myeongnyang_1597", "four_garrisons_1443", "gyeongbokgung_1433", "yodong_402", "silla_relief_400"]
	for id: String in STAGES:
		GroundHitFx.stage = load("res://data/stages/%s.tres" % id) as StageTheme
		var k := GroundHitFx.troop_kind()
		assert_bool(k != null).override_failure_message(id).is_equal(id in own)
		if k == null:
			continue
		for c: Color in [k.piece_light, k.piece_shade, k.dust_color, k.heavy.chip_light, k.heavy.chip_dark]:
			assert_float(c.r - c.b).override_failure_message("%s %s 누렇다" % [id, c]).is_less(0.05)
		var floor_hit := GroundHitData.get_default().kind(&"earth").heavy
		assert_float(k.heavy.peak).is_less(floor_hit.peak)  # 정예보다 작고 옅게
		assert_float(k.heavy.chip_size).is_less(floor_hit.chip_size)
		assert_float(k.heavy.reach).is_less_equal(1.0)
	GroundHitFx.stage = null


func test_troop_pieces_clear_in_time() -> void:
	for f in ["hansan", "myeongnyang", "four_garrisons", "gyeongbok", "yodong", "silla"]:
		var fx := _fx()
		var k := load("res://data/vfx/hit/troop/%s.tres" % f) as GroundHitKind
		fx.hit(&"wood", Vector2.ZERO, 80.0, false, k)
		assert_int(fx.live_count()).override_failure_message(f).is_equal(k.pieces.x + k.dust.x)
		for i in 22:
			fx.step(1.0 / 60.0)
		assert_int(fx.live_count()).is_equal(0)
