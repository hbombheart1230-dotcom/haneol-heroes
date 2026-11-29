extends GdUnitTestSuite
## 초충도 우두머리 어려움 기술 넷 (덩굴 감기·덩굴 울타리·연잎 뛰어 덮치기·올챙이 떼): 예고·피할 길·제어 규칙.
## 설계: docs/research/boss_skills_cc_and_random.md 1.1 규칙, 3.3 초충도. 뽑기 묶음에 넣는 건 B2 뒤.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const DIR := "res://data/enemies/frog_hard/"


func before_test() -> void:
	AttackTokens.clear()


func after_test() -> void:
	AttackTokens.clear()
	Feedback.instance = null


func _atk(n: String) -> EnemyAttackData:
	return load(DIR + n + ".tres") as EnemyAttackData


func _enemy(pos: Vector2, d: EnemyAttackData) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = load("res://data/enemies/cc_frog.tres")
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = pos
	e.attack.set_patterns([d])
	e.attack.aim_dir = Vector2.LEFT
	return e


func _player() -> Player:
	var p: Player = auto_free(Player.new())
	add_child(p)
	return p


func test_every_skill_gives_a_readable_windup() -> void:
	for n in ["frog_vine_grab", "frog_vine_fence", "frog_leaf_pounce", "frog_tadpoles"]:
		var d := _atk(n)
		assert_object(d).is_not_null()
		assert_float(d.windup).is_greater_equal(0.9)  # 제어·부르기는 예고 ≥0.9초 (규칙 3)
	assert_float(_atk("frog_leaf_pounce").windup).is_greater_equal(1.5)  # 긴 예고 큰 내려찍기


func test_vine_grab_roots_at_most_one_second_and_only_on_hit() -> void:
	var p := _player()
	var d := _atk("frog_vine_grab")
	assert_float(d.root_time).is_between(0.1, 1.0)
	var e := _enemy(Vector2(300, 0), d)
	e.target = p
	EnemyActions.on_attack_result(e, EnemyAttack.Result.EVADED)  # 내닫기로 피함
	assert_bool(p.is_rooted()).is_false()
	EnemyActions.on_attack_result(e, EnemyAttack.Result.HIT)
	assert_bool(p.is_rooted()).is_true()


func test_root_never_chains_and_dash_breaks_it() -> void:
	var p := _player()
	var e := _enemy(Vector2(300, 0), _atk("frog_vine_grab"))
	e.target = p
	assert_bool(p.apply_root(e, 0.8)).is_true()
	p._root_left = 0.0  # 풀렸어도 버팀 3초 안엔 다시 안 걸린다
	assert_bool(p.apply_root(e, 0.8)).is_false()
	p.cc_guard.tick(10.0)
	p._dash_time_left = 0.2  # 내닫기 중엔 안 걸린다
	assert_bool(p.apply_root(e, 0.8)).is_false()
	p._dash_time_left = 0.0
	assert_bool(p.apply_root(e, 0.8)).is_true()
	p._dash_time_left = 0.2  # 내닫기를 누르면 바로 풀린다
	p.compute_velocity(0.016)
	assert_bool(p.is_rooted()).is_false()


func test_rooted_hero_does_not_walk() -> void:
	var p := _player()
	p.move_input = Vector2.RIGHT
	p._root_left = 0.5
	assert_vector(p._walk_velocity(0.1)).is_equal(Vector2.ZERO)


func test_fence_has_a_gap_wide_enough_and_stands_in_front_of_hero() -> void:
	var p := _player()
	var d := _atk("frog_vine_fence").fence
	var f := VineFence.raise_between(self, d, Vector2.ZERO, Vector2(500, 0), p, 2)
	assert_int(f.piece_count()).is_equal(d.pieces - d.gap_pieces)
	assert_float(float(d.gap_pieces) * 2.0 * d.piece_radius).is_greater(p.body_radius * 2.0 + 20.0)  # 지나갈 폭
	assert_float(f.global_position.distance_to(Vector2(500, 0))).is_equal_approx(d.stand_off, 0.5)
	assert_float(f.global_position.x).is_less(500.0)  # 영웅보다 우두머리 쪽
	f.queue_free()


func test_dash_breaks_touched_pieces_and_fence_expires() -> void:
	var p := _player()
	var d := _atk("frog_vine_fence").fence
	var f := VineFence.raise_between(self, d, Vector2.ZERO, Vector2(500, 0), p, 0)
	var n := f.piece_count()
	p._dash_time_left = 0.3
	p.global_position = f._bodies[0].global_position
	f._physics_process(0.016)
	assert_int(f.piece_count()).is_less(n)
	f._physics_process(d.duration)
	assert_bool(f.is_queued_for_deletion()).is_true()


func test_only_one_fence_at_a_time() -> void:
	var p := _player()
	var d := _atk("frog_vine_fence").fence
	var a := VineFence.raise_between(self, d, Vector2.ZERO, Vector2(500, 0), p, 0)
	var b := VineFence.raise_between(self, d, Vector2.ZERO, Vector2(500, 0), p, 0)
	assert_bool(a.is_queued_for_deletion()).is_true()
	assert_bool(b.is_queued_for_deletion()).is_false()
	b.queue_free()


func test_tadpoles_are_small_and_capped() -> void:
	var d := _atk("frog_tadpoles")
	assert_int(d.spawn_count).is_greater(1)
	assert_int(d.spawn_count).is_less_equal(d.spawn_cap)
	var t := d.spawn_on_strike
	assert_str(String(t.id)).is_equal("cc_tadpole")
	assert_int(t.max_hp).is_less(load("res://data/enemies/cc_mouse.tres").max_hp)
	assert_bool(t.is_boss).is_false()


func test_skills_do_not_stack_rule_breakers() -> void:
	# 규칙: 기절 없음, 묶기 하나만 (제어 둘 겹치기 금지): 덩굴 감기는 당기기·밀치기를 겸하지 않는다
	var g := _atk("frog_vine_grab")
	assert_float(g.pull_distance).is_equal(0.0)
	assert_float(g.push_distance).is_equal(0.0)
	assert_object(_atk("frog_vine_fence").fence).is_not_null()
	assert_float(_atk("frog_vine_fence").root_time).is_equal(0.0)


## 확인된 버그 (메인 2026-11-30): 빈틈이 전장 밖에 오면 지나갈 수 없다 → 빈틈 가운데는 늘 걸을 수 있는 곳 안.
func test_fence_gap_is_always_inside_walk_area() -> void:
	var d := _atk("frog_vine_fence").fence
	var area := PackedVector2Array([Vector2(-1000, -400), Vector2(1000, -400), Vector2(1000, 100), Vector2(-1000, 100)])
	var center := Vector2(0, 60)  # 울타리 줄이 아래 경계(y=100)를 넘어 뻗는다
	var along := Vector2.DOWN
	var outside := 0
	for s in d.pieces - d.gap_pieces + 1:
		if not WalkArea.contains(area, VineFence.gap_center(d, center, along, s)):
			outside += 1
	assert_int(outside).is_greater(0)  # 시험이 뜻이 있게: 밖에 드는 자리가 있다
	for i in 40:
		var g := VineFence.pick_gap(d, center, along, area, Vector2(0, -200))
		assert_bool(WalkArea.contains(area, VineFence.gap_center(d, center, along, g))).is_true()
	assert_int(VineFence.pick_gap(d, center, along, PackedVector2Array(), Vector2.ZERO)).is_between(0, d.pieces - d.gap_pieces)


func test_fence_gap_falls_back_near_hero_when_nothing_fits() -> void:
	var d := _atk("frog_vine_fence").fence
	var tiny := PackedVector2Array([Vector2(990, 990), Vector2(1000, 990), Vector2(1000, 1000)])  # 줄과 먼 다각형
	var along := Vector2.RIGHT
	var g := VineFence.pick_gap(d, Vector2.ZERO, along, tiny, Vector2(500, 0))
	assert_int(g).is_equal(d.pieces - d.gap_pieces)  # 영웅(오른쪽)에 가장 가까운 끝 자리


func test_fence_gap_uses_spawner_walk_area() -> void:
	var p := _player()
	var d := _atk("frog_vine_fence").fence
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.active = false
	# 울타리 줄은 y=-170에 가로로 (x -238~238). 걸을 곳은 x -60부터: 왼쪽 빈틈 자리들은 밖.
	sp.walk_area = PackedVector2Array([Vector2(-60, -1000), Vector2(1000, -1000), Vector2(1000, 1000), Vector2(-60, 1000)])
	add_child(sp)
	var span := float(d.pieces) * 2.0 * d.piece_radius
	for i in 20:
		var f := VineFence.raise_between(sp, d, Vector2(0, -500), Vector2(0, 0), p)
		var along := Vector2.DOWN.orthogonal()
		var present := {}
		for b in f._bodies:
			present[roundi((b.position.dot(along) + span * 0.5) / (2.0 * d.piece_radius) - 0.5)] = true
		var gap := -1
		for k in d.pieces:
			if not present.has(k):
				gap = k
				break
		assert_int(gap).is_greater_equal(0)
		assert_bool(WalkArea.contains(sp.walk_area, VineFence.gap_center(d, f.global_position, along, gap))).is_true()
		f.free()
