extends CardsV4Rig
## 사임당 풀벌레·발묵 변형 (32). 진짜로 쳐서: 쓸어버리기는 떼에서, 몰아치기는 대장 하나에서 완성보다 1.2~1.3배, 반대쪽 자리는 0.7~0.85배 (메인 12-26).

const CARDS := {&"tap": {&"critter_more": 3, &"critter_long": 3, &"major_butterflies": 1}, &"dash": {&"ink_dmg": 3, &"ink_long": 3, &"ink_splash": 1}}
const FORMS := {&"tap": [&"critter_flutter", &"major_focus"], &"dash": [&"ink_spatter", &"major_cloud"]}
const SECS := {&"tap": 6.0, &"dash": 6.0}


func _crowd() -> Array:
	var out := []
	for i in 10:
		out.append([Vector2.from_angle(TAU * i / 10.0 + 0.2) * (110.0 + 85.0 * (i % 2)), SOLDIER])
	return out


## 기술을 한 번 내고 모든 적이 받은 피해 (대장은 서 있어도 벌레를 턴다: CritterSwat.tick).
func _total(slot: StringName, form: StringName, foes: Array) -> int:
	enemies.clear()
	var cards: Dictionary = CARDS[slot].duplicate()
	if form != &"":
		cards[form] = 1
	var rb := _build(SA, cards)
	for f: Array in foes:
		_foe(f[0], f[1])
	VfxRng.seed_for_test(3)
	FightRng.seed_run(3)
	seed(3)
	player.facing = Vector2.RIGHT
	var d := rb.hero.kit.get(slot) as SkillDef
	ctx.skill = d
	var run := d.cast(ctx, 0.0)
	for i in ceili(SECS[slot] * 60.0):
		await get_tree().physics_frame
		CritterSwat.tick(enemies[0])
		if run and not run.finished:
			run.tick(1.0 / 60.0)
	VfxRng.reset()
	var sum := 0
	for e: Enemy in enemies:
		sum += int(e.get_meta(&"raw"))
		e.free()
	for n in get_tree().get_nodes_in_group(CritterSkill.GROUP):
		n.free()
	for c in get_children():
		if c is DamageZone:
			c.free()
	player.free()
	return sum


func test_each_side_wins_its_own_ground() -> void:
	SkillGrowthData.mode = 0
	var one := [[Vector2(110, 0), UnframedBoss.of(BOSS)]]
	for slot: StringName in CARDS:
		for ground: String in ["떼", "대장"]:
			var foes: Array = _crowd() if ground == "떼" else one
			var full := await _total(slot, &"", foes)
			for i in 2:
				var got := await _total(slot, FORMS[slot][i], foes)
				var k := float(got) / maxf(full, 1.0)
				print("[form-dmg] %s %s 완성 %d → %d (%.2f배)" % [FORMS[slot][i], ground, full, got, k])
				var own: bool = (i == 0) == (ground == "떼")
				assert_float(k).override_failure_message("%s %s %.2f" % [FORMS[slot][i], ground, k]).is_between(1.15 if own else 0.68, 1.35 if own else 0.9)


## 흩뿌린 먹: 획이 사방 고르게, 화면 끝 340 안.
func test_spatter_reaches_every_side_inside_the_screen() -> void:
	var drops := InkForms.drops_of(Vector2.ZERO, 0.4)
	var far := []
	for d: Array in drops:
		var end: Vector2 = d[1]
		assert_float(end.length() + InkForms.HALF).is_less_equal(EDGE + 5.0)
		if end.length() > 250.0:
			far.append(end.angle())
	far.sort()
	assert_int(far.size()).is_equal(InkForms.ARMS)
	for i in far.size():
		assert_float(fposmod(far[(i + 1) % far.size()] - far[i], TAU)).is_less(TAU / InkForms.ARMS + 0.5)


## 변형이 켜지면 완성의 갈라지는 나비·먹 방울 대신 나온다. 번지는 나비는 한 번 부를 때 한 번만.
func test_forms_replace_the_finish() -> void:
	var rb := _build(SA, {&"major_butterflies": 1, &"critter_flutter": 1, &"ink_splash": 1, &"ink_spatter": 1})
	for f: Array in _crowd():
		_foe(f[0], f[1])
	var tap := rb.hero.kit.tap as CritterSkill
	ctx.skill = tap
	assert_bool(CritterForms.on(tap)).is_true()
	assert_int(CritterForms.spread(tap, ctx, enemies[0])).is_between(4, 8)
	tap.cast(ctx, 0.0)
	var spilled := 0
	for i in 150:
		await get_tree().physics_frame
		spilled = maxi(spilled, get_tree().get_nodes_in_group(CritterSkill.GROUP).filter(func(n: Node) -> bool: return (n as SummonCritter).spilled).size())
	assert_int(spilled).is_equal(0)
	enemies.clear()
	var ink := rb.hero.kit.dash as InkBleedSkill
	ctx.skill = ink
	var before := get_children().filter(func(n: Node) -> bool: return n is DamageZone).size()
	ink.cast(ctx, 0.0)
	var path := get_children().filter(func(n: Node) -> bool: return n is DamageZone).size()
	for i in 40:
		await get_tree().physics_frame
	assert_int(path).is_greater(before)
	assert_int(get_children().filter(func(n: Node) -> bool: return n is DamageZone).size()).is_equal(path)  # 먹 방울 웅덩이가 따로 안 생긴다


## 대장 곁에 졸병 하나뿐이어도 나비 넷이 다 문다 (모자란 만큼 대장에게 되돌아옴).
func test_butterflies_come_back_when_few_are_near() -> void:
	var rb := _build(SA, {&"critter_flutter": 1})
	var boss := _foe(Vector2(100, 0), UnframedBoss.of(BOSS))
	_foe(Vector2(300, 0), SOLDIER)
	ctx.skill = rb.hero.kit.tap
	assert_int(CritterForms.spread(rb.hero.kit.tap as CritterSkill, ctx, boss)).is_equal(CritterForms.BACK)
	for i in 60:
		await get_tree().physics_frame
	assert_int(int(boss.get_meta(&"n"))).is_equal(CritterForms.BACK - 1)
	assert_int(int(enemies[1].get_meta(&"n"))).is_equal(1)


## 한 놈 물기는 졸병이 더 가까워도 대장을 문다. 물결이 가는 사이 대장이 사라져도 멈추지 않는다.
func test_prey_goes_for_the_strongest_and_survives_its_loss() -> void:
	var rb := _build(SA, {&"major_focus": 1})
	_foe(Vector2(50, 0), SOLDIER)
	var boss := _foe(Vector2(200, 0), UnframedBoss.of(BOSS))
	var tap := rb.hero.kit.tap as CritterSkill
	ctx.skill = tap
	CritterForms.start(tap, ctx)
	for i in 60:
		await get_tree().physics_frame
	assert_int(int(boss.get_meta(&"n"))).is_greater_equal(CritterForms.PREY)
	assert_int(int(enemies[0].get_meta(&"n"))).is_equal(0)
	CritterForms.start(tap, ctx)
	enemies.erase(boss)
	boss.free()
	for i in 90:
		await get_tree().physics_frame
	assert_int(int(enemies[0].get_meta(&"n"))).is_equal(0)


## 터지는 먹은 가장 센 적에게 가장 크게.
func test_burst_hits_the_strongest_hardest() -> void:
	var rb := _build(SA, {&"major_cloud": 1})
	var boss := _foe(Vector2(90, 0), UnframedBoss.of(BOSS))
	var near := _foe(Vector2(150, 0), SOLDIER)
	var ink := rb.hero.kit.dash as InkBleedSkill
	ctx.skill = ink
	InkForms.cast(ink, ctx, Vector2(-100, 0), Vector2(100, 0))
	for i in 60:
		await get_tree().physics_frame
	assert_int(int(boss.get_meta(&"raw"))).is_equal(roundi(ink.damage * ink.burst_ratio))
	assert_int(int(near.get_meta(&"raw"))).is_less(int(boss.get_meta(&"raw")))
