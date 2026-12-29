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


func _at(e: Enemy, mode: int, step: int, left: float) -> void:
	e.difficulty_mode = mode
	e.difficulty_level = SmartsLadder.get_default().smarts(mode, step)
	e.attack._timer = left


## 치기 직전 빛이 켜졌나 (양이 알파에 실려 있다).
func _lit(e: Enemy) -> bool:
	return EnemySprite.flash_color(e).a >= EnemySprite.STRIKE_BASE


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
	for mode in 3:
		for step in 3:
			var hell := mode == 2
			var what := "난이도 %d 장 %d" % [mode, step + 1]
			_at(e, mode, step, EARLY)
			assert_bool(_lit(e)).override_failure_message(what + " 이른 번쩍임").is_equal(hell)
			assert_float(_shake(e)).override_failure_message(what + " 이른 떨림").is_between(3.2 if hell else 0.0, ts.shake_px if hell else 0.0)
			_at(e, mode, step, ai.strike_flash_time - 0.01)  # 마지막 순간은 어디서나 번쩍인다
			assert_bool(_lit(e)).override_failure_message(what + " 마지막 번쩍임").is_true()
			assert_float(_shake(e)).is_less_equal(ts.shake_px if hell else ai.windup_shake_px)
			_at(e, mode, step, ts.flash_time + 0.02)
			assert_bool(_lit(e)).override_failure_message(what + " 너무 이름").is_false()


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
	var re := RegEx.create_from_string("(flash_time_for|shake_px_for|no_floor|mode_for|windup_sfx_for|windup_sound|floor_visible|windup_for)\\([^\\n]*difficulty_level")
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			for line in FileAccess.get_file_as_string(dir + f).split("\n"):
				if re.search(line.get_slice("#", 0)):
					out.append(f)
	for d in DirAccess.get_directories_at(dir):
		_scan(dir + d + "/", out)


## 세 난이도 같은 빛: 켜진 순간 몸 전체가 튀고, 조금 뒤엔 테만 (양 0). 받아치기 몸빛이 켜져 있으면 그쪽이 이긴다.
func test_same_amber_pop_then_rim_on_every_difficulty() -> void:
	var ts := TellShowData.get_default()
	for mode in 3:
		var e := _enemy()
		var from := ts.flash_time_for(mode, Enemy.ai_data().strike_flash_time)
		_at(e, mode, 0, from - 0.01)
		assert_float(EnemySprite.flash_color(e).a).is_equal_approx(EnemySprite.STRIKE_BASE + 1.0, 0.001)
		_at(e, mode, 0, from - ts.strike_pop - 0.06)
		assert_float(EnemySprite.flash_color(e).a).is_equal_approx(EnemySprite.STRIKE_BASE, 0.001)
		BossCounter.flash(e, 9.0)
		assert_float(EnemySprite.flash_color(e).a).is_less(EnemySprite.FLASH_BASE)


## 두 셰이더가 같은 빛을 푼다 (색 하나, 빨강 아님).
func test_both_enemy_shaders_read_the_strike_light() -> void:
	for f: String in ["res://shaders/enemy_rim.gdshader", "res://shaders/enemy_live_body.gdshaderinc"]:
		var code := FileAccess.get_file_as_string(f)
		assert_str(code).contains("strike_on = step(3.5, COLOR.a)").contains("vec4(1.0, 0.72, 0.2, 1.0)")


## 비치는 가짜 분신 (몸 노드 알파 0.42): 양을 알파에 실으면 부모 알파와 곱해져 깨지므로 예전 밝기로, 비침은 그대로 (독립 검토 12-25).
func test_see_through_decoy_keeps_its_alpha() -> void:
	var e := _enemy()
	e.modulate.a = 0.42
	_at(e, 0, 0, 0.1)
	var c := EnemySprite.flash_color(e)
	assert_float(c.a).is_equal(1.0)
	assert_float(c.r).is_greater(e.data.sprite_tint.r * 1.2)


## 지옥의 늦게 치기: 진짜 치기에서 거꾸로 세어 켜진 순간에 튄다.
func test_hell_late_strike_pops_at_the_start_of_the_flash() -> void:
	var e := _enemy()
	_at(e, 2, 0, 0.06)
	e.attack.late_hold = 0.25  # 남은 0.31초 = 막 켜짐
	assert_float(EnemySprite.flash_color(e).a).is_equal_approx(EnemySprite.STRIKE_BASE + 1.0, 0.001)
	e.attack._timer = 0.1  # 남은 0.35초 = 아직
	assert_float(EnemySprite.flash_color(e).a).is_less(EnemySprite.FLASH_BASE)
