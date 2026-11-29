extends GdUnitTestSuite
## 화면 가장자리 먹 번짐 (InkBleedTex, ZoneData.vignette): 초충도 세 구역은 옅게 → 중간 → 짙게, 가운데는 비어 예고가 읽힌다.
## 번짐 0은 예전 둥근 기울기와 같은 모양 (다른 무대는 그대로).


func test_center_stays_clear_and_edge_inks() -> void:
	var c := Vector2(96, 96)
	for b in [0.0, 0.5, 1.0]:
		assert_float(InkBleedTex.alpha_at(c, c, 96.0, b, 1.0)).is_equal(0.0)  # 한가운데는 늘 빈다
		# 가장 많이 번져도 (잡음 1) 반 폭의 CLEAR - WOBBLE×bleed 안은 빈다: 번짐 1이면 0.28, 기본 0.5면 0.44
		var safe: float = InkBleedTex.CLEAR - InkBleedTex.WOBBLE * b - 0.01
		assert_float(InkBleedTex.alpha_at(c + Vector2(96 * safe, 0), c, 96.0, b, 1.0)).is_equal(0.0)
	var st := load("res://data/stages/chochungdo.tres") as StageTheme
	assert_float(InkBleedTex.CLEAR - InkBleedTex.WOBBLE * st.vignette_bleed).is_greater(0.4)  # 초충도 기본: 가운데 넓게 빔
	assert_float(InkBleedTex.alpha_at(Vector2(0, 0), c, 96.0, 0.0, 0.0)).is_equal(1.0)  # 모서리는 짙다


## 번짐 0: 예전 GradientTexture2D (채움 반지름 0.55 uv, 0.55 지점부터 먹이 곧게)와 같은 값.
func test_zero_bleed_matches_old_gradient() -> void:
	var c := Vector2(96, 96)
	for d in [0.0, 40.0, 58.0, 70.0, 90.0, 105.0, 130.0]:
		var uv: float = d / 192.0
		var old := clampf((uv / 0.55 - 0.55) / 0.45, 0.0, 1.0)
		assert_float(InkBleedTex.alpha_at(c + Vector2(d, 0), c, 96.0, 0.0, 0.9)).is_equal_approx(old, 0.001)


func test_bleed_wobbles_the_edge() -> void:
	var c := Vector2(96, 96)
	var p := c + Vector2(80, 0)
	var dry := InkBleedTex.alpha_at(p, c, 96.0, 0.0, 0.0)
	assert_float(InkBleedTex.alpha_at(p, c, 96.0, 1.0, 1.0)).is_greater(dry)  # 먹이 안으로 번진 곳
	assert_float(InkBleedTex.alpha_at(p, c, 96.0, 1.0, -1.0)).is_less(dry)  # 덜 번진 곳
	var t := InkBleedTex.make(0.5, 32)
	assert_object(t).is_not_null()
	assert_object(InkBleedTex.make(0.5, 32)).is_same(t)  # 같은 값은 다시 그리지 않는다


func test_chochungdo_zones_darken_step_by_step() -> void:
	var st := load("res://data/stages/chochungdo.tres") as StageTheme
	assert_int(st.zones.size()).is_equal(3)
	var prev := 0.0
	for z: ZoneData in st.zones:
		assert_float(z.vignette).override_failure_message(z.title).is_greater(prev)
		assert_float(z.vignette).is_less_equal(0.7)  # 기본은 '약하게': 가장자리 적·예고가 묻히지 않게
		prev = z.vignette
	assert_float(st.vignette_bleed).is_greater(0.0)


func test_other_stages_keep_their_vignette() -> void:
	for id in ["hansan_1592", "manchuria_395", "gyeongbokgung_1433"]:
		var st := load("res://data/stages/%s.tres" % id) as StageTheme
		assert_float(st.vignette_bleed).override_failure_message(id).is_equal(0.0)
		assert_float(st.vignette_reach).override_failure_message(id).is_equal(0.0)
		for z: ZoneData in st.zones:
			assert_float(z.vignette).override_failure_message("%s/%s" % [id, z.title]).is_less(0.0)
			assert_float(z.vignette_bleed).is_less(0.0)
			assert_float(z.vignette_reach).is_less(0.0)


## reach (먹이 들어오는 폭): 넓고 또렷해져도 화면 가운데(MIN_CLEAR 안)는 늘 빈다, reach 0은 예전 그대로.
func test_reach_widens_ink_but_keeps_center_clear() -> void:
	var c := Vector2(96, 96)
	var p := c + Vector2(96 * 0.75, 0)
	assert_float(InkBleedTex.alpha_at(p, c, 96.0, 0.5, 0.0, 1.0)).is_greater(InkBleedTex.alpha_at(p, c, 96.0, 0.5, 0.0, 0.0))
	for b in [0.0, 0.8, 1.0]:
		var inside := c + Vector2(96 * (InkBleedTex.MIN_CLEAR - 0.01), 0)
		assert_float(InkBleedTex.alpha_at(inside, c, 96.0, b, 1.0, 1.0)).is_equal(0.0)
	assert_float(InkBleedTex.alpha_at(p, c, 96.0, 0.3, 0.4, 0.0)).is_equal(InkBleedTex.alpha_at(p, c, 96.0, 0.3, 0.4))
	assert_object(InkBleedTex.make(0.5, 32, 7, 0.7)).is_not_same(InkBleedTex.make(0.5, 32, 7, 0.0))
