extends GdUnitTestSuite
## 광개토 2번·3번 그림 (사용자 18.9 "색 모양 거의 비슷해 보라색 금색 둥근원형" → 12-09 줄·도장 → 12-14 '18.9 손맛' 되돌림, 메인):
## 2번 벽력돌파 = 20.0 그림 그대로 (사용자 12-14 아침 '이미지는 지금 게 맘에 든다' → 먹 고리 0 · 모이는 입자 0 · 끝 벼락 220, 길 붓 번개 한 줄),
## 3번 정복자의 일격 = 컷인 + 도는 왕관 고리 (조각 10) — 금색은 무력화 전용이라 왕관 고리는 쪽빛 띠 (금 없음), '王' 도장은 그대로.
## 판정은 그대로. 12-09 그림은 12-14에 스위치와 함께 뺌 (18.9 그림이 기본).

const HERO := "res://data/heroes/gwanggaeto.tres"
const CROWN_RAMP := "res://data/vfx/ramp/gwanggaeto_crown.tres"


func _kit() -> SkillKit:
	return (ResourceLoader.load(HERO, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as HeroData).kit


func test_thunder_trail_20_look() -> void:
	var t := _kit().dash as ThunderTrailSkill
	assert_float(t.land_ring).is_equal(0.0)
	assert_bool(t.range_rings).is_false()
	assert_int(t.vfx_impact.gather_count).is_equal(0)
	assert_float(t.vfx_impact.bolt_height).is_equal(220.0)
	assert_float(t.width).is_equal(110.0)  # 판정 그대로
	assert_int(t.damage).is_equal(35)


func test_conqueror_189_crown_and_stamp() -> void:
	var c := _kit().counter as ConquerorSkill
	assert_bool(c.cutin).is_true()
	assert_bool(c.range_rings).is_false()
	assert_object(c.stamp_vfx).is_not_null()  # '王' 도장은 남김
	# 색 규칙 예외 (사용자 12-16 "옥쇄 색깔 이전으로"): 도장 그림만 20.8 금테·붉은 속. 다른 광개토 그림은 노랑·주황
	assert_str(c.stamp_vfx.decal.resource_path).is_equal("res://assets/vfx/gw_seal.png")
	var v := c.vfx_impact
	assert_object(v.decal).is_null()  # 옥쇄와 적을 덮던 검은 원판·부스러기는 없다 (사용자 12-25 "노이즈만 제거")
	assert_int(v.piece_count).is_equal(0)
	assert_float(v.ground_time).is_equal(0.0)
	assert_object(v.edge_mark_vfx).is_null()
	assert_bool(v.has_bolt()).is_false()  # 하늘 번개·금빛 알갱이 없이 지진만 (사용자 12-25 "번개가 너무 많아서 일부러 지진만")
	assert_int(v.count).is_equal(0)
	assert_bool(c.quake_ground).is_true()
	assert_int(c.hit_style).is_equal(_kit().tap.hit_style)  # 맞은 자리도 번개 줄기 대신 뇌진격과 같은 흙빛
	assert_str(v.ramp.resource_path).is_equal(CROWN_RAMP)
	assert_float(c.radius).is_equal(250.0)  # 판정 그대로
	assert_int(c.damage).is_equal(70)


## 금색은 무력화 전용 (12-14 메인): 왕관 고리 띠·빛에 금·노랑 (색상 35°~65°, 채도 있음)이 없다. 묵직하게: 가장 밝은 끝도 너무 희지 않다.
func test_crown_ring_has_no_gold() -> void:
	var r := load(CROWN_RAMP) as VfxRamp
	var v := (_kit().counter as ConquerorSkill).vfx_impact
	var cols: Array = Array(r.gradient.colors) + Array(r.deep.colors) + [r.shape_glow_color, v.glow_color, v.color, v.bolt_color]  # 3번 빛·입자·번개도 (검토 12-14)
	for c: Color in cols:  # 사용자 12-16: 광개토는 번개 노랑(52°~) + 주황, 파랑·보라 없음 — 무력화 금(42° 안팎)만 피한다
		var gold := c.s > 0.4 and c.v > 0.3 and c.h > 36.0 / 360.0 and c.h < 48.0 / 360.0
		assert_bool(gold).override_failure_message("%s h=%.0f" % [c, c.h * 360.0]).is_false()
		var blue := c.s > 0.15 and c.v > 0.12 and c.h > 180.0 / 360.0 and c.h < 300.0 / 360.0
		assert_bool(blue).override_failure_message("blue %s h=%.0f" % [c, c.h * 360.0]).is_false()
	assert_float(r.gradient.sample(1.0).v).is_less(0.99)
	VfxRamp.deep_rows = PackedInt32Array([0, 0, 0, 0])
	assert_int(VfxRamp.atlas_row(r)).is_equal(10)  # 덧띠 칸 5 (기본 줄)


## 도장은 어느 단계에서나 바로 선 한 장 (사용자 12-24): 겹마다 돌아간 도장이 포개져 '王'이 안 읽히던 것.
func test_stamp_is_one_upright_sheet_at_every_stage() -> void:
	var d := load("res://data/vfx/skill/gwanggaeto_conqueror_stamp.tres") as SkillVfxData
	assert_bool(d.decal_upright).is_true()
	for level in 13:
		assert_int(d.layers_for(level)).is_equal(1)
