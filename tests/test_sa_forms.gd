extends CardsV4Rig
## 사임당 풀벌레·발묵 변형 (32). 진짜로 쳐서: 쓸어버리기는 떼에서 완성보다 1.2~1.3배. 터지는 먹은 대장 하나에서 1.2~1.3배, 반대쪽은 0.7~0.85배 (메인 12-26).
## 풀벌레는 대장에게 붙어 물어서는 완성보다 세지 않다 (너프 역사): 한 놈 물기의 자리는 정예 하나, 대장 몫은 매화로 돌려받는다 (test_sa_forms_real).
## 대장은 진짜처럼 턴다 (CritterSwat·BossShake).

const CARDS := {&"tap": {&"critter_more": 3, &"critter_long": 3}, &"dash": {&"ink_dmg": 3, &"ink_long": 3}}  # 보통은 세 장씩이 가득
const FORMS := {&"tap": [&"critter_flutter", &"major_focus"], &"dash": [&"ink_spatter", &"major_cloud"]}
const ELITE := preload("res://data/enemies/elite_warrior_captain.tres")
const SECS := {&"tap": 6.0, &"dash": 6.0}


func _crowd() -> Array:
	var out := []
	for i in 10:
		out.append([Vector2.from_angle(TAU * i / 10.0 + 0.2) * (110.0 + 85.0 * (i % 2)), SOLDIER])
	return out


## 기술을 한 번 내고 모든 적이 받은 피해 (대장은 서 있어도 벌레를 턴다: CritterSwat.tick).
func _total(slot: StringName, form: StringName, foes: Array) -> int:
	enemies.clear()
	var rb := _build(SA, CARDS[slot])
	rb.apply(_card(rb.hero, form) if form != &"" else FormSides.base_of(rb.hero, slot))  # 견줌의 바탕 = 변형과 함께 얹히는 완성만
	for f: Array in foes:
		_foe(f[0], f[1])
	VfxRng.seed_for_test(3)
	FightRng.seed_run(3)
	seed(3)
	player.facing = Vector2.RIGHT
	var d := rb.hero.kit.get(slot) as SkillDef
	ctx.skill = d
	if slot == &"tap":
		assert_int((d as CritterSkill).spill).is_equal(2)  # 완성이 한 번만 붙었다
	var run := d.cast(ctx, 0.0)
	for i in ceili(SECS[slot] * 60.0):
		await get_tree().physics_frame
		CritterSwat.tick(enemies[0])
		BossShake.tick(enemies[0])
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
		for ground: String in ["떼", "정예", "대장"]:
			var foes: Array = _crowd() if ground == "떼" else one if ground == "대장" else [[Vector2(110, 0), ELITE]]
			var full := await _total(slot, &"", foes)
			for i in 2:
				var got := await _total(slot, FORMS[slot][i], foes)
				var k := float(got) / maxf(full, 1.0)
				print("[form-dmg] %s %s 완성 %d → %d (%.2f배)" % [FORMS[slot][i], ground, full, got, k])
				if slot == &"tap" and ground == "대장":  # 진짜 싸움에서 잰다. 여기서는 한 부름이 대장 체력의 몇 입 몫을 넘지 않는지만
					assert_int(got).is_less_equal(27)  # 31b 전의 완성이 한 부름에 준 만큼
					continue
				if ground == "정예" or slot == &"tap":  # 진짜 싸움에서 잰다 (test_sa_forms_real)
					continue
				if slot == &"dash" and ground == "대장":  # 진짜 싸움에서 잰다 (test_sa_forms_real)
					assert_float(k).is_less_equal(0.9 if i == 0 else 1.35)
					continue
				var own: bool = (i == 0) == (ground == "떼")
				assert_float(k).override_failure_message("%s %s %.2f" % [FORMS[slot][i], ground, k]).is_between(1.15 if own else 0.68, 1.35 if own else 0.95)  # 가만히 선 판은 움직이는 싸움보다 0.07쯤 높다 (터지는 먹 떼: 싸움 0.85, 여기 0.92, 12-26)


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
	assert_int(CritterForms.spread(tap, ctx, enemies[0])).is_equal(9)  # 물린 적 말고 모두 한 번씩 꿰인다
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


## 번지는 나비는 대장을 건너뛰고 곁의 졸병만 꿴다. 홀로 선 정예는 셋이 돌아와 문다. 화면 밖 (340 너머)은 안 간다.
func test_threads_skip_the_boss_and_stay_on_screen() -> void:
	var rb := _build(SA, {&"critter_flutter": 1})
	var boss := _foe(Vector2(100, 0), UnframedBoss.of(BOSS))
	_foe(Vector2(300, 0), SOLDIER)
	_foe(Vector2(420, 0), SOLDIER)
	var tap := rb.hero.kit.tap as CritterSkill
	ctx.skill = tap
	assert_int(CritterForms.spread(tap, ctx, boss)).is_equal(1)
	for i in 60:
		await get_tree().physics_frame
	assert_int(int(boss.get_meta(&"n"))).is_equal(0)
	assert_int(int(enemies[1].get_meta(&"n"))).is_equal(1)
	assert_int(int(enemies[2].get_meta(&"n"))).is_equal(0)


## 나비 셋이 떼를 나눠 꿴다: 하나에 다섯까지, 같은 적은 두 번 안 간다.
func test_three_threads_share_the_crowd() -> void:
	_build(SA, {})
	for f: Array in _crowd() + _crowd():
		_foe((f[0] as Vector2) * 0.9 + Vector2(0, 9), f[1])
	var chains := CritterForms.chains_of(Vector2.ZERO, enemies)
	assert_int(chains.size()).is_equal(3)
	var seen := {}
	for c: Array in chains:
		assert_int(c.size()).is_between(4, 5)
		for e: Enemy in c:
			assert_bool(seen.has(e)).is_false()
			seen[e] = true


## 대장이 물결을 떨쳐 내면 남은 입은 곁의 졸병이 받는다.
func test_shaken_wave_settles_on_the_next_foe() -> void:
	var rb := _build(SA, {&"critter_long": 2, &"major_focus": 1})
	_foe(Vector2(120, 0), BOSS)
	var near := _foe(Vector2(220, 60), SOLDIER)
	var tap := rb.hero.kit.tap as CritterSkill
	ctx.skill = tap
	CritterForms.start(tap, ctx)
	for i in 120:
		await get_tree().physics_frame
	assert_int(int(enemies[0].get_meta(&"n"))).is_equal(CritterForms.PREY)
	assert_int(int(near.get_meta(&"n"))).is_equal(CritterForms.PREY)


## 한 놈 물기는 졸병이 더 가까워도 대장을 문다. 물결이 가는 사이 대장이 사라져도 멈추지 않는다.
func test_prey_goes_for_the_strongest_and_survives_its_loss() -> void:
	var rb := _build(SA, {&"major_focus": 1})
	_foe(Vector2(50, 0), SOLDIER)
	var boss := _foe(Vector2(200, 0), UnframedBoss.of(BOSS))
	boss.set_meta(BossBreak.UNTIL, INF)  # 무너진 대장은 못 떨쳐 내 물결의 열여섯 입을 다 맞는다
	var tap := rb.hero.kit.tap as CritterSkill
	ctx.skill = tap
	CritterForms.start(tap, ctx)
	for i in 100: await get_tree().physics_frame
	assert_int(int(boss.get_meta(&"n"))).is_greater(CritterForms.PREY * 3 / 2)
	assert_float(CritterPile.held(player, boss)).is_equal(tap.prey_hold)  # 몇 입을 물든 물결에 한 번: 예전에는 여기서 문턱 (열두 입)을 넘었다
	assert_int(CritterPile.slam(ctx)).is_equal(0)  # 물결 하나만으로는 문턱에 못 닿는다
	assert_int(int(enemies[0].get_meta(&"n"))).is_equal(0)
	CritterForms.start(tap, ctx)
	enemies.erase(boss)
	boss.free()
	for i in 90:
		await get_tree().physics_frame
	assert_int(int(enemies[0].get_meta(&"n"))).is_equal(0)


## 터지는 먹은 가장 센 적에게 가장 크게, 졸병뿐이면 곁의 적과 같은 몫만.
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
	enemies.erase(boss)
	boss.free()
	near.set_meta(&"raw", 0)
	InkForms.cast(ink, ctx, Vector2(-100, 0), Vector2(100, 0))
	for i in 60:
		await get_tree().physics_frame
	assert_int(int(near.get_meta(&"raw"))).is_between(1, ceili(ink.damage * ink.burst_ratio * InkForms.BESIDE))


## 대장은 물결도 털어 낸다: 한 방을 치면 그 뒤 입은 없고, 닿은 물결은 정해진 힘을 한 번 남겨 매화가 큰 나비로 돌려준다.
func test_boss_shakes_the_wave_and_the_bites_wait_for_the_plum() -> void:
	var rb := _build(SA, {&"critter_long": 2, &"major_focus": 1})
	var boss := _foe(Vector2(120, 0), BOSS)
	var tap := rb.hero.kit.tap as CritterSkill
	ctx.skill = tap
	CritterForms.start(tap, ctx)
	for i in 120:
		await get_tree().physics_frame
	assert_int(int(boss.get_meta(&"n"))).is_equal(CritterForms.PREY)  # 둘째 입 전에 떨쳐 낸다
	assert_float(CritterPile.held(player, boss)).is_equal(tap.prey_hold)  # 입마다가 아니라 물결에 한 번 (12-28)
	CritterForms.start(tap, ctx)
	for i in 10:
		await get_tree().physics_frame
	CritterSwat.shake(boss)  # 날아오는 사이 털면 한 입도 못 문다
	for i in 110:
		await get_tree().physics_frame
	assert_int(int(boss.get_meta(&"n"))).is_equal(CritterForms.PREY)
	CritterPile.keep(player, boss, 40)
	boss.health.max = 1000  # 12% 상한에 걸리게
	assert_int(CritterPile.slam(ctx)).is_equal(roundi(CritterPile.cap_of(tap.pile, 1000, true) * tap.pile.cap_focus_k))  # 한 놈 물기는 상한이 조금 높다
	assert_float(CritterPile.held(player, boss)).is_equal(0.0)


## 혼자 남은 대장에게 번지는 나비가 세지지 않는다. 터지는 먹은 0.16초 전에 정한 자리에서 터져, 그 뒤 뛰어 피한 적은 안 맞는다.
func test_lone_boss_is_no_feast_and_the_burst_stays_put() -> void:
	var rb := _build(SA, {&"critter_flutter": 1, &"major_cloud": 1})
	var boss := _foe(Vector2(120, 0), BOSS)
	var tap := rb.hero.kit.tap as CritterSkill
	ctx.skill = tap
	assert_int(CritterForms.spread(tap, ctx, boss)).is_equal(0)
	assert_float(CritterPile.held(player, boss)).is_equal(tap.flutter_hold)  # 물지는 않고 매화 몫만 남는다
	for i in 60:
		await get_tree().physics_frame
	assert_int(int(boss.get_meta(&"raw"))).is_equal(0)
	var was := int(boss.get_meta(&"raw"))
	var ink := rb.hero.kit.dash as InkBleedSkill
	ctx.skill = ink
	InkForms.cast(ink, ctx, Vector2(-100, 0), Vector2(100, 0))
	for i in 60:
		await get_tree().physics_frame
		if i == 27:  # 터질 자리가 정해진 바로 뒤, 터지기 앞
			boss.global_position = Vector2(900, 0)
	assert_int(int(boss.get_meta(&"raw"))).is_equal(was)


## 모인 힘은 적마다 따로: 대장이 숨은 사이 정예를 물거나 다른 대장에게 남겨도 먼저 모은 힘이 산다. 매화는 그 적 몫만 비운다.
func test_stored_force_survives_another_target() -> void:
	_build(SA, {&"critter_long": 2})
	var boss := _foe(Vector2(120, 0), BOSS)
	var elite := _foe(Vector2(-120, 0), ELITE)
	CritterPile.keep(player, boss, 30.0)
	CritterPile.keep(player, elite, 1.5)
	CritterPile.keep(player, boss, 4.0)
	assert_float(CritterPile.held(player, boss)).is_equal(34.0)
	assert_float(CritterPile.held(player, elite)).is_equal(1.5)
	assert_object(CritterPile.fullest(get_tree(), player)).is_same(boss)
	assert_int(CritterPile.slam(ctx)).is_greater(0)
	assert_float(CritterPile.held(player, boss)).is_equal(0.0)
	assert_float(CritterPile.held(player, elite)).is_equal(1.5)


## 번지는 나비의 매화 몫: 못 맞히는 대장은 건너뛰고 맞힐 수 있는 대장급에게, 계급이 같으면 모으던 쪽에.
func test_thread_store_skips_a_boss_that_cannot_be_hit() -> void:
	var rb := _build(SA, {&"critter_flutter": 1})
	var gone := _foe(Vector2(120, 0), BOSS)
	var other := _foe(Vector2(-120, 0), BOSS)
	var tap := rb.hero.kit.tap as CritterSkill
	ctx.skill = tap
	gone.health.damageable = false
	CritterForms.spread(tap, ctx, gone)
	assert_float(CritterPile.held(player, gone)).is_equal(0.0)
	assert_float(CritterPile.held(player, other)).is_equal(tap.flutter_hold)
	gone.health.damageable = true
	CritterForms.spread(tap, ctx, gone)
	assert_float(CritterPile.held(player, other)).is_equal(tap.flutter_hold * 2.0)


## 범위 규칙 (메인 12-26): 영웅에게서 340 안이라도 화면 밖의 적은 고르지 않는다. 맞는 것은 그림이 닿으면 화면 밖이라도 (흩뿌린 먹, 사용자 12-27). 벌레가 멀리 가서 문 적에게서는 번지지 않고 범위 안의 적에게서 시작한다.
func test_forms_leave_foes_off_the_screen_alone() -> void:
	for row: Array in [[&"tap", &"critter_flutter"], [&"tap", &"major_focus"], [&"dash", &"ink_spatter"], [&"dash", &"major_cloud"]]:
		enemies.clear()
		var rb := _build(SA, {row[1]: 1})
		var cam := Camera2D.new()
		add_child(cam)
		cam.make_current()
		var half := get_viewport().get_visible_rect().size.x * 0.5
		cam.global_position = Vector2(half - 200.0, 0)  # 왼쪽 끝이 -200
		cam.reset_smoothing()
		await get_tree().process_frame
		await get_tree().process_frame
		var away := _foe(Vector2(-275, 119) if row[1] == &"ink_spatter" else Vector2(-290, 0), ELITE)  # 흩뿌린 먹은 획 하나(TAU × 3/7)가 지나는 자리
		assert_bool(StrongestFoe.seen(away)).is_false()
		var near := _foe(Vector2(90, 0), SOLDIER)
		var far := _foe(Vector2(600, 0), SOLDIER)
		var d := rb.hero.kit.get(row[0]) as SkillDef
		ctx.skill = d
		if d is InkBleedSkill:
			InkForms.cast(d as InkBleedSkill, ctx, Vector2(-100, 0), Vector2.ZERO)
		else:
			var second := CritterForms.start(d as CritterSkill, ctx)
			if second.is_valid():
				second.call(far)
		for i in 75:
			await get_tree().physics_frame
		assert_bool(int(away.get_meta(&"n")) > 0).override_failure_message("%s 화면 밖" % row[1]).is_equal(row[1] == &"ink_spatter")
		assert_int(int(far.get_meta(&"n"))).override_failure_message("%s 340 밖" % row[1]).is_equal(0)
		assert_int(int(near.get_meta(&"n"))).override_failure_message("%s 화면 안" % row[1]).is_greater(0)
		cam.free()
		for e: Enemy in enemies:
			e.free()
		player.free()


## 피하는 내닫기 뒤 멀리 겨눈 길 (dash_aim)에서도 흩뿌린 먹은 영웅 둘레에만 떨어진다.
func test_spatter_stays_around_the_hero_when_the_dash_aims_far() -> void:
	var rb := _build(SA, {&"ink_spatter": 1})
	var far := _foe(Vector2(480, 0), SOLDIER)
	var near := _foe(Vector2(200, 0), SOLDIER)
	var ink := rb.hero.kit.dash as InkBleedSkill
	ctx.skill = ink
	InkForms.cast(ink, ctx, Vector2.ZERO, Vector2(450, 0))
	for i in 75:
		await get_tree().physics_frame
	assert_int(int(far.get_meta(&"n"))).is_equal(0)
	assert_int(int(near.get_meta(&"n"))).is_greater(0)


## 영웅이 쓰러지면 네 변형 모두 남은 타가 없다: 내자마자 쓰러져도, 도는 가운데 (late 틀 뒤) 쓰러져도.
func test_forms_stop_when_the_hero_falls() -> void:
	for row: Array in [[&"tap", &"critter_flutter", 0], [&"tap", &"critter_flutter", 14], [&"tap", &"major_focus", 0], [&"tap", &"major_focus", 14], [&"dash", &"ink_spatter", 0], [&"dash", &"ink_spatter", 34], [&"dash", &"major_cloud", 0], [&"dash", &"major_cloud", 14]]:
		var late: int = row[2]
		enemies.clear()
		var rb := _build(SA, {row[1]: 1})
		var foe := _foe(Vector2(90, 0), ELITE)
		if late > 0:
			_foe(Vector2(170, 0), ELITE)
		var d := rb.hero.kit.get(row[0]) as SkillDef
		ctx.skill = d
		if d is InkBleedSkill:
			InkForms.cast(d as InkBleedSkill, ctx, Vector2(-100, 0), Vector2.ZERO)
		else:
			var second := CritterForms.start(d as CritterSkill, ctx)
			if second.is_valid():
				second.call(foe)
		for i in late:
			await get_tree().physics_frame
		var was: int = enemies.reduce(func(n: int, e: Enemy) -> int: return n + int(e.get_meta(&"n")), 0)
		(player.get_node("Health") as Health).current = 0
		assert_bool(player.is_dead()).is_true()
		for i in 75:
			await get_tree().physics_frame
		assert_int(enemies.reduce(func(n: int, e: Enemy) -> int: return n + int(e.get_meta(&"n")), 0)).override_failure_message("%s %d틀" % [row[1], late]).is_equal(was)
		assert_int(int(foe.get_meta(&"n"))).is_less_equal(CritterForms.PREY)
		for e: Enemy in enemies:
			e.free()
		player.free()


## 벌레가 범위 밖에서 물면 번지지 않고 기다렸다가, 범위 안에 적이 생긴 뒤의 입에 번진다. 중장병은 나비에게 물려도 움찔하지 않는다.
func test_threads_wait_for_a_foe_in_range() -> void:
	var rb := _build(SA, {&"critter_flutter": 1})
	var far := _foe(Vector2(500, 0), SOLDIER)
	var tap := rb.hero.kit.tap as CritterSkill
	ctx.skill = tap
	var w := tap.make_critter(ctx, SummonCritter.Kind.BUTTERFLY, null, 9.0, 99)
	add_child(w)
	w.set_physics_process(false)
	w.on_second = CritterForms.start(tap, ctx)
	for i in 3:
		CritterBite.bite(w, far)
	assert_bool(w.on_second.is_valid()).is_true()
	var heavy := _foe(Vector2(120, 0), preload("res://data/enemies/waegun_heavy.tres"))
	var soft := []
	heavy.health.damaged.connect(func(_e: Node, _t: HealthActionType.Enum, _a: int, _i: int, _m: float, _ap: int) -> void: soft.append(heavy.soft_hit))
	CritterBite.bite(w, far)
	assert_bool(w.on_second.is_valid()).is_false()
	w.free()
	for i in 40:
		await get_tree().physics_frame
	assert_array(soft).is_not_empty()
	assert_array(soft).not_contains([false])


## 터지는 먹: 화면 안에 모일 적이 없으면 길의 먹만 남고 따로 튀는 것은 없다.
func test_burst_without_a_foe_adds_nothing() -> void:
	var rb := _build(SA, {&"major_cloud": 1})
	var ink := rb.hero.kit.dash as InkBleedSkill
	ctx.skill = ink
	InkForms.cast(ink, ctx, Vector2.ZERO, Vector2(450, 0))
	for i in 40:
		await get_tree().physics_frame
	assert_array(get_children().filter(func(n: Node) -> bool: return n is DamageZone or n is SaInkThrowFx)).is_empty()
