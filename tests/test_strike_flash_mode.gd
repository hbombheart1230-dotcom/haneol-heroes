extends GdUnitTestSuite
## 맞기 직전 번쩍임·떨림은 고른 난이도로만 정한다 (12-25). 똑똑함 단계 (지도 칸 + 난이도 덤: 어려움 2·3·4, 지옥 3·4·5)를 넘기고 있어서
## 지옥은 표 밖 = 보통과 같은 0.15초였고, 지옥용 이른 번쩍임은 어려움 1장에서 켜졌다. 바닥 예고가 안 보이는 지옥에서 대신 주기로 한 신호다.

const EARLY := 0.30  # 이른 번쩍임(0.32초) 안, 보통 번쩍임(0.15초) 밖


func _enemy() -> Enemy:
	var e: Enemy = auto_free(load("res://scenes/enemy.tscn").instantiate())
	e.data = load("res://data/enemies/jurchen_soldier.tres")
	add_child(e)
	e.set_physics_process(false)
	e.attack.state = EnemyAttack.State.WINDUP
	return e


func _set(e: Enemy, mode: int, step: int, left: float) -> void:
	e.difficulty_mode = mode
	e.difficulty_level = SmartsLadder.get_default().smarts(mode, step)
	e.attack._timer = left


## 잠깐 여러 번 읽어 가장 큰 떨림 (사인 파라 한 번은 0일 수 있다).
func _shake(e: Enemy) -> float:
	var top := 0.0
	for i in 60:
		top = maxf(top, absf(EnemySprite.windup_shake(e)))
		OS.delay_msec(1)
	return top


func test_flash_and_shake_follow_the_picked_difficulty_in_every_chapter() -> void:
	var e := _enemy()
	var ts := TellShowData.get_default()
	var ai := Enemy.ai_data()
	var base := e.data.sprite_tint
	for mode in 3:
		for step in 3:
			var hell := mode == 2
			var what := "난이도 %d 장 %d" % [mode, step + 1]
			_set(e, mode, step, EARLY)
			assert_bool(EnemySprite.flash_color(e).r > base.r * 1.2).override_failure_message(what + " 이른 번쩍임").is_equal(hell)
			assert_float(_shake(e)).override_failure_message(what + " 이른 떨림").is_between(3.2 if hell else 0.0, ts.shake_px if hell else 0.0)
			_set(e, mode, step, ai.strike_flash_time - 0.01)  # 마지막 순간은 어디서나 번쩍인다
			assert_bool(EnemySprite.flash_color(e).r > base.r * 1.2).override_failure_message(what + " 마지막 번쩍임").is_true()
			assert_float(_shake(e)).is_less_equal(ts.shake_px if hell else ai.windup_shake_px)
			_set(e, mode, step, ts.flash_time + 0.02)
			assert_bool(EnemySprite.flash_color(e).r > base.r * 1.2).override_failure_message(what + " 너무 이름").is_false()


## 보통은 어느 장에서나 똑똑함 0 → 이 고침으로 안 바뀐다.
func test_normal_is_never_touched() -> void:
	for step in 3:
		assert_int(SmartsLadder.get_default().smarts(0, step)).is_equal(0)
		assert_int(SmartsLadder.get_default().smarts(0, step, true)).is_equal(0)


## 예고 보이기(TellShowData)에 똑똑함 단계를 넘기는 곳이 다시 생기지 않게.
func test_nobody_asks_the_tell_table_with_the_smarts_level() -> void:
	var bad := PackedStringArray()
	_scan("res://scripts/", bad)
	assert_array(Array(bad)).is_empty()


func _scan(dir: String, out: PackedStringArray) -> void:
	var re := RegEx.create_from_string("(flash_time_for|shake_px_for|no_floor|mode_for|windup_sfx_for|floor_visible|windup_for)\\([^\\n]*difficulty_level")
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			for line in FileAccess.get_file_as_string(dir + f).split("\n"):
				if re.search(line.get_slice("#", 0)):
					out.append(f)
	for d in DirAccess.get_directories_at(dir):
		_scan(dir + d + "/", out)
