extends GdUnitTestSuite
## 광개토 2번(벽력돌파)·3번(정복자의 일격) 겉모습 가르기 (사용자 12-08 "너무 비슷하다"): 2번 = 푸른 번개(빠름), 3번 = 흙·돌·금빛 왕관
## (무거움, 번개 없음) + 짧게 뛰어 내려찍는 몸. 판정·피해·범위·시간은 그대로 — 3번 판정은 뛰는 몸과 상관없이 시전 순간.

const HERO := preload("res://data/heroes/gwanggaeto.tres")


func _skill(id: StringName) -> SkillDef:
	for s in [HERO.kit.tap, HERO.kit.dash, HERO.kit.charge, HERO.kit.counter]:
		if s and (s as SkillDef).id == id:
			return s
	return null


func test_trail_is_blue_lightning() -> void:
	var t := _skill(&"thunder_trail") as ThunderTrailSkill
	var v := t.vfx_impact
	assert_bool(v.ramp != null and v.ramp.skill_row >= 0).is_true()
	var hi := v.ramp.gradient.sample(0.6)
	assert_bool(hi.b > hi.r + 0.3).override_failure_message(str(hi)).is_true()  # 푸름
	assert_bool(v.bolt_color.b > v.bolt_color.r).is_true()
	assert_float(t.bolt_width_mult).is_less(0.5)  # 가는 번개 줄
	assert_float(v.strip_time).is_less(0.3)  # 빠르게 꿰뚫음
	assert_float(t.width).is_equal(110.0)  # 판정 폭 그대로


func test_conqueror_is_earth_without_lightning() -> void:
	var c := _skill(&"conqueror") as ConquerorSkill
	var v := c.vfx_impact
	assert_bool(v.has_bolt()).is_false()
	assert_float(v.flicker).is_equal(0.0)
	assert_bool(v.ramp != null and v.ramp != _skill(&"thunder_trail").vfx_impact.ramp).is_true()
	for col in [v.color, v.glow_color, c.vfx_hit.color, c.vfx_cast.color, v.ramp.gradient.sample(0.85)]:
		var k := col as Color
		assert_bool(k.r > k.g * 1.6 and k.r > 0.4).override_failure_message(str(k)).is_false()  # 빨강 없음
		assert_bool(k.b > k.r).override_failure_message(str(k)).is_false()  # 보라·푸름 없음 (번개빛 빼기)
	assert_float(c.radius).is_equal(250.0)
	assert_float(c.stun_time).is_equal(1.2)
	assert_int(c.damage).is_equal(70)


func test_conqueror_leap_lands_before_last_beat() -> void:
	var c := _skill(&"conqueror") as ConquerorSkill
	var m := c.body_motion
	assert_object(m).is_not_null()
	assert_int(m.kind).is_equal(BodyMotionData.Kind.LEAP)
	assert_float(m.leap_up).is_less(c.beat_interval * (c.beats - 1))  # 마지막 쾅 전에 착지 (그림만, 판정은 시전 순간)


func test_ramp_rows_fit_atlas() -> void:
	for p in VfxRamp.SKILL:
		var r := load(p) as VfxRamp
		assert_int(VfxRamp.atlas_row(r)).is_less(VfxRamp.ROWS)
		assert_int(VfxRamp.atlas_row(r)).is_greater_equal(VfxRamp.HEROES * 2)
	assert_int(VfxRamp.atlas().get_height()).is_equal(VfxRamp.ROWS)
