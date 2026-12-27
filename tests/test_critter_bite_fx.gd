extends GdUnitTestSuite
## 풀벌레가 문 자리의 그림 (31): 패로 늘어난 입이 조각을 다 찍지 않는다. 그림만 — 속성 사건은 그대로 난다.

const HERO := preload("res://data/heroes/shin_saimdang.tres")


func _critter(perch: float, bites: int = 4) -> SummonCritter:
	var c: SummonCritter = auto_free(SummonCritter.new())
	c.perch = perch
	c.bites = bites
	return c


func test_bare_worms_mark_every_bite_as_before() -> void:
	var c := _critter(0.0)
	for h in range(1, 5):
		c.hits = h
		assert_bool(CritterBiteFx.crumbs(c)).is_true()


func test_worms_with_cards_mark_only_the_first_and_last_bite() -> void:
	var c := _critter(36.0)
	var marks: Array[int] = []
	for h in range(1, 5):
		c.hits = h
		if CritterBiteFx.crumbs(c):
			marks.append(h)
	assert_array(marks).is_equal([1, 4])


func test_little_and_split_butterflies_leave_no_crumbs() -> void:
	var c := _critter(36.0)
	c.hits = 1
	c.little = true
	assert_bool(CritterBiteFx.crumbs(c)).is_false()
	c.little = false
	c.spilled = true
	assert_bool(CritterBiteFx.crumbs(c)).is_false()


## 조각을 안 찍는 입도 무대 장치는 그대로 건드리고, 기술의 그림 켜짐은 되돌아온다.
func test_quiet_bite_still_tells_the_stage() -> void:
	var s := HERO.kit.tap.duplicate() as CritterSkill
	var ctx := SkillContext.new()
	ctx.skill = s
	var c := _critter(36.0)
	c.ctx = ctx
	c.little = true
	add_child(c)
	var e: Enemy = auto_free(preload("res://scenes/enemy.tscn").instantiate())
	e.data = preload("res://data/enemies/heavy.tres")
	add_child(e)
	var told := [0]
	var hear := func(_el: StringName, _at: Vector2, _r: float) -> void: told[0] += 1
	ElementEvents.listen(hear)
	CritterBiteFx.play(c, e)
	ElementEvents.unlisten(hear)
	assert_int(told[0]).is_equal(1)
	assert_bool(s.impact_art).is_true()


## 번지는 나비의 무는 획: 닿기 전에 쓰러진 적의 것은 거두고, 움직인 적에게는 그 몸에, 이 한 입에 쓰러진 적에게는 남는다.
func test_thread_strokes_follow_the_living_foe() -> void:
	var foes: Array[Enemy] = []
	for i in 3:
		var e: Enemy = auto_free(preload("res://scenes/enemy.tscn").instantiate())
		e.data = preload("res://data/enemies/heavy.tres")
		add_child(e)
		e.set_physics_process(false)
		e.global_position = Vector2(100 * (i + 1), 0)
		foes.append(e)
	var fx: SaThreadFx = auto_free(SaThreadFx.new())
	var way := PackedVector2Array([Vector2.ZERO, Vector2(100, 0), Vector2(200, 0), Vector2(300, 0)])
	fx.threads.append(SaThreadFx._curve(way, Vector2.ZERO))
	fx.knots.append(way)
	for k in 3:
		fx.bites.append({"i": 0, "k": k + 1, "foe": weakref(foes[k]), "at": way[k + 1], "live": true, "done": false})
	fx._t = SaThreadFx.LEG * 0.5
	fx._follow()
	foes[0].health.kill()
	fx._t = SaThreadFx.LEG  # 첫 적은 닿은 틀에 쓰러졌다 (이 한 입): 획이 남는다
	fx._follow()
	foes[1].health.kill()  # 둘째는 닿기 전에 쓰러졌다: 거둔다
	foes[2].global_position = Vector2(300, 80)
	fx._t = SaThreadFx.LEG * 1.5
	fx._follow()
	fx._t = SaThreadFx.LEG * 3.0
	fx._follow()
	assert_array(fx.bites.map(func(m: Dictionary) -> bool: return m["live"])).is_equal([true, false, true])
	assert_array(fx.bites.map(func(m: Dictionary) -> bool: return m["done"])).is_equal([true, true, true])
	assert_vector(fx.bites[2]["at"]).is_equal(Vector2(300, 80))
	foes[2].global_position = Vector2(500, 0)  # 물고 난 뒤에는 그 자리에 남는다
	fx._follow()
	assert_vector(fx.bites[2]["at"]).is_equal(Vector2(300, 80))


## 먹에서 난 나비: 대장이 치는 예고 동안에는 그 몸 위의 획이 절반으로 옅다. 끝나면 돌아오고, 졸병의 획은 그대로.
func test_the_graze_on_a_boss_dims_while_it_winds_up() -> void:
	var e: Enemy = auto_free(preload("res://scenes/enemy.tscn").instantiate())
	e.data = preload("res://data/enemies/boss_general.tres")
	add_child(e)
	e.set_physics_process(false)
	assert_bool(InkButterflyFx._telling(e)).is_false()
	e.attack.state = EnemyAttack.State.WINDUP
	assert_bool(InkButterflyFx._telling(e)).is_true()
	assert_float(InkButterflyFx.dim_step(1.0, weakref(e), 1.0)).is_equal(InkButterflyFx.TELL)
	e.attack.state = EnemyAttack.State.READY
	assert_float(InkButterflyFx.dim_step(InkButterflyFx.TELL, weakref(e), 1.0)).is_equal(1.0)
	assert_float(InkButterflyFx.dim_step(1.0, null, 1.0)).is_equal(1.0)
