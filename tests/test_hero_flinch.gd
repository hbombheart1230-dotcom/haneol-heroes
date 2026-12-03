extends GdUnitTestSuite
## 영웅 맞는 반응 (HeroFlinchData, 2026-12-03 "영웅이 맞는 리액션이 너무 없어" 안 (나)):
## 작은 맞음은 가볍게, 큰 한 방은 크게 밀림·움찔·번쩍. 입력 잠금 없음, 끌리는 중에는 밀림 없음.

var player: Player


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	h.max = 100
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.health.current = 100


func test_tiers_by_hp_fraction() -> void:
	var d := HeroFlinchData.get_default()
	assert_object(d.tier_for(5, 100)).is_same(d.small)
	assert_object(d.tier_for(20, 100)).is_same(d.big)
	assert_float(d.big.knock_px).is_greater(d.small.knock_px * 2.0)
	assert_float(d.big.tilt_deg).is_greater(d.small.tilt_deg)
	assert_float(d.flash_color.r - d.flash_color.g).is_less(0.1)  # 한지색 (빨강 아님)


func test_push_dir_away_from_source() -> void:
	assert_vector(HeroFlinch.push_dir(Vector2.ZERO, Vector2(-50, 0), [], Vector2.DOWN, 200.0)).is_equal(Vector2.RIGHT)
	var far := Node2D.new()
	var near := Node2D.new()
	add_child(far)
	add_child(near)
	far.global_position = Vector2(0, -150)
	near.global_position = Vector2(0, 60)
	assert_vector(HeroFlinch.push_dir(Vector2.ZERO, Vector2.INF, [far, near], Vector2.DOWN, 200.0)).is_equal(Vector2.UP)
	assert_vector(HeroFlinch.push_dir(Vector2.ZERO, Vector2.INF, [], Vector2.RIGHT, 200.0)).is_equal(Vector2.LEFT)
	far.free()
	near.free()


func test_hit_knocks_back_without_locking_input() -> void:
	assert_bool(player.apply_hit(5, &"attack", player.global_position + Vector2(-40, 0))).is_true()
	assert_float(player.flinch.knock_left).is_greater(0.0)
	assert_float(player.flinch.knock_vel.x).is_greater(0.0)  # 맞은 곳 반대 (오른쪽)으로
	assert_bool(player.walk_locked).is_false()
	player.set_move_input(Vector2.LEFT)
	var v := player.compute_velocity(1.0 / 60.0)
	assert_float(player.walk_velocity().x).is_less(0.0)  # 걷기는 그대로 받는다 (밀림은 더해질 뿐)
	assert_float(v.x).is_greater(player.walk_velocity().x)


func test_big_hit_is_bigger() -> void:
	player.apply_hit(5, &"attack", Vector2(-40, 0))
	var small_v := player.flinch.knock_vel.length() * player.flinch.knock_left
	var small_tilt := absf(player.flinch.tilt())
	player._hurt_cd = 0.0
	player.apply_hit(30, &"attack", Vector2(-40, 0))
	assert_bool(player.flinch.is_big()).is_true()
	assert_float(player.flinch.knock_vel.length() * player.flinch.knock_left).is_greater(small_v * 2.0)
	assert_float(absf(player.flinch.tilt())).is_greater(small_tilt)


func test_pose_and_flash_fade() -> void:
	var f := HeroFlinch.new()
	f.start(5, 100, Vector2.RIGHT)
	assert_float(f.flash_k()).is_greater(0.0)
	assert_float(f.tilt()).is_greater(0.0)
	f.tick(f.tier.flash_time + 0.001)
	assert_float(f.flash_k()).is_equal(0.0)
	f.tick(f.tier.pose_time)
	assert_float(f.pose_k()).is_equal(0.0)
	assert_vector(f.squash()).is_equal(Vector2.ONE)
	assert_vector(f.offset()).is_equal(Vector2.ZERO)


func test_no_knock_while_pulled() -> void:
	player.cc_guard.pull(Vector2(100, 0), 0.3)
	player.apply_hit(30, &"attack", Vector2(-40, 0))
	assert_float(player.flinch.knock_left).is_equal(0.0)
	assert_float(player.flinch.pose_k()).is_greater(0.0)  # 자세는 그대로


func test_own_recoil_does_not_erase_knock() -> void:
	player.apply_hit(30, &"attack", Vector2(-40, 0))
	player.apply_recoil(Vector2(-20, 0), 0.1)  # 영웅 휘두름 반동
	assert_float(player.flinch.knock_left).is_greater(0.0)
	player.halt()
	assert_float(player.flinch.knock_left).is_equal(0.0)


## 끌기 공격: 맞음(apply_hit)이 밀림을 걸어도 바로 뒤 제어(EnemyActions.control)가 지워 끌기만 남는다.
func test_pull_hit_cancels_knock() -> void:
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = preload("res://scenes/enemy.tscn")
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	var e: Enemy = sp.spawn_at(preload("res://data/enemies/waegun_gunner.tres"), Vector2(300, 0))
	e.set_physics_process(false)
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.PULL
	d.pull_distance = 200.0
	d.pull_time = 0.3
	player.apply_hit(30, &"attack", e.global_position)
	assert_float(player.flinch.knock_left).is_greater(0.0)
	EnemyActions.control(e, d, player)
	assert_float(player.flinch.knock_left).is_equal(0.0)
	assert_bool(player.cc_guard.pulling()).is_true()
