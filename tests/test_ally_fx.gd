extends GdUnitTestSuite
## 아군 효과 (12-17): 집 영웅 부름 나타남(영웅 색 붓 고리 + 빛)·물러감, 역사 장면마다 제 끝 자국·정점 빛, 스위치 '아군 효과'.

const L := PaintFlashLayer.Layer
const SCENES := ["hansan_crane_wing", "myeongnyang_anwi", "tsushima_fleet", "noryang_fire_arrows", "gyeongbok_juhwa",
	"four_garrisons_archers", "yodong_wall_archers", "ojuk_ink_dragon", "chochungdo_butterflies", "mukpodo_grapes",
	"samjogo", "goguryeo_host"]


func test_data_default_on_with_painted_art() -> void:
	var d := AllyFxData.get_default()
	assert_bool(d.on).is_true()
	for t in [d.ring_art, d.glow_art, d.smoke_art]:
		assert_object(t).is_not_null()


func test_arrival_has_ring_light_and_smoke_exit_no_light() -> void:
	var d := AllyFxData.get_default()
	var hero := load("res://data/heroes/yi_sun_sin.tres") as HeroData
	var l: PaintFlashLayer = auto_free(PaintFlashLayer.new())
	AllyArrivalFx.put(l, Vector2.ZERO, hero, true)
	assert_int(l.live_on(L.FLOOR)).is_equal(1)
	assert_int(l.live_on(L.ADD)).is_equal(1)  # 찬 빛 기둥 (별 심 없음)
	assert_int(l.live_on(L.TOP)).is_equal(d.smoke_count)
	var l2: PaintFlashLayer = auto_free(PaintFlashLayer.new())
	AllyArrivalFx.put(l2, Vector2.ZERO, hero, false)
	assert_int(l2.live_on(L.ADD)).is_equal(0)


func test_ring_uses_hero_colour_not_gold() -> void:
	var d := AllyFxData.get_default()
	for id in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
		var hero := load("res://data/heroes/%s.tres" % id) as HeroData
		var c := AllyArrivalFx.ring_color(hero, d)
		assert_float(c.r).is_equal_approx(hero.attack.swing_color.darkened(d.ring_ink).r, 0.001)
		assert_float(c.a).is_equal_approx(d.ring_alpha, 0.001)
		assert_bool(c.is_equal_approx(Color(UiStyle.GOLD, c.a))).is_false()


func test_each_scene_has_own_moment_with_legacy_and_light() -> void:
	var seen := {}
	for id in SCENES:
		var s := load("res://data/vfx/ally/setpiece/%s.tres" % id) as AllyShowData
		var m := s.moment
		assert_object(m).override_failure_message(id).is_not_null()
		assert_object(m.legacy).override_failure_message(id + " legacy").is_not_null()
		assert_object(m.light_art).override_failure_message(id + " light").is_not_null()
		assert_bool(seen.has(m)).override_failure_message(id + " shares a moment").is_false()
		seen[m] = true
		assert_float(m.after_time()).is_greater_equal(m.light_time)
		if m.splat_count > 0:
			assert_bool(m.splat_arts.is_empty()).override_failure_message(id + " end mark").is_false()


func test_switch_off_picks_legacy() -> void:
	var s := load("res://data/vfx/ally/setpiece/noryang_fire_arrows.tres") as AllyShowData
	var d := AllyFxData.get_default()
	assert_object(SetPieceMomentData.pick(s.moment)).is_same(s.moment)
	d.on = false
	assert_object(SetPieceMomentData.pick(s.moment)).is_same(s.moment.legacy)
	assert_bool(AllyFxData.enabled()).is_false()
	d.on = true
