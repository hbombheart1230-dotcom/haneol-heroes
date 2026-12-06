extends GdUnitTestSuite
## 사임당 1번 풀벌레: 처음엔 수명을 줄였고 (사용자 9e19cfb "나비 너무 세. 사기야"), 2026-11-26부터는 무는 횟수로 끝난다
## ("초가 아니라 타격 횟수로"). 한 번 부를 때의 피해가 횟수로 정해져 겹쳐 쌓여도 더 세지지 않는다. 마릿수 상한(max_alive)은 남겨 두되 끔.

const HERO := preload("res://data/heroes/shin_saimdang.tres")


const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const HEAVY := preload("res://data/enemies/heavy.tres")
const DT := 1.0 / 60.0


## 무는 횟수로 끝난다 (사용자 2026-11-26 "초가 아니라 타격 횟수로"): 한 마리는 bites번 물면 사라지고, 마지막 물기는 크게.
## 시간은 안전 상한만 (물 적이 없으면 lifetime 뒤 사라짐).
func test_critter_ends_after_its_bites() -> void:
	var d := HERO.kit.tap as CritterSkill
	assert_int(d.bites).is_greater(0)
	assert_bool(d.cap_lifetime).is_false()
	var e: Enemy = auto_free(ENEMY_SCENE.instantiate())
	e.data = HEAVY
	add_child(e)
	e.set_physics_process(false)
	e.health.max = 99999
	e.health.current = 99999
	e.global_position = Vector2(120, 0)
	var c := _critter(d.bites, d.lifetime, [e])
	var t := 0.0
	while t < d.lifetime and not c.is_queued_for_deletion():
		c._physics_process(DT)
		t += DT
	assert_bool(c.is_queued_for_deletion()).is_true()
	assert_int(c.hits).is_equal(d.bites)
	assert_float(t).is_less(d.lifetime)  # 횟수가 먼저 끝낸다


func test_wandering_critter_ends_at_the_safety_lifetime() -> void:
	var c := _critter(4, 1.0, [])
	for i in 70:
		if c.is_queued_for_deletion():
			break
		c._physics_process(DT)
	assert_bool(c.is_queued_for_deletion()).is_true()
	assert_int(c.hits).is_equal(0)


func test_last_bite_is_the_big_one() -> void:
	var c := _critter(3, 99.0, [])
	assert_bool(c.is_last_bite()).is_false()
	c.hits = 2
	assert_bool(c.is_last_bite()).is_true()


## 한 입 더 패 (옛 긴 숨) = 무는 횟수 +1: 늘 실제로 늘어 헛된 패가 아니고, 패 글은 "무는 횟수 지금 → 뒤".
func test_long_breath_adds_a_bite() -> void:
	var b := RunBuild.new()
	b.hero = HERO.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	var d := b.hero.kit.tap as CritterSkill
	var long_up: UpgradeDef = null
	for u in b.hero.upgrade_pool.upgrades:
		if u.id == &"critter_long":
			long_up = u
	var n := d.bites
	assert_str(long_up.title).is_equal("풀벌레 · 한 입 더")
	assert_bool(UpgradeEffect.useful(b, long_up)).is_true()
	var l := UpgradeReadout.lines(long_up, b, 1)
	assert_str(String(l[0]["label"])).is_equal("무는 횟수")
	assert_str(String(l[0]["from"])).is_equal(str(n))
	assert_str(String(l[0]["to"])).is_equal(str(n + 1))
	b.apply(long_up)
	assert_int(d.bites).is_equal(n + 1)
	assert_bool(UpgradeEffect.useful(b, long_up)).is_true()


func _critter(bites: int, life: float, foes: Array) -> SummonCritter:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = HERO
	add_child(p)
	var ctx := SkillContext.new()
	ctx.player = p
	ctx.world = self
	ctx.hit_stop_enabled = false
	ctx.enemy_source = func() -> Array: return foes
	var c: SummonCritter = auto_free(SummonCritter.new())
	c.ctx = ctx
	c.owner_node = p
	c.bites = bites
	c.lifetime = life
	add_child(c)
	return c


func _alive() -> int:
	return get_tree().get_nodes_in_group(CritterSkill.GROUP).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).size()


## 상한 스위치는 그대로 쓸 수 있다 (켜면 오래된 것부터 사라짐).
func test_max_alive_switch_still_works() -> void:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = HERO
	add_child(p)
	var caster: SkillCaster = auto_free(SkillCaster.new())
	caster.player = p
	caster.world = self
	caster.enemy_source = func() -> Array: return []
	add_child(caster)
	var d := (HERO.kit.tap as CritterSkill).duplicate() as CritterSkill
	d.count = 4
	d.extra_butterflies = 3
	d.max_alive = 2
	caster.kit = HERO.kit.duplicate() as SkillKit
	caster.kit.tap = d
	for i in 4:
		caster.cast(SkillCaster.Slot.TAP)
		await get_tree().process_frame
		assert_int(_alive()).is_less_equal(2)
	for n in get_tree().get_nodes_in_group(CritterSkill.GROUP):
		n.queue_free()


## 물 때 멈칫 (사용자 결정 2026-11-26 "나로하자" = flinch 2): 잡몹은 모든 물기에 멈칫, 정예 이상은 마리마다 마지막 큰 물기에만.
func test_flinch_elite_only_on_the_last_bite() -> void:
	var d := HERO.kit.tap as CritterSkill
	assert_int(d.flinch).is_equal(2)
	var elite := _foe("res://data/enemies/jurchen_elite.tres")
	var trash := _foe("res://data/enemies/waegun_gunner.tres")
	var boss := _foe("res://data/enemies/cc_frog.tres")
	var c := _critter(4, 99.0, [])
	c.flinch = 2
	assert_bool(c.soft_bite(elite)).is_true()
	assert_bool(c.soft_bite(boss)).is_true()
	assert_bool(c.soft_bite(trash)).is_false()
	c.hits = 3  # 마지막 큰 물기
	assert_bool(c.soft_bite(elite)).is_false()
	assert_bool(c.soft_bite(boss)).is_false()
	c.flinch = 0
	c.hits = 1
	assert_bool(c.soft_bite(boss)).is_false()


## 피해만 주는 물기: 피해·게이지는 그대로, 멈춤(freeze)은 없다.
func test_soft_hit_damages_without_freezing() -> void:
	var e := _foe("res://data/enemies/cc_mantis_captain.tres")  # 정예 (우두머리는 맞을 때 멈춤이 아예 없다)
	var hp := e.health.current
	e.soft_hit = true
	e.health.damage(10)
	e.soft_hit = false
	assert_int(e.health.current).is_less(hp)
	assert_bool(e._freeze_left > 0.0).is_false()
	e.health.damage(10)
	assert_bool(e._freeze_left > 0.0).is_true()


func _foe(path: String) -> Enemy:
	var e: Enemy = auto_free(ENEMY_SCENE.instantiate())
	e.data = load(path)
	add_child(e)
	e.set_physics_process(false)
	return e


## 우두머리·중간 우두머리만 덜 문다 (사용자 2026-12-01 '나' 안 0.5): 우두머리(is_boss)·중간 우두머리(boss_feel)는 반, 물결 정예·잡몹은 그대로.
func test_boss_tier_bites_are_scaled() -> void:
	var d := HERO.kit.tap as CritterSkill
	assert_float(d.boss_bite_scale).is_equal(1.0)  # 사용자 15판: 모든 물기 ×0.5와 겹쳐 0.25가 되던 것 → 데이터는 끔 (장치는 남김)
	var c := _critter(4, 99.0, [])
	c.damage = d.damage
	c.boss_scale = 0.5
	var boss := _foe("res://data/enemies/boss_general.tres")
	var mid := _foe("res://data/enemies/waegun_elite.tres")
	var wave_elite := _foe("res://data/enemies/cc_mantis_captain.tres")
	var trash := _foe("res://data/enemies/waegun_soldier.tres")
	assert_bool(boss.data.is_boss).is_true()
	assert_object(mid.data.boss_feel).is_not_null()
	assert_bool(wave_elite.data.is_elite and wave_elite.data.boss_feel == null).is_true()
	var sum := 0
	for i in 10:  # 남은 소수를 넘겨 평균이 정확히 반 (5 × 0.5 → 2·3 번갈아, 반올림이면 늘 3 = ×0.6)
		sum += c.bite_damage(boss)
	assert_int(sum).is_equal(roundi(10 * d.damage * 0.5))
	# 남은 소수는 그 적에게만: 우두머리를 한 번 문 뒤 중간 우두머리로 옮기면 0부터 (한 적 기준 평균이 정확히 반)
	var c2 := _critter(4, 99.0, [])
	c2.damage = d.damage
	c2.boss_scale = 0.5
	c2.bite_damage(boss)
	var on_mid := 0
	for i in 10:
		on_mid += c2.bite_damage(mid)
	assert_int(on_mid).is_equal(roundi(10 * d.damage * 0.5))
	assert_int(c.bite_damage(wave_elite)).is_equal(d.damage)
	assert_int(c.bite_damage(trash)).is_equal(d.damage)
	c.boss_scale = 1.0
	assert_int(c.bite_damage(boss)).is_equal(d.damage)


## 모든 물기 ×0.5 (사용자 2026-12-02 시험판 11 "풀벌레 딜 확 내려"): 잡몹·물결 정예·우두머리급 모두 반
## (사용자 15판 "잘못 계산해서 0.25가 들어갔다" — 우두머리급 반 × 반을 끔).
## 정수 피해라 남는 소수를 넘겨 평균이 정확히 배율.
func test_all_bites_halved() -> void:
	var d := HERO.kit.tap as CritterSkill
	assert_float(d.bite_scale).is_equal(0.5)
	var c := _critter(4, 99.0, [])
	c.damage = d.damage
	c.boss_scale = d.boss_bite_scale
	c.bite_scale = d.bite_scale
	var trash := _foe("res://data/enemies/waegun_soldier.tres")
	var sum := 0
	for i in 10:
		sum += c.bite_damage(trash)
	assert_int(sum).is_equal(roundi(10 * d.damage * 0.5))
	var boss := _foe("res://data/enemies/boss_general.tres")
	var on_boss := 0
	for i in 20:
		on_boss += c.bite_damage(boss)
	assert_int(on_boss).is_equal(roundi(20 * d.damage * 0.5))
	var trash2 := _foe("res://data/enemies/waegun_soldier.tres")
	var c3 := _critter(4, 99.0, [])
	c3.damage = d.damage
	c3.bite_scale = d.bite_scale
	var mixed := 0
	for i in 10:  # 매번 다른 잡몹을 물어도 평균이 정확히 반 (대상이 바뀌어도 남는 소수를 이어 감)
		mixed += c3.bite_damage(trash if i % 2 == 0 else trash2)
	assert_int(mixed).is_equal(roundi(10 * d.damage * 0.5))


## 데이터가 풀벌레 하나하나에 넘어간다.
func test_cast_passes_boss_scale() -> void:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = HERO
	add_child(p)
	var caster: SkillCaster = auto_free(SkillCaster.new())
	caster.player = p
	caster.world = self
	caster.enemy_source = func() -> Array: return []
	add_child(caster)
	caster.kit = HERO.kit
	var tap := HERO.kit.tap as CritterSkill
	var keep := tap.boss_bite_scale
	tap.boss_bite_scale = 0.7  # 기본값(1.0)과 다른 값으로: 넘겨주기가 빠져도 잡히게 (검토)
	caster.cast(SkillCaster.Slot.TAP)
	tap.boss_bite_scale = keep
	await get_tree().process_frame
	var found := 0
	for n in get_tree().get_nodes_in_group(CritterSkill.GROUP):
		assert_float((n as SummonCritter).boss_scale).is_equal_approx(0.7, 0.001)
		found += 1
		n.queue_free()
	assert_int(found).is_greater(0)
