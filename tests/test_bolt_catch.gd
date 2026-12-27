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


## 숨은 정예가 원 안에 있어도 곁의 대장을 향한 당김은 그대로다 (숨은 적은 후보가 아니다).
func test_a_hidden_foe_does_not_stop_the_pull() -> void:
	var s := _bolt_of(2)
	var boss := _foe(Vector2.ZERO, BOSS)
	boss.global_position = Vector2(s.splash_radius + SkillContext.edge_of(boss) + 5.0, 0)
	var want := BoltCatch.onto(s, ctx, Vector2.ZERO, s.splash_radius)
	assert_float(want.x).is_greater(4.0)
	var elite: EnemyData = SOLDIER.duplicate()
	elite.is_elite = true
	var hid := _foe(Vector2(0, 10), elite)
	assert_vector(BoltCatch.onto(s, ctx, Vector2.ZERO, s.splash_radius)).is_equal(Vector2.ZERO)  # 보이면 이미 맞는 적
	var leap := EnemyLeap.new()
	leap.name = String(EnemyLeap.NODE)
	leap.enemy = hid
	hid.add_child(leap)
	leap.set_process(false)
	leap.set_physics_process(false)
	assert_bool(EnemyLeap.is_hidden(hid)).is_true()
	assert_vector(BoltCatch.onto(s, ctx, Vector2.ZERO, s.splash_radius)).is_equal(want)


## 진짜로 쓴 낙뢰: 바닥 벼락이 비껴가던 자리의 대장이 31의 크기로 쓴 것과 같은 수를 맞는다 (당김을 빼면 줄어든다).
func test_a_real_cast_lands_the_pulled_bolts() -> void:
	var s := _bolt_of(2)
	var old := s.duplicate() as LightningSkill
	old.splash_radius *= float(WAS[2]) / s.growth_size[2]
	old.boss_catch = PackedFloat32Array()
	var bare := s.duplicate() as LightningSkill
	bare.boss_catch = PackedFloat32Array()
	var got := []
	for sk: LightningSkill in [old, s, bare]:
		var n := 0
		for i in 12:
			enemies.clear()
			var e := _foe(Vector2.from_angle(i * 2.39996) * (110.0 + 18.0 * i), BOSS)
			ctx.skill = sk
			sk.cast(ctx, 1.0)
			for f in 150:
				await get_tree().physics_frame
			n += int(e.get_meta(&"n"))
		got.append(n)
	print("[form-dmg] 진짜 낙뢰 대장이 맞은 수 31 크기 %d, 지금 %d, 당김 없이 %d" % got)
	assert_int(got[1]).is_between(got[0] - 3, got[0] + 3)  # 벼락 하나 = 지지직 셋
	assert_int(got[2]).is_less(got[1] - 3)
