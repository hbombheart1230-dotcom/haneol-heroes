extends GdUnitTestSuite
## 패 등급 (사용자 2026-12-02): 보통(하양) · 솜씨(파랑, 기술의 보이는 효과) · 짝(노랑) · 큰 변형(갈색) · 비움(보라).
## 짝패는 어려움부터 (SynergyDef.min_level 1): 보통에서는 켜지지 않고, 가중치·"짝:" 줄·짝 등급도 없다.

const YI := preload("res://data/heroes/yi_sun_sin.tres")


func after_test() -> void:
	SynergyState.reset()
	SynergyState.level = 0


func _up(id: StringName) -> UpgradeDef:
	for u in YI.upgrade_pool.upgrades:
		if u.id == id:
			return u
	return null


func test_tiers() -> void:
	assert_int(CardTier.of(_up(&"vitality"), false, null)).is_equal(CardTier.Tier.COMMON)  # 막기
	assert_int(CardTier.of(_up(&"blade"), false, null)).is_equal(CardTier.Tier.COMMON)  # 공격 속도
	assert_int(CardTier.of(_up(&"haeryong_deep"), false, null)).is_equal(CardTier.Tier.SKILL)  # 겹물결
	assert_int(CardTier.of(YI.major_pool.upgrades[0], true, null)).is_equal(CardTier.Tier.MAJOR)
	assert_int(CardTier.of(_up(&"pado_more"), false, YI.upgrade_pool.synergies[0])).is_equal(CardTier.Tier.PAIR)


func test_tier_data_no_seal_red() -> void:
	var d := CardTierData.get_default()
	assert_int(d.names.size()).is_equal(5)
	assert_int(d.colors.size()).is_equal(5)
	for c: Color in d.colors:  # 붉은 인주(적 예고 전용) 색이 아니다
		assert_bool(c.r > 0.75 and c.g < 0.35 and c.b < 0.35).is_false()
	assert_float(d.glow_of(CardTier.Tier.COMMON)).is_equal(0.0)  # 보통은 빛 없음


func test_pairs_open_only_from_hard() -> void:
	var pool := YI.upgrade_pool
	var wet: SynergyDef = null
	for s in pool.synergies:
		if s.id == &"yi_wet_tide":
			wet = s
	assert_object(wet).is_not_null()
	var stacks := {}
	for n in wet.needs:
		stacks[n] = 1
	var half := {wet.needs[0]: 1}
	var other := _up(wet.needs[1])
	for s in pool.synergies:
		assert_int(s.min_level).is_equal(1)  # 데이터에 적힌 여는 난이도
	SynergyState.level = 0  # 보통
	assert_bool(wet.met(stacks)).is_false()
	assert_object(pool.completes(other, half)).is_null()
	assert_float(pool.weight_of(other, half)).is_equal_approx(other.weight, 0.0001)
	assert_array(SynergyState.refresh(pool, stacks)).is_empty()
	SynergyState.level = 1  # 어려움
	assert_bool(wet.met(stacks)).is_true()
	assert_object(pool.completes(other, half)).is_same(wet)
	assert_float(pool.weight_of(other, half)).is_greater(other.weight * 0.999)
	assert_array(SynergyState.refresh(pool, stacks)).is_not_empty()
