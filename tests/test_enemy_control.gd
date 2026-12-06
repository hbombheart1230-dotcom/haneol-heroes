extends GdUnitTestSuite
## 우두머리 기술 넓히기 장치: 밀쳐내기(push_distance), 제어 뒤 버팀(CcGuard), 남는 느리게 장판(GroundPatch).
## docs/research/boss_skills_cc_and_random.md 1.1 규칙.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")


func before_test() -> void:
	AttackTokens.clear()


func after_test() -> void:
	AttackTokens.clear()
	Feedback.instance = null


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


func _push(dist: float) -> EnemyAttackData:
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.SHOCKWAVE
	d.push_distance = dist
	return d


func _pull() -> EnemyAttackData:
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.PULL
	d.pull_distance = 200.0
	return d


func test_guard_blocks_other_sources_until_it_runs_out() -> void:
	var g := CcGuard.new()
	var a := RefCounted.new()
	var b := RefCounted.new()
	assert_bool(g.take(a, 0.25, 3.0)).is_true()
	assert_bool(g.take(b, 0.25, 3.0)).is_false()  # 다른 적: 버팀
	assert_bool(g.take(a, 0.25, 3.0)).is_true()  # 같은 적의 이어치기는 걸린다
	g.tick(3.3)
	assert_bool(g.active()).is_false()
	assert_bool(g.take(b, 0.25, 3.0)).is_true()


## 묶기는 같은 적이라도 버팀 중엔 다시 안 걸린다 (묶기 → 묶기 금지). 버팀이 끝나면 다시 걸린다.
func test_root_never_chains_even_from_same_source() -> void:
	var g := CcGuard.new()
	var a := RefCounted.new()
	assert_bool(g.take(a, 0.8, 3.0, true)).is_true()
	assert_bool(g.take(a, 0.8, 3.0, true)).is_false()
	g.tick(2.0)
	assert_bool(g.take(a, 0.8, 3.0, true)).is_false()  # 묶기 뒤 3초 안
	assert_bool(g.take(a, 0.25, 3.0)).is_true()  # 같은 적 당기기 이어치기는 걸린다
	g.tick(3.3)
	assert_bool(g.take(a, 0.8, 3.0, true)).is_true()


func test_shockwave_push_moves_player_away() -> void:
	var p := _player()
	var e := _enemy(Vector2(300, 0), _push(160.0))
	e.target = p
	EnemyActions.on_attack_result(e, EnemyAttack.Result.HIT)
	assert_float(p.cc_guard._pull_vel.x).is_less(0.0)  # 적(오른쪽)에게서 왼쪽으로
	assert_float(p.cc_guard._pull_vel.length() * p.cc_guard._pull_left).is_equal_approx(160.0, 0.5)


func test_no_push_on_miss_or_when_zero() -> void:
	var p := _player()
	var e := _enemy(Vector2(300, 0), _push(160.0))
	e.target = p
	EnemyActions.on_attack_result(e, EnemyAttack.Result.EVADED)  # 내닫기로 피함
	assert_float(p.cc_guard._pull_left).is_equal(0.0)
	var flat := _push(0.0)
	flat.damage = BigHit.DATA.min_damage - 1  # 큰 한 방이 아닌 공격 (큰 한 방 밀림 B1은 test_hero_cc_b)
	var e2 := _enemy(Vector2(300, 0), flat)
	e2.target = p
	EnemyActions.on_attack_result(e2, EnemyAttack.Result.HIT)
	assert_float(p.cc_guard._pull_left).is_equal(0.0)


func test_second_enemy_control_waits_for_guard() -> void:
	var p := _player()
	var a := _enemy(Vector2(300, 0), _pull())
	var b := _enemy(Vector2(-300, 0), _push(160.0))
	a.target = p
	b.target = p
	EnemyActions.on_attack_result(a, EnemyAttack.Result.HIT)
	var v := p.cc_guard._pull_vel
	assert_float(v.x).is_greater(0.0)
	EnemyActions.on_attack_result(b, EnemyAttack.Result.HIT)  # 버팀 중: 안 밀린다
	assert_vector(p.cc_guard._pull_vel).is_equal(v)
	p.cc_guard.tick(10.0)
	EnemyActions.on_attack_result(b, EnemyAttack.Result.HIT)
	assert_float(p.cc_guard._pull_vel.x).is_greater(0.0)  # b(왼쪽)에게서 오른쪽으로


func test_patch_slows_only_inside_then_expires() -> void:
	var p := _player()
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.SLAM
	d.patch = GroundPatchData.new()
	d.patch.duration = 0.3
	var e := _enemy(Vector2(300, 0), d)
	e.target = p
	p.global_position = Vector2(500, 500)
	e.attack.target_point = Vector2(500, 500)
	EnemyActions.on_attack_result(e, EnemyAttack.Result.MISSED)  # 빗나가도 장판은 남는다
	var patches := get_tree().get_nodes_in_group(GroundPatch.GROUP).filter(func(n: Node) -> bool: return (n as GroundPatch).owner_id == e.get_instance_id())
	assert_int(patches.size()).is_equal(1)
	var g := patches[0] as GroundPatch
	g._physics_process(0.05)
	assert_float(p._swing_left).is_greater(0.0)
	p._swing_left = 0.0
	p.global_position = Vector2(900, 500)
	g._physics_process(0.05)
	assert_float(p._swing_left).is_equal(0.0)
	g._physics_process(0.3)
	assert_bool(g.is_queued_for_deletion()).is_true()


func test_patch_cap_removes_oldest() -> void:
	var p := _player()
	var d := EnemyAttackData.new()
	d.patch = GroundPatchData.new()
	d.patch.cap = 2
	var e := _enemy(Vector2(300, 0), d)
	e.target = p
	var made: Array[GroundPatch] = []
	var holder: Node2D = auto_free(Node2D.new())
	add_child(holder)
	holder.add_child(Node2D.new())  # 다른 아이가 있어도 (장판은 맨 앞에 끼워 넣는다) 깐 차례로 지운다
	for i in 3:
		made.append(GroundPatch.lay(holder, d.patch, Vector2(i * 300, 0), p, e))
	assert_bool(made[0].is_queued_for_deletion()).is_true()  # 가장 먼저 깐 것
	assert_bool(made[1].is_queued_for_deletion()).is_false()
	assert_bool(made[2].is_queued_for_deletion()).is_false()
	for g in made:
		g.queue_free()
