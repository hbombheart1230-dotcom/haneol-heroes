extends GdUnitTestSuite
## 순신 '빠른 칼'(공속) × 해룡참 패 화력 재기 (보고용, 12-23 메인 '해룡참 무한대'): 빠른 칼 0~3장 × 해룡참 패 없음/셋 × 손 탭 간격 0.2·0.1초.
## 허수아비 하나에 30초, 틀(tests/hero_dps_rig.gd)은 평타·1번(해룡참 마무리)·2·3·4번을 다 쓴다. 결과 [yi-quick] 줄: 초당 피해, 해룡참 몫, 해룡참 수(초당).
## 판정은 하나 — 끝까지 돌고 피해가 0이 아닐 것 (숫자는 로그로 본다).

const Rig := preload("res://tests/hero_dps_rig.gd")
const TIME := 30.0
const WAVE3 := ["haeryong_wide", "haeryong_deep", "sign_storm"]


func after_test() -> void:
	BossSim.reset_globals()


func _hero() -> HeroData:
	return ResourceLoader.load("res://data/heroes/yi_sun_sin.tres", "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as HeroData


func _card(h: HeroData, id: String) -> UpgradeDef:
	for u in h.upgrade_pool.upgrades:
		if u.id == StringName(id):
			return u
	return null


func _measure(blade: int, cards: Array, gap: float) -> Array:
	BossSim.reset_globals()
	await get_tree().physics_frame
	var hero := _hero()
	var rig = Rig.new(self)
	rig.setup(hero)
	rig.tap_gap = gap
	rig.build = RunBuild.new()
	rig.build.begin(rig.p, rig.caster, rig.atk)
	for i in blade:
		rig.build.apply(_card(hero, "blade"))
	for id: String in cards:
		rig.build.apply(_card(hero, id))
	var d: Enemy = rig.dummy()
	rig.run(TIME)
	var dealt := float(d.health.max - d.health.current)
	var tally: Dictionary = rig.tally.duplicate()
	var fin := 0.0
	for k in tally:
		if String(k).begins_with("1번"):
			fin += float(tally[k])
	rig.teardown()
	return [dealt / TIME, fin / maxf(dealt, 1.0), tally]


func test_blade_times_wave_cards() -> void:
	var worst := 1.0e9
	for gap: float in [0.2, 0.1]:
		for cards: Array in [[], WAVE3]:
			for blade in 4:
				var r: Array = await _measure(blade, cards, gap)
				print("[yi-quick] tap_gap=%.1f wave_cards=%d blade=%d dps=%.1f finisher_share=%.2f tally=%s" % [gap, cards.size(), blade, r[0], r[1], str(r[2])])
				worst = minf(worst, float(r[0]))
	assert_float(worst).is_greater(0.0)
