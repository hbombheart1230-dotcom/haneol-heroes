extends GdUnitTestSuite
## 해룡참 넓은 물결 더하기 + 답 물건 나눠 치기 (12-23 메인 "해룡참 완전 사기, 와키 깃발 그냥 다 쓸어버림"):
## 1. 넓게는 길이가 아니라 휘감는 폭 (30: 넉 장이어도 240도, 거리 212px 안). 2. 한 번의 베기가 답 물건을 여럿 쓸 때 겨눈 하나만 온 피해, 나머지는 35%.

const SHARE := 0.35


func _build() -> RunBuild:
	var b := RunBuild.new()
	b.hero = (load("res://data/heroes/yi_sun_sin.tres") as HeroData).duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	return b


func test_wide_opens_the_arc_not_the_reach() -> void:
	var b := _build()
	var u: UpgradeDef = null
	for x in b.hero.upgrade_pool.upgrades:
		if x.id == &"haeryong_wide":
			u = x
	SkillGrowthData.mode = 1
	for n in 4:
		b.apply(u)
		assert_float(b.hero.kit.tap.cone_deg).is_equal_approx(150.0 + 22.5 * (n + 1), 0.1)
	SkillGrowthData.mode = -1
	assert_float((SkillGrowthData.get_default().scaled_def(b.hero.kit.tap) as HaeryongSkill).fan_reach()).is_less(212.0)


func _thing(at: Vector2, tagged: bool = true) -> Node2D:
	var n: Node2D = auto_free(Node2D.new())
	n.global_position = at
	if tagged:
		AnswerSplit.tag(n)
	add_child(n)
	return n


func test_only_the_aimed_answer_thing_takes_full_damage() -> void:
	var a := _thing(Vector2(100, 0))  # 겨눈 쪽 (가운데)
	var b := _thing(Vector2(90, 60))
	var c := _thing(Vector2(90, -60))
	var m := AnswerSplit.shares([a, b, c], Vector2.ZERO, Vector2.RIGHT, SHARE)
	assert_bool(m.has(a.get_instance_id())).is_false()
	assert_float(float(m[b.get_instance_id()])).is_equal(SHARE)
	assert_float(float(m[c.get_instance_id()])).is_equal(SHARE)
	assert_int(AnswerSplit.dmg(m, a, 100)).is_equal(100)
	assert_int(AnswerSplit.dmg(m, b, 100)).is_equal(35)
	assert_int(AnswerSplit.dmg(m, b, 1)).is_equal(1)  # 최소 1


func test_single_thing_and_ordinary_enemies_untouched() -> void:
	var a := _thing(Vector2(100, 0))
	var grunt := _thing(Vector2(100, 40), false)
	assert_dict(AnswerSplit.shares([a, grunt], Vector2.ZERO, Vector2.RIGHT, SHARE)).is_empty()  # 답 물건 하나뿐
	var b := _thing(Vector2(100, -40))
	var m := AnswerSplit.shares([a, b, grunt], Vector2.ZERO, Vector2.RIGHT, SHARE)
	assert_bool(m.has(grunt.get_instance_id())).is_false()  # 졸병·몸은 그대로


func test_share_comes_from_data() -> void:
	assert_float(AnswerSplitData.get_default().share).is_equal(SHARE)


func test_banners_and_pilsal_things_are_tagged() -> void:
	var f := FileAccess.get_file_as_string("res://scripts/combat/boss_frame.gd")
	assert_str(f).contains("AnswerSplit.tag(w)")
	assert_str(FileAccess.get_file_as_string("res://scripts/combat/pilsal_answer_start.gd")).contains("AnswerSplit.tag(w)")
