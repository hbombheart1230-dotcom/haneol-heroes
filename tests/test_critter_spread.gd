extends GdUnitTestSuite
## 사임당 풀벌레 약하게 (시험판 6 "여전히 너무 강력", 사용자 2026-11-30 — 패가 의미 없어지지 않게):
##  ① 풀벌레가 서로 다른 적을 고른다 (CritterSkill.spread_targets) — 남는 적이 없으면 가장 가까운 적
##  ② '날카로운 턱'은 곱(×1.4씩)이 아니라 더하기(처음 피해의 40%씩)  ③ 마릿수 상한(max_alive)은 '한 마리 더'마다 같이 늘어난다

const HERO_PATH := "res://data/heroes/shin_saimdang.tres"
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const HEAVY := preload("res://data/enemies/heavy.tres")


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


func test_jaw_card_adds_instead_of_multiplying() -> void:
	var base := (_hero().kit.tap as CritterSkill).damage
	var three := _apply(["critter_dmg", "critter_dmg", "critter_dmg"]).kit.tap as CritterSkill
	assert_int(three.damage).is_equal(base + 3 * roundi(base * 0.4))  # ×1.4³(2.74배)가 아니라 +40%씩 (2.2배)


func test_one_more_card_raises_the_cap_too() -> void:
	var d := _hero().kit.tap as CritterSkill
	var two := _apply(["critter_more", "critter_more"]).kit.tap as CritterSkill
	assert_int(two.count).is_equal(d.count + 2)
	assert_int(two.max_alive).is_equal(d.max_alive + 4)  # 한 장마다 두 번 부른 만큼 (+1마리 × 2)
	assert_int(two.max_alive).is_greater_equal(two.count * 2)
