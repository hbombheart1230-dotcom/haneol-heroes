extends GdUnitTestSuite
## 순신 '빠른 칼' 해룡참 여운 (사용자 12-23 '가'): 박자(3타→4타)는 그대로, 빨라진 몫에만 마무리 뒤 쉼이 붙는다.
## 빠른 칼 0장 = 지금 그대로, 장마다 finisher_recover가 늘고 평타 간격은 줄어, 한 번(4타+쉼)의 길이가 줄되 너무 짧아지지 않는다.

const BASE_RECOVER := 0.25


func _build() -> RunBuild:
	var b := RunBuild.new()
	b.hero = (load("res://data/heroes/yi_sun_sin.tres") as HeroData).duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	return b


func _blade(b: RunBuild) -> UpgradeDef:
	for u in b.hero.upgrade_pool.upgrades:
		if u.id == &"blade":
			return u
	return null


## 순수: 한 번(마무리까지 네 번 + 쉼)의 길이 (초) — 손이 칠 수 있는 가장 빠른 간격.
func _cycle(b: RunBuild) -> float:
	var a := b.hero.attack
	var gap: float = a.melee_interval * ComboSteps.at(a.step_gap_mults, 4, b.hero.kit.tap_min_gap_mult)
	var t: float = gap * float(b.hero.kit.combo_hits + 1) + b.hero.kit.finisher_recover
	# 빠른 칼은 평타만: 마무리는 앞 마무리에서 quick_min_cycle 안엔 다시 안 나감 (메인 12-23 dff1327f)
	return maxf(t, b.hero.kit.quick_min_cycle) if b.hero.kit.quick_cards > 0.0 else t


func test_zero_cards_is_unchanged() -> void:
	var b := _build()
	assert_float(b.hero.kit.finisher_recover).is_equal_approx(BASE_RECOVER, 0.0001)


func test_each_card_adds_afterglow_and_cycle_gets_shorter_but_not_too_short() -> void:
	var b := _build()
	var prev := _cycle(b)
	var c0 := prev
	for k in range(1, 4):
		b.apply(_blade(b))
		assert_float(b.hero.kit.finisher_recover).is_equal_approx(BASE_RECOVER, 0.0001)  # 여운 0 (메인 12-23 af14c084)
		var now := _cycle(b)
		assert_float(now).is_less(prev)  # 여전히 빠른 칼은 빠르다
		prev = now
	assert_float(prev).is_greater(c0 * 0.7)  # 세 장이 지금의 70%보다 빨라지지 않는다
	assert_float(b.hero.kit.finisher_recover).is_less_equal(0.55)  # 여운은 0.2~0.3초 더 (기본 0.25 포함 0.5쯤)
