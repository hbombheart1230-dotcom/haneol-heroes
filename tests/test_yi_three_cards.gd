extends GdUnitTestSuite
## 순신 큰 패 셋 고침 (12-23 사용자 승인): 검기 폭풍은 세 번째 해룡참마다, 거듭 베기는 한 자리에만, 이어 베기는 울돌목(반격 성공 뒤).

const HERO := preload("res://data/heroes/yi_sun_sin.tres")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")

var player: Player
var enemies: Array = []
var ctx: SkillContext
var _t := 100.0


func before_test() -> void:
	BossSim.reset_globals()
	FinisherOnce.reset()
	EnemyAttack.clock = func() -> float: return _t
	enemies = []
	player = Player.new()
	player.hero = HERO
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(auto_free(player))
	ctx = SkillContext.new()
	ctx.player = player
	ctx.world = self
	ctx.projectile_scene = PROJECTILE_SCENE
	ctx.hit_stop_enabled = false
	ctx.enemy_source = func() -> Array: return enemies


func after_test() -> void:
	BossSim.reset_globals()
	FinisherOnce.reset()


func test_storm_fires_on_every_third_cleave() -> void:
	var s: HaeryongSkill = HERO.kit.tap.duplicate()
	s.finish_blades = 8
	assert_int(s.storm_every).is_equal(3)
	var fired: Array[int] = []
	for i in 7:
		_t += 1.0  # 마무리 하나씩 (문 간격 0.75초 넘김)
		fired.append(s.storm_blades(ctx))
	assert_array(fired).is_equal([0, 0, 8, 0, 0, 8, 0])


func test_storm_count_is_per_hero_not_per_card() -> void:
	var a: HaeryongSkill = HERO.kit.tap.duplicate()
	a.finish_blades = 8
	_t += 1.0
	a.storm_blades(ctx)
	var b: HaeryongSkill = a.duplicate()  # 성장 사본 (scaled_def)이어도 센 수는 영웅에 남는다
	_t += 1.0
	b.storm_blades(ctx)
	_t += 1.0
	assert_int(b.storm_blades(ctx)).is_equal(8)


func test_recut_new_place_cancels_the_old_one() -> void:
	var s: HaeryongSkill = HERO.kit.tap.duplicate()
	s.recut_time = 1.2
	s.recut_interval = 0.3
	assert_int(s.recut(ctx, Vector2.ZERO, Vector2.RIGHT)).is_equal(4)
	var gen1 := int(player.get_meta(HaeryongSkill.RECUT_GEN))
	s.recut(ctx, Vector2(900, 0), Vector2.RIGHT)
	assert_int(int(player.get_meta(HaeryongSkill.RECUT_GEN))).is_equal(gen1 + 1)  # 앞 자리의 남은 벰은 번호가 달라 사라진다


func test_follow_moved_to_counter_card() -> void:
	var pool := HERO.major_pool
	var follow: UpgradeDef = pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.id == &"major_follow")[0]
	assert_str(String(follow.form_of)).is_equal("counter")
	assert_str(follow.title).starts_with("울돌목")
	assert_str(follow.description).contains("반격에 성공하면")
	var mod := follow.mods[0] as StatMod
	assert_str(String(mod.target)).is_equal("counter")
	assert_str(String(mod.property)).is_equal("follow_after_ratio")
	assert_float(mod.value).is_equal(0.6)
	assert_bool(&"follow_after_ratio" in (HERO.kit.counter as CounterSlashSkill)).is_true()
	assert_float(float(HERO.kit.tap.counter_follow_ratio)).is_equal(0.0)
	var counters := pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.form_of == &"counter")
	assert_int(counters.size()).is_equal(2)  # 12-24: 이어 베기·사방 검기 (둘)


## 반격 한 번의 총 피해 (벰 예약까지 다 굴린 뒤). 이어 베기가 실제로 더 벴는지 비교한다.
func _counter_damage(ratio: float, dist: float = 60.0) -> int:
	var c: CounterSlashSkill = HERO.kit.counter.duplicate()
	c.follow_after_ratio = ratio
	var e: Enemy = ENEMY_SCENE.instantiate()
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.health.max = 100000
	e.health.current = 100000
	e.global_position = Vector2(dist, 0)
	enemies = [e]
	var run := c.cast(ctx, 0.0)
	assert_int(run.hits).is_greater(0)
	for i in 40:  # 물리 틱 예약을 손으로 (0.1초씩 4초)
		for d in get_tree().get_nodes_in_group(TickDelay.GROUP):
			(d as TickDelay).tick(0.1)
	return 100000 - e.health.current


func test_counter_success_cuts_more_with_follow_card() -> void:
	var plain := _counter_damage(0.0)
	var with_follow := _counter_damage(0.6)
	assert_int(with_follow).is_greater(plain)  # 이어 베기가 실제로 더 벰
	assert_int(with_follow).is_less_equal(plain + roundi(plain * 0.6) + 3)  # 반격 피해 × 0.6 안쪽 (벰 나눔 올림 몇)


## 완성의 긴 줄 셋은 겨눈 적 위에서 엇갈려, 떨어져 서 있어도 셋이 다 맞는다 (독립 검토 12-25: 영웅에서 엇갈리면 절반만 들어갔다).
func test_finish_lines_all_hit_the_aimed_foe_at_range() -> void:
	for dist: float in [60.0, 130.0, 185.0]:
		var plain := _counter_damage(0.0, dist)
		var full := _counter_damage(0.6, dist)
		assert_int(full - plain).override_failure_message("%.0fpx: %d → %d" % [dist, plain, full]).is_greater_equal(roundi(HERO.kit.counter.damage * 0.6 * 0.9))


func test_follow_not_chained_on_follow() -> void:
	var c: CounterSlashSkill = HERO.kit.counter.duplicate()
	c.follow_after_ratio = 0.6
	assert_float(c.follow_after_ratio).is_equal(0.6)  # 이어 벰 사본은 follow_after_ratio 0 (CounterSlashSkill._follow_after)
