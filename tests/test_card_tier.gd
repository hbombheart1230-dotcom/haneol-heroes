extends GdUnitTestSuite
## 패 등급 (사용자 2026-12-02): 보통(하양) · 솜씨(파랑, 기술의 보이는 효과) · 짝(노랑) · 큰 변형(갈색) · 비움(보라).
## 짝패 여는 난이도 (SynergyDef.min_level): 사용자 2026-12-02 결정으로 데이터는 모두 0 = 보통부터. 문턱 위 판에서만 켜지고,
## 아래 판에서는 가중치·"짝:" 줄·짝 등급도 없다 (문턱 자체는 그대로 쓸 수 있게 남김).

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


func test_pairs_open_from_normal() -> void:
	for hero in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
		for s in (load("res://data/heroes/%s.tres" % hero) as HeroData).upgrade_pool.synergies:
			assert_int(s.min_level).is_equal(0)  # 데이터: 보통부터 (사용자 2026-12-02)
	SynergyState.level = 0  # 보통
	_assert_open(YI.upgrade_pool, _wet(YI.upgrade_pool), true)


func test_threshold_still_gates_below_it() -> void:
	var pool := YI.upgrade_pool
	var saved: Array[int] = []
	for s in pool.synergies:  # 짝은 바깥 .tres라 함께 쓰는 자원: 바꾼 문턱을 끝에 되돌린다
		saved.append(s.min_level)
		s.min_level = 1  # 문턱을 다시 올리면 (어려움부터)
	SynergyState.level = 0
	_assert_open(pool, _wet(pool), false)
	SynergyState.level = 1
	_assert_open(pool, _wet(pool), true)
	for i in pool.synergies.size():
		pool.synergies[i].min_level = saved[i]


func _wet(pool: UpgradePool) -> SynergyDef:
	for s in pool.synergies:
		if s.id == &"yi_wet_tide":
			return s
	return null


func _assert_open(pool: UpgradePool, wet: SynergyDef, on: bool) -> void:
	assert_object(wet).is_not_null()
	var stacks := {}
	for n in wet.needs:
		stacks[n] = 1
	var half := {wet.needs[0]: 1}
	var other := _up(wet.needs[1])
	assert_bool(wet.met(stacks)).is_equal(on)
	if on:
		assert_object(pool.completes(other, half)).is_same(wet)
		assert_float(pool.weight_of(other, half)).is_greater(other.weight * 0.999)
		assert_array(SynergyState.refresh(pool, stacks)).is_not_empty()
	else:
		assert_object(pool.completes(other, half)).is_null()
		assert_float(pool.weight_of(other, half)).is_equal_approx(other.weight, 0.0001)
		assert_array(SynergyState.refresh(pool, stacks)).is_empty()
