extends GdUnitTestSuite
## 칼바람 외줄기 막타 (32, 검토 12-26): 맞는 폭이 그때 보이는 초승달 폭과 같고, 닿는 끝은 line_len (340) 안.

func _skill(r: float) -> BladeStormSkill:
	var s := BladeStormSkill.new()
	s.radius = r
	s.cone_deg = 70.4
	s.line_k = 1
	s.line_len = 340.0
	s.look = BladeStormLook.new()
	s.look.crescent = YiCrescentData.new()
	return s


## 초승달은 제 폭으로 떠나 끝까지 벌어진다 (38): 어느 거리에서나 맞는 폭 = 그때 보이는 폭의 90% + 몸.
func test_hit_width_matches_visible_width() -> void:
	for r: float in [400.0, 524.0, 700.0]:
		var s := _skill(r)
		s.look.crescent.long_final_w0 = PackedFloat32Array([BladeLineFly.visible_width(s) * 0.8])
		assert_float(BladeLineFly.width_at(s, 100.0)).is_equal_approx(BladeLineFly.visible_width(s) * 0.8, 0.01)
		assert_float(BladeLineFly.width_at(s, s.line_len)).is_equal_approx(BladeLineFly.visible_width(s), 0.01)
		for front: float in [140.0, 220.0, 300.0]:
			var w := BladeLineFly.width_at(s, front)
			var c := w * s.look.crescent.long_fly_ratio
			var y := w * BladeLineFly.WIDTH_K * 0.5
			var along := front - c + sqrt(c * c - y * y)
			assert_float(BladeLineFly.front_at(s, along, y)).is_equal_approx(front, 1.0)
			assert_bool(s.on_line(Vector2.ZERO, Vector2.RIGHT, Vector2(along, y + 6.0), 0.0)).is_true()
			assert_bool(s.on_line(Vector2.ZERO, Vector2.RIGHT, Vector2(along, y + 40.0), 0.0)).is_false()
		assert_bool(s.on_line(Vector2.ZERO, Vector2.RIGHT, Vector2(341.0, 0.0))).is_false()


## 막타 초승달은 같은 거리를 지날 때 37보다 작거나 가는 순간이 없고, 맞는 폭도 좁지 않다 (메인 12-30).
func test_the_final_is_never_smaller_than_before() -> void:
	var l := load("res://data/heroes/blade_storm/yi_crescent.tres") as YiCrescentData
	var base := (load("res://data/heroes/yi_sun_sin.tres") as HeroData).kit.charge as BladeStormSkill
	var was_reach := [360.0, 410.0, 490.0, 620.0, 720.0]
	for i in 5:
		var was := 2.0 * (float(was_reach[i]) + 100.0) * BladeLineFly.FINAL_K * sin(deg_to_rad(base.stage_deg[i] * 0.29 * l.last_arc_k) * 0.5)
		assert_float(l.long_final_w0[i]).is_between(was - 0.5, was + 1.5)
		assert_float(l.long_final_h0[i]).is_equal_approx(l.wave_px[i] / 1.5, 0.01)
		assert_float(l.long_final_px[i] / l.long_final_h0[i]).is_between(1.55, 1.65)


## 영웅 자료 (사용자 12-30 "긴 칼바람도 30도"): 넷째 장·보통 셋째 장 모두 30 ± 1도, 끝 폭은 약 490, 가까이는 37의 폭.
func test_the_long_storm_is_a_thirty_degree_fan() -> void:
	var pool := load("res://data/upgrades/yi_sun_sin_major.tres") as UpgradePool
	var lance: UpgradeDef = pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.id == &"major_lance")[0]
	var base := (load("res://data/heroes/yi_sun_sin.tres") as HeroData).kit.charge as BladeStormSkill
	for stage in [3, 4]:
		var s := base.duplicate() as BladeStormSkill
		s.line_k = 1
		for m in lance.mods:
			s.set(m.property, m.value if m.property == &"cone_k" else float(s.get(m.property)) + m.value)
		s.radius = base.stage_reach[stage] + s.reach_add
		s.cone_deg = base.stage_deg[stage] * s.cone_k
		s.line_len = s.radius
		assert_float(s.radius).is_equal([840.0, 940.0][stage - 3])
		assert_float(s.cone_deg).is_between(29.0, 31.0)
		var fan := 2.0 * s.radius * sin(deg_to_rad(15.0))
		assert_float(BladeLineFly.visible_width(s) / fan).is_between(0.95, 1.08)
		assert_bool(s.on_line(Vector2.ZERO, Vector2.UP, Vector2(230.0, -140.0), 20.0)).is_false()
		for a: float in [0.0, 30.0, 60.0]:  # 코앞에 붙은 적은 비껴 서도 맞는다
			assert_bool(s.on_line(Vector2.ZERO, Vector2.UP, Vector2.UP.rotated(deg_to_rad(a)) * 120.0, 14.0)).is_true()
		assert_bool(s.on_line(Vector2.ZERO, Vector2.UP, Vector2(150.0, -s.radius * 0.85), 20.0)).is_true()


func test_no_look_still_has_line() -> void:
	var s := _skill(524.0)
	s.look = null
	assert_bool(s.on_line(Vector2.ZERO, Vector2.RIGHT, Vector2(200.0, 0.0))).is_true()
