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
	assert_int(BossDraw.draws_for(pool, 2)).is_equal(3)  # 똑똑함 2 (사다리 '가')
	assert_array(_names(pool.skills)).contains_exactly_in_any_order(["목책 세우기", "갈고리 창 당기기", "얼음 땅", "기병 연달아 돌진"])
	var latin := RegEx.create_from_string("[A-Za-z]")
	for n: String in _names(pool.skills):
		assert_object(latin.search(n)).is_null()
	var boss := load("res://tests/data/galdahap_19_2e.tres") as EnemyData  # 옛 갈다합 (19.2e) 묶음 — 지금은 4군 중간 아다랑가 몫 (갈다합은 4기술 뽑기 셋, 12-13 북방2)
	assert_object(boss.boss_feel.draw_pool).is_equal(pool)
	assert_object((load(BOSS) as EnemyData).boss_feel.draw_pool).is_not_equal(pool)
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
	for t: EnemyTraitData in boss.traits:  # 12-14 보통 갈고리 창 → 사냥 고리: 긴 갈고리는 어려움+ 버릇 읽기에만 남음
		if normal == null and t.habit_far_attack and t.habit_far_attack.kind == EnemyAttackData.Kind.PULL:
			normal = t.habit_far_attack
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
	var side := e.attack.aim_dir.orthogonal()
	var offs: Array[float] = []
	for post: Enemy in posts:
		assert_float(post.data.lifetime).is_equal(6.0)
		var off := post.global_position - p.global_position
		assert_float(absf(off.dot(e.attack.aim_dir))).is_less(1.0)  # 영웅 자리를 가로지르는 한 줄
		offs.append(off.dot(side))
	offs.sort()
	for i in 3:
		assert_float(offs[i + 1] - offs[i]).is_equal_approx(150.0, 1.0)
	assert_float(offs[1]).is_equal_approx(-75.0, 1.0)  # 영웅은 가운데 틈 (양옆 75)
	assert_float(offs[2]).is_equal_approx(75.0, 1.0)
	var lives := sp.get_children().filter(func(c: Node) -> bool: return c is Lifetime)
	assert_int(lives.size()).is_equal(4)
	for l: Lifetime in lives:
		l._physics_process(6.1)
	for post: Enemy in posts:
		assert_bool(post.is_queued_for_deletion()).is_true()


func test_palisade_never_body_blocks_the_hero_so_a_dash_passes() -> void:
	var main := load("res://scenes/main.tscn") as PackedScene
	var state := main.get_state()
	var mask := -1
	for i in state.get_node_count():
		if state.get_node_name(i) == &"Player":
			for k in state.get_node_property_count(i):
				if state.get_node_property_name(i, k) == &"collision_mask":
					mask = state.get_node_property_value(i, k)
	var post: Enemy = auto_free(preload("res://scenes/enemy.tscn").instantiate())
	assert_int(mask).is_not_equal(-1)
	assert_int(mask & post.collision_layer).is_equal(0)  # 영웅 몸은 적 몸(목책 포함)과 부딪히지 않는다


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
	p.grant_invulnerability(999.0)
	var spots: Array[Vector2] = [Vector2(0, 300), Vector2(220, 260), Vector2(-200, 320)]
	var lanes: Array[BossMark] = []
	var k := 0
	for i in 600:
		var was_ready := e.attack.state == EnemyAttack.State.READY
		e.attack.tick(1.0 / 60.0, e.global_position, p)
		if was_ready and e.attack.state == EnemyAttack.State.WINDUP:
			var m := BossMark.spawn(e)
			assert_int(m.size()).is_equal(1)
			assert_bool(m[0].contains(spots[k])).is_true()  # 지금 영웅 자리를 지나는 띠
			if k > 0:
				assert_bool(m[0].contains(spots[k - 1])).is_false()  # 앞 자리가 아니라 다시 겨눔
			lanes.append(m[0])
			k += 1
			if k == 3:
				break
			p.global_position = spots[k]  # 다음 띠 예고 전에 영웅이 옮긴다
	assert_int(lanes.size()).is_equal(3)


func test_ice_ground_is_a_wide_slow_field() -> void:
	var ice := load(DIR % "ice_ground") as EnemyAttackData
	assert_object(ice.patch).is_not_null()
	assert_float(ice.patch.radius).is_equal(150.0)
	assert_float(ice.patch.slow_mult).is_equal(0.7)
	assert_float(ice.patch.duration).is_equal(5.0)
	assert_bool("field" in ice.draw_tags).is_true()


func test_max_control_keeps_two_control_skills_apart_without_a_forbidden_pair() -> void:
	var pool := BossDrawPool.new()
	var skills: Array[EnemyAttackData] = [load(DIR % "hook_spear"), load("res://data/enemies/draw/manchuria/push_spin.tres"), load(DIR % "ice_ground")]
	pool.skills = skills
	pool.forbidden = PackedStringArray()
	pool.max_control = 1
	for s in 60:
		var picks := BossDraw.pick(pool, 2, s)
		assert_int(picks.size()).is_equal(2)
		assert_int(picks.filter(func(x: EnemyAttackData) -> bool: return "control" in x.draw_tags).size()).is_less_equal(1)
	pool.max_control = 2
	var both := false
	for s in 60:
		var picks := BossDraw.pick(pool, 2, s)
		if picks.filter(func(x: EnemyAttackData) -> bool: return "control" in x.draw_tags).size() == 2:
			both = true
	assert_bool(both).is_true()  # 상한을 풀면 둘 다 뽑힐 수 있다 (막은 것이 상한이었다)
