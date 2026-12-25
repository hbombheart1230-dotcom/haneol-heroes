extends GdUnitTestSuite
## 사임당 2번 발묵 '거듭 번짐' (메인 12-25 30, 옛 '먹 길게' 자리): 패 한 장마다 같은 길에 먹이 한 번 더 번져 한 번 더 친다. 숨은 피해 % 없이 눈에 보이는 횟수.

const SA := preload("res://data/heroes/shin_saimdang.tres")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
var player: Player


func after_test() -> void:
	for c in get_children():
		if c is DamageZone:
			remove_child(c)
			c.free()


func _ctx() -> SkillContext:
	player = Player.new()
	player.hero = SA.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(auto_free(player))
	player.facing = Vector2.RIGHT
	var c := SkillContext.new()
	c.player = player
	c.world = self
	c.projectile_scene = PROJECTILE_SCENE
	c.hit_stop_enabled = false
	c.enemy_source = func() -> Array: return []
	return c


func test_card_adds_one_more_bloom_per_stack_up_to_three() -> void:
	var b := RunBuild.new()
	b.hero = SA.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	var d := b.hero.kit.dash as InkBleedSkill
	var u: UpgradeDef = null
	for x in b.hero.upgrade_pool.upgrades:
		if x.id == &"ink_long":
			u = x
	assert_str(u.description).contains("한 번 더 번진다")
	assert_int(u.max_stacks).is_equal(3)
	assert_int(d.rebloom).is_equal(0)
	for n in range(1, 4):
		b.apply(u)
		assert_int(d.rebloom).is_equal(n)


func test_waves_are_scheduled_only_with_the_card() -> void:
	var c := _ctx()
	var ink: InkBleedSkill = player.hero.kit.dash
	assert_int(ink.rebloom_waves(c, Vector2.ZERO, Vector2(240, 0), 2)).is_equal(0)
	ink.rebloom = 3
	assert_int(ink.rebloom_waves(c, Vector2.ZERO, Vector2(240, 0), 2)).is_equal(3)
	assert_float(ink.rebloom_share).is_less(1.0)  # 처음보다 약하게 (눈에 보이는 몫)
	assert_float(ink.rebloom_fade).is_less(1.0)
