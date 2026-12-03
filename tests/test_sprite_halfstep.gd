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
