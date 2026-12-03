extends GdUnitTestSuite
## 잡몹의 동작·방향 고르기는 두 물리 걸음에 한 번 (2026-12-03). 맞음·공격 시작·맞기 직전·정예는 바로.


func _enemy(id: String) -> Enemy:
	var e: Enemy = preload("res://scenes/enemy.tscn").instantiate()
	e.data = load("res://data/enemies/%s.tres" % id) as EnemyData
	add_child(auto_free(e))
	e.set_physics_process(false)
	return e


func test_plain_walker_is_not_lively_and_hit_makes_it_so() -> void:
	var e := _enemy("jurchen_soldier")
	assert_bool(EnemySprite.lively(e)).is_false()
	e.reaction.on_hit(5, 40, Vector2.RIGHT)
	assert_bool(e.reaction.is_moving()).is_true()
	assert_bool(EnemySprite.lively(e)).is_true()
	for i in 120:
		e.reaction.tick(1.0 / 60.0)
	assert_bool(EnemySprite.lively(e)).is_false()
	EnemySprite.show_pose(e, &"idle", 5.0)
	assert_bool(EnemySprite.lively(e)).is_true()


func test_elite_is_always_lively() -> void:
	var found := false
	for f in DirAccess.get_files_at("res://data/enemies"):
		var d := load("res://data/enemies/" + f.trim_suffix(".remap")) as EnemyData
		if d and d.is_elite and not d.is_boss and d.sprite_sheet:
			assert_bool(EnemySprite.lively(_enemy(f.get_basename()))).is_true()
			found = true
			break
	assert_bool(found).is_true()


func test_walker_updates_every_other_step_and_once_more_after_a_hit() -> void:
	var e := _enemy("jurchen_soldier")
	assert_bool(e.sprite_lively).is_true()  # 나온 첫 걸음은 늘 고른다
	e.sprite_lively = false
	var first := e.sprite.sprite_frames.get_animation_names()[0]
	var picked := 0
	for i in 4:
		await get_tree().physics_frame
		e.sprite.play(first)
		e.velocity = Vector2(100, 0)
		EnemySprite.tick(e, false)
		picked += int(e.sprite.animation != first)
	assert_int(picked).is_equal(2)
	for i in 2:  # 반응이 끝난 바로 그 걸음은 걸음 번호가 어느 쪽이든 고른다
		await get_tree().physics_frame
		e.sprite_lively = true
		e.sprite.play(first)
		e.velocity = Vector2(100, 0)
		EnemySprite.tick(e, false)
		assert_str(String(e.sprite.animation)).starts_with("run")
		assert_bool(e.sprite_lively).is_false()


func test_lively_just_before_the_strike() -> void:
	var e := _enemy("jurchen_soldier")
	e.attack.state = EnemyAttack.State.WINDUP
	e.attack._timer = 5.0
	assert_bool(EnemySprite.lively(e)).is_false()
	for level in [0, 1, 2, 3]:  # 난이도마다 번쩍임이 시작되는 때에는 벌써 매 걸음
		e.difficulty_level = level
		e.attack._timer = TellShowData.get_default().flash_time_for(level, Enemy.ai_data().strike_flash_time) + 0.01
		assert_bool(e.attack.is_flashing(e.attack._timer)).is_true()
		assert_bool(EnemySprite.lively(e)).is_true()


func test_attack_start_is_picked_at_once() -> void:
	var e := _enemy("jurchen_soldier")
	e.set_physics_process(false)
	var first := e.sprite.sprite_frames.get_animation_names()[0]
	for i in 2:  # 걸음 번호가 어느 쪽이든
		await get_tree().physics_frame
		e.attack.state = EnemyAttack.State.RECOVER
		e.sprite_state = EnemyAttack.State.READY
		e.sprite_lively = false
		e.sprite.play(first)
		e.velocity = Vector2.ZERO
		EnemySprite.tick(e, true)
		assert_int(e.sprite_state).is_equal(EnemyAttack.State.RECOVER)


## 그림 이름은 동작·방향이 바뀔 때만 새로 만들고, 다른 곳이 그림을 바꿔 두면 다시 튼다 (2026-12-03 한가한 틀).
func test_sprite_name_is_cached_and_replayed_if_changed_elsewhere() -> void:
	var e := _enemy("jurchen_soldier")
	EnemySprite.update(e, false)
	var first := e.sprite_name
	assert_str(String(e.sprite.animation)).is_equal(String(first))
	EnemySprite.update(e, false)
	assert_bool(e.sprite_name == first).is_true()
	var other: StringName = &""
	for a in e.sprite.sprite_frames.get_animation_names():
		if a != first:
			other = a
			break
	e.sprite.play(other)
	EnemySprite.update(e, false)
	assert_str(String(e.sprite.animation)).is_equal(String(first))


## 걸음마다 한 번 만든 적 목록을 같이 쓴다; 같은 걸음이라도 적이 늘면 새로.
func test_peers_list_is_shared_and_refreshed_when_the_crowd_changes() -> void:
	var a := _enemy("jurchen_soldier")
	var l1 := EnemySteer.peers(get_tree())
	assert_bool(l1.has(a)).is_true()
	assert_bool(EnemySteer.peers(get_tree()) == l1).is_true()
	var b := _enemy("jurchen_soldier")
	var l2 := EnemySteer.peers(get_tree())
	assert_bool(l2.has(b)).is_true()
	assert_int(l2.size()).is_equal(get_tree().get_nodes_in_group(Enemy.GROUP).size())


## 검토: 같은 걸음에 하나가 죽고 하나가 나와 수가 같아도 목록은 새로 (시뮬은 한 틀에 여러 걸음).
func test_peers_refresh_when_one_dies_and_another_spawns_in_the_same_step() -> void:
	var a := _enemy("jurchen_soldier")
	var l1 := EnemySteer.peers(get_tree())
	assert_bool(l1.has(a)).is_true()
	a.remove_from_group(Enemy.GROUP)
	EnemySteer.roster += 1  # Enemy가 죽을 때 하는 것
	var c := _enemy("jurchen_soldier")
	var l2 := EnemySteer.peers(get_tree())
	assert_bool(l2.has(c)).is_true()
	assert_bool(l2.has(a)).is_false()
