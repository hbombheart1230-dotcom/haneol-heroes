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


## 3타는 닿았는데 마무리가 닿을 적이 없으면 (죽음·멀어짐) 자동 평타 쉼이 바로 풀린다 — 타마다 0.5초씩 쉬지 않게 (12-23 검토).
## 기억해 둔 손 탭의 쉼은 그대로, 마무리를 못 내는 때에는 처음부터 안 쉰다. 네 영웅.
func test_auto_hold_released_when_nothing_to_finish() -> void:
	for id: String in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
		await get_tree().physics_frame
		var rig = Rig.new(self)
		rig.setup(ResourceLoader.load("res://data/heroes/%s.tres" % id, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as HeroData)
		var c: SkillCaster = rig.caster
		var atk := c.auto_attack()
		c.auto_finish_on = true
		c.combo.streak = c.kit.combo_hits
		TapChain._arm(c)
		assert_float(atk._auto_hold).override_failure_message("%s 기다림" % id).is_greater(0.0)
		atk._melee_left = -1.0
		atk._release_left = -1.0
		atk._since_strike = 1.0
		c.combo.buffer(0.3)  # 손 탭을 기억한 동안은 그 쉼을 지킨다
		assert_bool(TapChain.auto_finish(c)).is_false()
		assert_float(atk._auto_hold).override_failure_message("%s 손 탭 쉼" % id).is_greater(0.0)
		c.combo.buffer(0.0)
		assert_bool(TapChain.auto_finish(c)).is_false()  # 적 없음
		assert_float(atk._auto_hold).override_failure_message("%s 안 풀림" % id).is_equal(0.0)
		c.kit = c.kit.duplicate() as SkillKit
		c.kit.tap = null  # 마무리를 못 내는 때
		TapChain._arm(c)
		assert_float(atk._auto_hold).override_failure_message("%s 못 내는데 쉼" % id).is_equal(0.0)
		rig.teardown()
