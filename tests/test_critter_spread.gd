extends GdUnitTestSuite
## 사임당 풀벌레 약하게 (시험판 6 "여전히 너무 강력", 사용자 2026-11-30 — 패가 의미 없어지지 않게):
##  ① 풀벌레가 서로 다른 적을 고른다 (CritterSkill.spread_targets) — 남는 적이 없으면 가장 가까운 적
##  ② '날카로운 턱'은 곱(×1.4씩)이 아니라 더하기(한 장마다 물기 피해 +2)  ③ 마릿수 상한(max_alive)은 '한 마리 더'마다 같이 늘어난다

const HERO_PATH := "res://data/heroes/shin_saimdang.tres"
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const HEAVY := preload("res://data/enemies/heavy.tres")


func before_test() -> void:
	SynergyState.active.clear()  # 앞 시험의 갈래 규칙이 남아 있으면 벌레가 한 적에 몰린다 (CritterPile)


func _hero() -> HeroData:
	return ResourceLoader.load(HERO_PATH, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as HeroData


func _foe(at: Vector2) -> Enemy:
	var e: Enemy = auto_free(ENEMY_SCENE.instantiate())
	e.data = HEAVY
	add_child(e)
	e.set_physics_process(false)
	e.global_position = at
	return e


func _critters(n: int, foes: Array, owner: Node2D) -> Array:
	var ctx := SkillContext.new()
	ctx.world = self
	ctx.enemy_source = func() -> Array: return foes
	var out: Array = []
	for i in n:
		var c: SummonCritter = auto_free(SummonCritter.new())
		c.ctx = ctx
		c.owner_node = owner
		c.spread = true
		c.add_to_group(CritterSkill.GROUP)
		add_child(c)
		c.set_physics_process(false)
		c.global_position = Vector2(0, 0)
		out.append(c)
	return out


func test_saimdang_turns_on_spread_and_a_cap() -> void:
	var d := _hero().kit.tap as CritterSkill
	assert_bool(d.spread_targets).is_true()
	assert_int(d.max_alive).is_greater_equal(d.count * 2)  # 두 번 부른 만큼은 남는다


func test_two_critters_pick_two_different_foes() -> void:
	var owner: Node2D = auto_free(Node2D.new())
	add_child(owner)
	var a := _foe(Vector2(100, 0))
	var b := _foe(Vector2(160, 0))
	var cs := _critters(2, [a, b], owner)
	var t0: Enemy = (cs[0] as SummonCritter).pick_target()
	var t1: Enemy = (cs[1] as SummonCritter).pick_target()
	assert_object(t0).is_not_null()
	assert_object(t1).is_not_null()
	assert_object(t0).is_not_same(t1)


func test_single_foe_is_shared_when_nothing_else() -> void:
	var owner: Node2D = auto_free(Node2D.new())
	add_child(owner)
	var a := _foe(Vector2(100, 0))
	var cs := _critters(2, [a], owner)
	assert_object((cs[0] as SummonCritter).pick_target()).is_same(a)
	assert_object((cs[1] as SummonCritter).pick_target()).is_same(a)


func _apply(ids: Array) -> HeroData:
	var b := RunBuild.new()
	b.hero = _hero().duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	for id in ids:
		for u in b.hero.upgrade_pool.upgrades:
			if u.id == StringName(id):
				b.apply(u)
	return b.hero


## 오래 사는 벌레 (옛 "날카로운 턱 물기 피해 +2", 숨은 % 대신 보이는 머묾, 2026-12-01): 겹칠 때마다 +1.5초, 피해는 그대로.
func test_long_life_card_adds_seconds_not_damage() -> void:
	var d := _hero().kit.tap as CritterSkill
	var three := _apply(["critter_dmg", "critter_dmg", "critter_dmg"]).kit.tap as CritterSkill
	var one := _apply(["critter_dmg"]).kit.tap as CritterSkill
	assert_float(one.lifetime).is_equal_approx(d.lifetime + 1.5, 0.001)
	assert_float(three.lifetime).is_equal_approx(d.lifetime + 4.5, 0.001)
	assert_int(three.damage).is_equal(d.damage)  # 무는 힘은 그대로 (보이지 않는 % 금지); 대신 마지막 한 입에 톡 터짐 (메인 12-23)
	assert_float(three.pop_ratio).is_equal_approx(7.2, 0.001)


func test_one_more_card_raises_the_cap_too() -> void:
	var d := _hero().kit.tap as CritterSkill
	var two := _apply(["critter_more", "critter_more"]).kit.tap as CritterSkill
	assert_int(two.count).is_equal(d.count + 2)
	assert_int(two.max_alive).is_equal(d.max_alive + 4)  # 한 장마다 두 번 부른 만큼 (+1마리 × 2)
	assert_int(two.max_alive).is_greater_equal(two.count * 2)


## 같은 프레임에 셋이 다시 골라도 셋 다 다른 적 (Codex 5244f549).
func test_three_critters_same_frame_pick_three_foes() -> void:
	var owner: Node2D = auto_free(Node2D.new())
	add_child(owner)
	var foes := [_foe(Vector2(100, 0)), _foe(Vector2(140, 0)), _foe(Vector2(180, 0))]
	var cs := _critters(3, foes, owner)
	var got := {}
	for c: SummonCritter in cs:
		got[c.pick_target()] = true
	assert_int(got.size()).is_equal(3)


## 맡은 적이 쓰러지면 다시 고를 때 다른 풀벌레가 맡지 않은 적으로 (쓰러진 적의 몫은 막지 않는다).
func test_repick_after_target_dies() -> void:
	var owner: Node2D = auto_free(Node2D.new())
	add_child(owner)
	var a := _foe(Vector2(100, 0))
	var b := _foe(Vector2(140, 0))
	var c := _foe(Vector2(300, 0))
	var cs := _critters(2, [a, b, c], owner)
	var c0 := cs[0] as SummonCritter
	var c1 := cs[1] as SummonCritter
	assert_object(c0.pick_target()).is_same(a)
	assert_object(c1.pick_target()).is_same(b)
	a.health.current = 0
	assert_bool(a.health.is_alive()).is_false()
	assert_object(c0.pick_target()).is_same(c)  # b는 c1 몫
	assert_object(c1.pick_target()).is_same(b)


## 실제 부르기에서: '한 마리 더' 둘 + '화접도' 패를 고른 사임당은 한 번 부를 때 다 나오고 (상한에 안 막힘),
## 거듭 불러도 한꺼번에 남는 수는 상한까지.
func test_cards_raise_the_cap_in_real_casts() -> void:
	var b := RunBuild.new()
	b.hero = _hero().duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	for pool in [b.hero.upgrade_pool, b.hero.major_pool]:
		for u in pool.upgrades:
			if u.id in [&"critter_more", &"major_butterflies"]:
				b.apply(u)
				if u.id == &"critter_more":
					b.apply(u)
	var d := b.hero.kit.tap as CritterSkill
	var n := d.count + d.extra_butterflies
	assert_int(n).is_equal(4)  # 화접도는 부를 때가 아니라 둘째 입에 번진다 (12-25)
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = b.hero
	add_child(p)
	p.set_physics_process(false)
	var ctx := SkillContext.new()
	ctx.player = p
	ctx.world = self
	ctx.enemy_source = func() -> Array: return []
	ctx.skill = d
	d.cast(ctx, 0.0)
	assert_int(_alive()).is_equal(n)  # 상한(4 + 2 + 2 + 6 = 14)에 안 막힘
	for i in 3:
		d.cast(ctx, 0.0)
		await get_tree().process_frame
		assert_int(_alive()).is_less_equal(d.max_alive)
	for c in get_tree().get_nodes_in_group(CritterSkill.GROUP):
		c.free()


func _alive() -> int:
	return get_tree().get_nodes_in_group(CritterSkill.GROUP).filter(func(x: Node) -> bool: return not x.is_queued_for_deletion()).size()


## '빠른 붓' (사용자 2026-11-30 안 나 + 가): 부르는 간격(연타 규칙)이 아니라 풀벌레가 20% 빨리 날고 자주 물며 한 번 더 문다.
func test_quick_card_speeds_critters_not_cooldown() -> void:
	var d := _hero().kit.tap as CritterSkill
	var q := _apply(["critter_quick"]).kit.tap as CritterSkill
	assert_float(q.cooldown).is_equal(d.cooldown)
	assert_float(q.hit_interval).is_equal_approx(d.hit_interval / 1.2, 0.000001)
	assert_float(q.speed).is_equal_approx(d.speed * 1.2, 0.001)
	assert_int(q.bites).is_equal(d.bites + 1)  # 빨리 무니 한 번 더 (사용자 2026-11-30 "모자라면 물기 1번 더")


## 화접도(12-24): 부를 때 수는 그대로, 갈라진 나비는 무는 횟수 패 보너스를 받지 않는다 (사용자 2026-11-30 '다'의 규칙 그대로). 빠른 붓은 최대 2장.
func test_hwajeopdo_butterflies_keep_base_bites_and_quick_caps_at_two() -> void:
	var b := RunBuild.new()
	b.hero = _hero().duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	for pool in [b.hero.upgrade_pool, b.hero.major_pool]:
		for u in pool.upgrades:
			if u.id == &"critter_long" or u.id == &"major_butterflies":
				b.apply(u)
			if u.id == &"critter_quick":
				assert_int(u.max_stacks).is_equal(2)
	var d := b.hero.kit.tap as CritterSkill
	assert_int(d.spill_bites).is_equal(3)
	assert_int(d.full_spill_bites).is_equal(5)  # 완성만 (갈라진 나비 수가 열다섯에서 둘로 준 몫)
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = b.hero
	add_child(p)
	p.set_physics_process(false)
	var ctx := SkillContext.new()
	ctx.player = p
	ctx.world = self
	ctx.enemy_source = func() -> Array: return []
	ctx.skill = d
	d.cast(ctx, 0.0)
	var bites: Array = []
	for c in get_tree().get_nodes_in_group(CritterSkill.GROUP):
		bites.append((c as SummonCritter).bites)
		c.free()
	bites.sort()
	assert_array(bites).is_equal([4, d.bites - 2, d.bites - 2])  # 부른 둘은 기본 입, 패 보너스 두 입씩은 작은 나비 하나가 모아 문다 (31). 갈라지는 나비는 두 입째에


## 빠른 붓 두 장 + 한 마리 더 (Codex 7743e2a1): 실제로 부른 풀벌레마다 간격 /1.2², 빠르기 ×1.2², 무는 횟수 +2.
## 간격 바닥: 두 장(최대)이면 처음의 약 0.69배 — 0.3초 밑으로 내려가지 않는다.
func test_two_quick_cards_on_real_critters() -> void:
	var base := _hero().kit.tap as CritterSkill
	var b := RunBuild.new()
	b.hero = _hero().duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	for u in b.hero.upgrade_pool.upgrades:
		if u.id == &"critter_quick":
			b.apply(u)
			b.apply(u)
		if u.id == &"critter_more":
			b.apply(u)
	var d := b.hero.kit.tap as CritterSkill
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = b.hero
	add_child(p)
	p.set_physics_process(false)
	var ctx := SkillContext.new()
	ctx.player = p
	ctx.world = self
	ctx.enemy_source = func() -> Array: return []
	ctx.skill = d
	d.cast(ctx, 0.0)
	var cs := get_tree().get_nodes_in_group(CritterSkill.GROUP)
	assert_int(cs.size()).is_equal(base.count + 1)
	for n in cs:
		var c := n as SummonCritter
		assert_float(c.hit_interval).is_equal_approx(base.hit_interval / 1.44, 0.000001)
		assert_float(c.hit_interval).is_greater(0.3)
		assert_float(c.speed).is_equal_approx(base.speed * 1.44, 0.001)
		assert_int(c.bites).is_equal(base.bites + 2)
		c.free()


## 번지는 나비 (쓸어버리기, 32): 부른 벌레는 대장이 더 가까워도 졸병부터 고른다. 졸병이 쓰러지고 나면 대장에게 간다.
func test_flutter_worms_take_soldiers_before_the_boss() -> void:
	var b := RunBuild.new()
	b.hero = _hero().duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	for u in b.hero.upgrade_pool.upgrades + b.hero.major_pool.upgrades:
		if u.id in [&"critter_more", &"critter_long", &"critter_flutter"]:
			for i in mini(3, u.max_stacks):
				b.apply(u)
	var d := b.hero.kit.tap as CritterSkill
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = b.hero
	add_child(p)
	p.set_physics_process(false)
	assert_object(CritterPile.rule(p)).is_not_null()  # 모으기가 켜진 판 (센 적부터 고르던 까닭)
	var boss := _foe(Vector2(90, 0))
	boss.data = preload("res://data/enemies/boss_general.tres")
	var troop := _foe(Vector2(200, 0))
	troop.data = preload("res://data/enemies/waegun_soldier.tres")
	var ctx := SkillContext.new()
	ctx.player = p
	ctx.world = self
	ctx.enemy_source = func() -> Array: return [boss, troop]
	ctx.skill = d
	d.cast(ctx, 0.0)
	var worms := get_tree().get_nodes_in_group(CritterSkill.GROUP)
	assert_int(worms.size()).is_equal(CritterForms.THREADS)
	for c: SummonCritter in worms:
		c.set_physics_process(false)
		assert_object(c.pick_target()).is_same(troop)
	var cam: Camera2D = auto_free(Camera2D.new())  # 화면 오른쪽 끝이 140: 대장만 보인다
	add_child(cam)
	cam.make_current()
	cam.global_position = Vector2(140.0 - get_viewport().get_visible_rect().size.x * 0.5, 0)
	cam.reset_smoothing()
	await get_tree().process_frame
	await get_tree().process_frame
	for c: SummonCritter in worms:
		assert_object(c.pick_target()).is_same(boss)  # 화면 밖 졸병을 쫓아 나가지 않는다
	cam.enabled = false
	await get_tree().process_frame
	for c: SummonCritter in worms:
		assert_object(c.pick_target()).is_same(troop)
	troop.health.current = 0
	for c: SummonCritter in worms:
		assert_object(c.pick_target()).is_same(boss)
		c.free()
