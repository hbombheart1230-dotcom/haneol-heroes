extends GdUnitTestSuite
## 초충도 우두머리(개구리 장군) 어려움 뽑기 묶음 넷 (오이 덩굴 감기·덩굴 울타리·연잎 뛰어 덮치기·올챙이 떼):
## 데이터·뽑기 규칙·기술 하나씩 강제로 써서 예고·피할 길 확인. 우두머리 Boss_feel.draw_pool 연결은 합칠 때 (한산·만주 묶음과 같은 틀).

const POOL := "res://data/enemies/draw/chochungdo_pool.tres"
const FROG := "res://data/enemies/cc_frog.tres"
const DIR := "res://data/enemies/draw/chochungdo/"


func after_test() -> void:
	BossSim.reset_globals()


func test_pool_has_four_korean_skills_with_fair_windups() -> void:
	var pool := load(POOL) as BossDrawPool
	assert_int(pool.skills.size()).is_equal(4)
	var latin := RegEx.create_from_string("[A-Za-z]")
	for a in pool.skills:
		assert_str(a.draw_name).is_not_empty()
		assert_object(latin.search(a.draw_name)).is_null()  # 화면 글은 한국어만
		assert_float(a.windup).is_greater_equal(0.8)  # 제어·세우기·부르기는 예고 ≥0.8초
	assert_int(BossDraw.draws_for(pool, 0)).is_equal(0)  # 보통은 지금 그대로
	assert_int(BossDraw.draws_for(pool, 1)).is_equal(1)
	assert_int(BossDraw.draws_for(pool, 2)).is_equal(3)  # 똑똑함 2 (사다리 '가')


func test_frog_boss_uses_the_pool_and_normal_is_unchanged() -> void:
	var boss := load(FROG) as EnemyData
	assert_object(boss.boss_feel.draw_pool).is_equal(load("res://data/enemies/draw/oidang_pool.tres"))  # 기술 4개 (12-13): 오이당 묶음 (옛 묶음은 머구리 장군이 씀)
	assert_object(BossDraw.apply(boss, 7)).is_same(boss)  # 보통(단계 0) -> 원본 그대로
	assert_int(BossDraw.picks_of(BossDraw.apply(boss, 7, -1, 1)).size()).is_equal(1)  # 어려움 1
	assert_int(BossDraw.picks_of(BossDraw.apply(boss, 7, -1, 2)).size()).is_between(2, 3)  # 똑똑함 2: 셋 (금지 짝이면 덜 찰 수 있음)


func test_pick_keeps_rules_for_every_seed() -> void:
	var pool := load(POOL) as BossDrawPool
	var seen := {}
	for s in 40:
		var a := BossDraw.pick(pool, 2, s)
		assert_int(a.size()).is_equal(2)
		var tags: Array = []
		for x in a:
			tags.append_array(x.draw_tags)
		assert_bool("root" in tags and "wall" in tags).is_false()  # 묶고 가두기 금지
		assert_int(tags.count("control")).is_less_equal(pool.max_control)
		seen[BossDraw.pick(pool, 1, s)[0].draw_name] = true
	assert_int(seen.size()).is_equal(4)  # 씨앗마다 달라 넷 다 나온다


func test_vine_grab_roots_until_dash_and_never_chains() -> void:
	var r := DrawRig.make(self, FROG, DIR + "vine_grab.tres", 300.0)
	var e: Enemy = r[0]
	var p: Player = r[1]
	var d := e.attack.data
	assert_float(d.root_time).is_between(0.1, 1.0)
	EnemyActions.on_attack_result(e, EnemyAttack.Result.EVADED)  # 내닫기로 피함
	assert_bool(p.cc_guard.rooted()).is_false()
	EnemyActions.on_attack_result(e, EnemyAttack.Result.HIT)
	assert_bool(p.cc_guard.rooted()).is_true()
	p.cc_guard.free_root()  # 내닫기
	assert_bool(p.cc_guard.rooted()).is_false()
	EnemyActions.on_attack_result(e, EnemyAttack.Result.HIT)  # 버팀 중: 다시 안 걸린다
	assert_bool(p.cc_guard.rooted()).is_false()


func test_vine_fence_posts_leave_a_gap_wide_enough_and_vanish() -> void:
	var r := DrawRig.make(self, FROG, DIR + "vine_fence.tres", 300.0)
	var e: Enemy = r[0]
	var p: Player = r[1]
	var sp: EnemySpawner = r[2]
	e.attack.begin_windup(e.global_position, p)
	EnemyActions.plant(e, e.attack.data)
	var posts := sp.get_children().filter(func(c: Node) -> bool: return c is Enemy and (c as Enemy).data.id == &"cc_vine_post")
	assert_int(posts.size()).is_equal(3)
	var d := e.attack.data
	var hole := d.spawn_gap - 2.0 * (posts[0] as Enemy).data.body_radius
	assert_float(hole).is_greater(p.body_radius * 2.0 + 20.0)  # 말뚝 사이로 영웅이 빠져나간다
	var lives := sp.get_children().filter(func(c: Node) -> bool: return c is Lifetime)
	assert_int(lives.size()).is_equal(3)
	for l: Lifetime in lives:
		l._physics_process(6.1)
	for c in posts:
		assert_bool((c as Enemy).is_queued_for_deletion()).is_true()  # 6초 뒤 사라진다


func test_tadpoles_are_a_small_capped_swarm() -> void:
	var r := DrawRig.make(self, FROG, DIR + "tadpoles.tres", 300.0)
	var e: Enemy = r[0]
	var p: Player = r[1]
	var sp: EnemySpawner = r[2]
	var d := e.attack.data
	assert_int(d.spawn_count).is_less_equal(d.spawn_cap)
	e.attack.begin_windup(e.global_position, p)
	EnemyActions.plant(e, d)
	var tads := sp.get_children().filter(func(c: Node) -> bool: return c is Enemy and (c as Enemy).data.id == &"cc_tadpole")
	assert_int(tads.size()).is_equal(d.spawn_count)
	assert_int((tads[0] as Enemy).data.max_hp).is_less(load("res://data/enemies/cc_mouse.tres").max_hp)
	EnemyActions.plant(e, d)  # 다시 불러도 상한(spawn_cap)까지만
	EnemyActions.plant(e, d)
	assert_int(sp.get_children().filter(func(c: Node) -> bool: return c is Enemy and (c as Enemy).data.id == &"cc_tadpole").size()).is_equal(d.spawn_cap)


func test_leaf_pounce_is_the_longest_windup_big_slam() -> void:
	var d := load(DIR + "leaf_pounce.tres") as EnemyAttackData
	assert_float(d.windup).is_greater_equal(1.5)
	assert_float(d.root_time).is_equal(0.0)
	assert_int(d.spawn_count).is_equal(1)
