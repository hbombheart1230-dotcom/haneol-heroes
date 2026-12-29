extends GdUnitTestSuite
## 정예·중장·변종·3D 몸의 그림 고르기도 그리기 프레임당 한 번 (대장전 걸음 비용, 12-29). 우두머리급만 걸음마다.


func _enemy(id: String) -> Enemy:
	var e: Enemy = preload("res://scenes/enemy.tscn").instantiate()
	e.data = load("res://data/enemies/%s.tres" % id) as EnemyData
	add_child(auto_free(e))
	e.set_physics_process(false)
	return e


func _first(want_boss: bool) -> String:
	for f in DirAccess.get_files_at("res://data/enemies"):
		var d := load("res://data/enemies/" + f.trim_suffix(".remap")) as EnemyData
		if d and d.sprite_sheet and ((want_boss and d.is_boss) or (not want_boss and d.is_elite and not d.is_boss and d.boss_feel == null)):
			return f.trim_suffix(".remap").get_basename()
	return ""


func before_test() -> void:
	EnemySpriteFrame.reset()
	EnemySpriteFrame.host = self


func after_test() -> void:
	EnemySpriteFrame.reset()


func test_elite_waits_for_the_draw_frame() -> void:
	var id := _first(false)
	assert_str(id).is_not_empty()
	var e := _enemy(id)
	EnemySpriteFrame.step(e, false)
	assert_bool(EnemySpriteFrame._pending.has(e)).is_true()


func test_boss_tier_still_ticks_every_step() -> void:
	var id := _first(true)
	assert_str(id).is_not_empty()
	var e := _enemy(id)
	EnemySpriteFrame.step(e, false)
	assert_bool(EnemySpriteFrame._pending.has(e)).is_false()


## 3D 몸 돌아서기 등 시간 단위 쪽이 건너뛴 걸음을 메운다: 틀에 고르는 중이면 쌓인 시간, 아니면 걸음 하나.
func test_dt_of_is_the_owed_time_during_flush() -> void:
	var id := _first(false)
	var e := _enemy(id)
	var one := e.get_physics_process_delta_time()
	assert_float(EnemySpriteFrame.dt_of(e)).is_equal(one)  # 줄 밖: 걸음 하나
	for i in 3:
		EnemySpriteFrame.step(e, false)
	assert_float(float(EnemySpriteFrame._owed[e])).is_equal_approx(one * 3.0, 0.0001)
	EnemySpriteFrame._flush_dt = float(EnemySpriteFrame._owed[e])
	assert_float(EnemySpriteFrame.dt_of(e)).is_equal_approx(one * 3.0, 0.0001)
	EnemySpriteFrame._flush_dt = 0.0
	EnemySpriteFrame.flush()
	assert_bool(EnemySpriteFrame._owed.is_empty()).is_true()
	assert_float(EnemySpriteFrame.dt_of(e)).is_equal(one)
