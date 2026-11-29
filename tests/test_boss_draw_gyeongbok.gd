extends GdUnitTestSuite
## 경복궁 우두머리 뽑기 묶음 넷 (C2, BossDraw 틀 위): 목책 세우기(가로 넷, 영웅은 가운데 틈)·갈고리 창 당기기(짧고 넓게, 보통 갈고리와 다름)·
## 얼음 땅(느리게 장판)·기병 연달아 돌진(영웅을 다시 겨누는 띠 셋). 뽑을 수 0 = 보통 그대로, 금지 짝 지킴.

const BOSS := "res://data/enemies/jurchen_chieftain.tres"
const POOL := "res://data/enemies/draw/gyeongbok_pool.tres"
const DIR := "res://data/enemies/draw/gyeongbok/%s.tres"


func after_test() -> void:
	BossSim.reset_globals()


func _names(list: Array) -> Array:
	return list.map(func(x: EnemyAttackData) -> String: return x.draw_name)


func test_pool_has_four_korean_skills_and_draws_nothing_by_default() -> void:
	var pool := load(POOL) as BossDrawPool
	assert_int(BossDraw.draws_for(pool, 0)).is_equal(0)
	assert_int(BossDraw.draws_for(pool, 1)).is_equal(1)
	assert_int(BossDraw.draws_for(pool, 2)).is_equal(2)
	assert_array(_names(pool.skills)).contains_exactly_in_any_order(["목책 세우기", "갈고리 창 당기기", "얼음 땅", "기병 연달아 돌진"])
	var latin := RegEx.create_from_string("[A-Za-z]")
	for n: String in _names(pool.skills):
		assert_object(latin.search(n)).is_null()
	var boss := load(BOSS) as EnemyData
	assert_object(boss.boss_feel.draw_pool).is_equal(pool)
	assert_object(BossDraw.apply(boss, 5)).is_same(boss)


func test_forbidden_pairs_are_never_drawn_together() -> void:
	var pool := load(POOL) as BossDrawPool
	var bad := [["목책 세우기", "갈고리 창 당기기"], ["목책 세우기", "기병 연달아 돌진"], ["얼음 땅", "기병 연달아 돌진"]]
	for s in 80:
		var names := _names(BossDraw.pick(pool, 2, s))
		assert_int(names.size()).is_equal(2)
		for pair: Array in bad:
			assert_bool(pair[0] in names and pair[1] in names).is_false()


func test_drawn_hook_is_short_and_wide_unlike_the_normal_hook() -> void:
	var boss := load(BOSS) as EnemyData
	var normal: EnemyAttackData = null
	for a: EnemyAttackData in boss.patterns:
		if a.kind == EnemyAttackData.Kind.PULL:
			normal = a
	assert_object(normal).is_not_null()
	var drawn := load(DIR % "hook_spear") as EnemyAttackData
	assert_int(drawn.kind).is_equal(EnemyAttackData.Kind.PULL)
	assert_float(drawn.length).is_less(normal.length)
	assert_float(drawn.width).is_greater(normal.width)
	assert_float(drawn.pull_distance).is_less(normal.pull_distance)
	assert_float(drawn.min_range).is_equal(0.0)
	assert_bool("control" in drawn.draw_tags and "pull" in drawn.draw_tags).is_true()


func test_palisade_plants_four_posts_across_with_the_hero_in_a_gap_and_they_leave() -> void:
	var r := DrawRig.make(self, BOSS, DIR % "palisade", 300.0)
	var e: Enemy = r[0]
	var p: Player = r[1]
	var sp: EnemySpawner = r[2]
	e.attack.begin_windup(e.global_position, p)
	EnemyActions.plant(e, e.attack.data)
	var posts := sp.get_children().filter(func(c: Node) -> bool: return c is Enemy and (c as Enemy).data.id == &"gyeongbok_palisade")
	assert_int(posts.size()).is_equal(4)
	for post: Enemy in posts:
		assert_float(post.global_position.distance_to(p.global_position)).is_greater(post.data.body_radius + 30.0)  # 영웅 위에 서지 않는다
	assert_int(sp.get_children().filter(func(c: Node) -> bool: return c is Lifetime).size()).is_equal(4)


func test_rider_charges_are_three_lanes_that_reaim_each_time() -> void:
	var head := load(DIR % "rider_charges") as EnemyAttackData
	var n := 0
	var a := head
	while a:
		assert_object(a.marks).is_not_null()
		assert_int(a.marks.shape).is_equal(BossMarkData.Shape.BAND)
		assert_bool(a.chain_repeat).is_true()
		n += 1
		a = a.follow_up
	assert_int(n).is_equal(3)
	var r := DrawRig.make(self, BOSS, DIR % "rider_charges", 300.0)
	var e: Enemy = r[0]
	var p: Player = r[1]
	e.attack.begin_windup(e.global_position, p)
	var lanes := BossMark.spawn(e)
	assert_int(lanes.size()).is_equal(1)
	assert_bool(lanes[0].contains(p.global_position)).is_true()  # 영웅을 지나는 띠


func test_ice_ground_is_a_slow_field() -> void:
	var ice := load(DIR % "ice_ground") as EnemyAttackData
	assert_object(ice.patch).is_not_null()
	assert_float(ice.patch.slow_mult).is_less(1.0)
	assert_bool("field" in ice.draw_tags).is_true()
