extends GdUnitTestSuite
## 순신 2번 파도격 '연파' (12-25 메인 30): 한 번 더 + 지나간 길이 곧 한 번 더 울린다 (옛 '긴 물길'의 되울림을 '많이' 쪽으로, 숨은 피해 % 없이).

const YI := preload("res://data/heroes/yi_sun_sin.tres")


func _card() -> UpgradeDef:
	for u in YI.upgrade_pool.upgrades:
		if u.id == &"pado_more":
			return u
	return null


func test_each_stack_adds_a_hit_and_an_echo() -> void:
	var b := RunBuild.new()
	b.hero = YI.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	var d := b.hero.kit.dash as PadoSkill
	var hits := d.hit_count
	var e0 := d.echo_ratio
	var u: UpgradeDef = null
	for x in b.hero.upgrade_pool.upgrades:
		if x.id == &"pado_more":
			u = x
	for n in range(1, 4):
		b.apply(u)
		assert_int(d.hit_count).is_equal(hits + n)
		assert_float(d.echo_ratio).is_equal_approx(e0 + 0.25 * n, 0.001)


func test_card_text_shows_the_echo() -> void:
	assert_str(_card().description).contains("한 번 더 울린다")
	assert_int(_card().max_stacks).is_equal(3)
