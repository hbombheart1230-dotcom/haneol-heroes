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
