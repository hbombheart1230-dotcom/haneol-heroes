extends GdUnitTestSuite
## 4타(마무리)가 빠른 칼에 굶지 않는다 (메인 12-23, 순신 빠른 칼 3장에서 30초에 1~2번뿐이던 것):
## 자동 평타가 새 칼을 계속 시작하면 3타가 닿은 뒤 마무리가 나갈 틈(= 간격 − 닿는 지연 − 닿은 뒤 시간)이 0에 가까워진다.
## 마무리를 기다리는 동안 자동 평타를 쉬어 틈을 연다. 판정: 허수아비 30초에 빠른 칼 3장의 마무리(1번) 피해가 1장의 절반 이상.

const Rig := preload("res://tests/hero_dps_rig.gd")
const TIME := 30.0


func after_test() -> void:
	BossSim.reset_globals()


func _finisher_damage(blades: int, gap: float, hero_id: String = "yi_sun_sin", card_id: StringName = &"blade") -> float:
	BossSim.reset_globals()
	await get_tree().physics_frame
	var hero := ResourceLoader.load("res://data/heroes/%s.tres" % hero_id, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as HeroData
	var rig = Rig.new(self)
	rig.setup(hero)
	rig.tap_gap = gap
	rig.build = RunBuild.new()
	rig.build.begin(rig.p, rig.caster, rig.atk)
	var card: UpgradeDef = null
	for u in hero.upgrade_pool.upgrades:
		if u.id == card_id:
			card = u
	for i in blades:
		rig.build.apply(card)
	rig.dummy()  # 허수아비를 먼저 세운다
	rig.run(TIME)
	var fin := 0.0
	for k in rig.tally:
		if String(k).begins_with("1번"):
			fin += float(rig.tally[k])
	rig.teardown()
	return fin


func test_finisher_not_starved_by_fast_blade() -> void:
	for gap: float in [0.2, 0.3]:
		var one: float = await _finisher_damage(1, gap)
		var two: float = await _finisher_damage(2, gap)
		var three: float = await _finisher_damage(3, gap)
		print("[finisher-window] tap_gap=%.1f finisher damage blade1=%.0f blade2=%.0f blade3=%.0f" % [gap, one, two, three])
		assert_float(one).is_greater(0.0)
		assert_float(two).is_greater_equal(one * 0.5)
		assert_float(three).is_greater_equal(one * 0.5)


## 네 영웅 모두: 공속 패 세 장(최대)에서도 마무리가 한 장의 절반 아래로 굶지 않는다 (메인 12-23 '네 영웅의 빠르기 패 최대').
func test_every_hero_max_speed_cards_keep_finisher() -> void:
	for hc: Array in [["yi_sun_sin", &"blade"], ["gwanggaeto", &"blade"], ["sejong", &"letters"], ["shin_saimdang", &"brush"]]:
		var one: float = await _finisher_damage(1, 0.2, hc[0], hc[1])
		var three: float = await _finisher_damage(3, 0.2, hc[0], hc[1])
		print("[finisher-window] hero=%s card=%s finisher damage x1=%.0f x3=%.0f" % [hc[0], hc[1], one, three])
		assert_float(three).override_failure_message("%s: 공속 패 3장 마무리 %.0f < 1장 %.0f의 절반" % [hc[0], three, one]).is_greater_equal(one * 0.5)
