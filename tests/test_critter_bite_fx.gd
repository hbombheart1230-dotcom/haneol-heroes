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
