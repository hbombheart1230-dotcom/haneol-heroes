extends GdUnitTestSuite
## 광개토 2번·3번 모양 가르기 (사용자 18.9 "색 모양 거의 비슷해 보라색 금색 둥근원형", 시안대로 12-09):
## 2번 벽력돌파 = 길 따라 줄 (둥근 먹 고리·모이는 둥근 입자 없음, 붓 번개 한 줄, 끝 세로 벼락 짧게),
## 3번 정복자의 일격 = 네모 도장 (돌던 왕관 고리·범위 고리·사방 직선 획 없음, 먹 갈라짐 + 마지막 쾅 도장). 판정은 그대로.

const HERO := "res://data/heroes/gwanggaeto.tres"


func _kit() -> SkillKit:
	return (ResourceLoader.load(HERO, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as HeroData).kit


func test_thunder_trail_is_a_line() -> void:
	var t := _kit().dash as ThunderTrailSkill
	assert_float(t.land_ring).is_equal(0.0)
	assert_object(t.line_tex).is_not_null()
	assert_bool(t.range_rings).is_false()
	assert_int(t.vfx_impact.gather_count).is_equal(0)
	assert_float(t.vfx_impact.bolt_height).is_less_equal(240.0)
	assert_float(t.width).is_equal(110.0)  # 판정 그대로
	assert_int(t.damage).is_equal(35)


func test_conqueror_is_a_stamp() -> void:
	var c := _kit().counter as ConquerorSkill
	assert_bool(c.range_rings).is_false()
	assert_object(c.stamp_vfx).is_not_null()
	assert_str(c.stamp_vfx.decal.resource_path).is_equal("res://assets/vfx/gw_seal.png")
	assert_float(c.stamp_vfx.decal_spin).is_equal(0.0)
	assert_bool(c.stamp_vfx.gold_ring).is_false()
	var v := c.vfx_impact
	assert_str(v.decal.resource_path).is_not_equal("res://assets/vfx/royal_shock.png")
	assert_float(v.decal_spin).is_equal(0.0)
	assert_int(v.piece_count).is_equal(0)
	assert_object(v.ramp).is_null()  # 금·먹색 그대로 (영웅 보라 색 띠 없음)
	assert_float(v.glow).is_equal(0.5)  # 반격 빛 낮춘 값 그대로 (우두머리 예고 빨강이 읽히게)
	assert_float(c.radius).is_equal(250.0)  # 판정 그대로
	assert_int(c.damage).is_equal(70)
