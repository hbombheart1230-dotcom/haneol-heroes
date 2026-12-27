extends CardsV4Rig
## 낙뢰 0~2장: 벼락의 원은 31보다 작아졌지만, 둘레 어디에 선 대장도 31과 같은 수의 벼락을 맞는다 (메인 12-27, BoltCatch). 졸병은 당기지 않는다.

const WAS := [0.88, 0.926, 0.977, 1.032, 1.066]  ## 31의 growth_size


func _bolt_of(cards: int) -> LightningSkill:
	SkillGrowthData.mode = 1
	SkillGrowthData.top_open = true
	var rb := _build(GW, {})
	for i in cards:
		rb.apply(rb.hero.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.row == &"wide" and u.weight > 0.0 and u.mods[0].target == &"charge")[0])
	return SkillGrowthData.get_default().scaled_def(rb.hero.kit.charge) as LightningSkill


## 바닥 벼락 가운데 at의 적에 닿는 수 (radius 반경, 당기면 catch).
func _touches(s: LightningSkill, e: Enemy, radius: float, catch: bool) -> int:
	var n := 0
	for spot: Vector2 in LightningSkill.bolt_spots([] as Array[Enemy], s.max_bolts - 1, Vector2.ZERO, 440.0):
		var at := BoltCatch.onto(s, ctx, spot, radius) if catch else spot
		assert_float(at.distance_to(spot)).is_less_equal(12.0)
		if e in ctx.enemies_in_radius(at, radius):
			n += 1
	return n


func test_a_boss_is_struck_as_often_as_in_31() -> void:
	for cards in 5:
		var s := _bolt_of(cards)
		var before := s.splash_radius * float(WAS[cards]) / s.growth_size[cards]
		for kind: Array in [[BOSS, true], [SOLDIER, false]]:
			enemies.clear()
			var e := _foe(Vector2(150, 0), kind[0])
			var was := 0
			var now := 0
			var bare := 0
			for i in 300:
				e.global_position = Vector2.from_angle(i * 2.39996) * (60.0 + i)
				was += _touches(s, e, before, false)
				now += _touches(s, e, s.splash_radius, true)
				bare += _touches(s, e, s.splash_radius, false)
			var why := "넓게 %d장 %s: 31 %d, 당기기 전 %d, 지금 %d" % [cards, "대장" if kind[1] else "졸병", was, bare, now]
			print("[form-dmg] 낙뢰 바닥 벼락 ", why)
			assert_float(float(now)).override_failure_message(why).is_between((was if kind[1] else bare) * 0.99, (was if kind[1] else bare) * 1.01)
