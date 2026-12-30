extends GdUnitTestSuite
## 지옥에서 '봐도 못 피하는 것' 없애기 (12-25, 30): 오이당 뛰기의 굳은 뒤 · 대숲 낫질과 사슬 끝 베기의 예고를 고른 난이도가 지옥일 때만 길게,
## 따라오던 공격이 굳는 순간의 신호 (LockCue).

const FROG := preload("res://data/enemies/cc_frog.tres")
const MANTIS := preload("res://data/enemies/chochungdo2_mantis.tres")
const CHAIN := preload("res://data/enemies/waegun_commander.tres")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")


func after_test() -> void:
	FeedbackAudio.probe = Callable()


## 단계마다 모든 사슬을 훑어 조건에 맞는 공격들.
func _find(e: EnemyData, want: Callable) -> Array:
	var out: Array = []
	var lists: Array = [[e.attack], e.patterns]
	for ph in e.phases:
		if ph:
			lists.append(ph.patterns)
	for l: Array in lists:
		for a: EnemyAttackData in l:
			var x := a
			var n := 0
			while x and n < 8:
				if want.call(x) and not out.has(x):
					out.append(x)
				x = x.follow_up
				n += 1
	return out


func test_only_hell_gets_the_longer_times() -> void:
	for mode in 3:
		var leaps := _find(BossLevels.apply(FROG, mode), func(a: EnemyAttackData) -> bool: return a.leap and a.radius == 190.0)
		assert_int(leaps.size()).override_failure_message("오이당 뛰기 난이도 %d" % mode).is_greater_equal(1)
		for a: EnemyAttackData in leaps:
			assert_float(a.leap_lock).is_equal_approx(0.55 if mode == 2 else 0.45, 0.001)
			assert_float(a.windup).is_equal_approx(1.3, 0.001)
			assert_int(a.damage).is_equal(16)
		var reap := _find(BossLevels.apply(MANTIS, mode), func(a: EnemyAttackData) -> bool: return a.move_name == "대숲 낫질" and a.damage == 22)
		assert_int(reap.size()).is_equal(1)
		assert_float(reap[0].windup).is_equal_approx(0.7 if mode == 2 else 0.6, 0.001)
		for a: EnemyAttackData in _find(BossLevels.apply(CHAIN, mode), func(a: EnemyAttackData) -> bool: return a.resource_name == "chain_cut2"):
			assert_float(a.windup).is_equal_approx(0.7 if mode == 2 else 0.6, 0.001)
	assert_int(_find(BossLevels.apply(CHAIN, 2), func(a: EnemyAttackData) -> bool: return a.resource_name == "chain_cut2").size()).is_greater_equal(1)


## 늘려 둔 예고는 '내닫기 읽기'가 도로 줄이지 않는다 (독립 검토: 내닫은 뒤의 이어치기는 0.45초가 되어 늘린 뜻이 없었다). 다른 이어치기는 그대로 읽는다.
func test_reading_a_dash_does_not_take_the_time_back() -> void:
	var reap: EnemyAttackData = _find(BossLevels.apply(MANTIS, 2), func(a: EnemyAttackData) -> bool: return a.move_name == "대숲 낫질" and a.damage == 22)[0]
	assert_bool(BossFrameRead.keeps_tell(reap, 2)).is_true()
	assert_bool(BossFrameRead.keeps_tell(reap, 1)).is_false()
	assert_bool(BossFrameRead.keeps_tell(EnemyAttackData.new(), 2)).is_false()


## 광폭 새 기술 (지옥에만 나오는 같은 뛰기)은 BossLevels를 안 지나니 자료에 바로 적는다.
func test_the_frenzy_leap_matches() -> void:
	assert_str(FileAccess.get_file_as_string("res://data/enemies/frenzy_skill/oidang.tres")).contains("leap_lock = 0.55")


## 진짜로 멎는 때와 같은 때: 그림자가 마지막으로 움직인 틱에 딱.
func test_the_click_is_when_the_shadow_really_stops() -> void:
	var e := _enemy(0, _leap())
	var p: Player = auto_free(Player.new())
	add_child(p)
	p.set_physics_process(false)
	e.target = p
	p.global_position = Vector2(600, 0)
	EnemyLeap.start(e)
	e.attack._timer = 1.0
	var moved := -1
	var clicked := -1
	for i in 50:
		var was := e.global_position
		EnemyLeap.tick(e, 0.02)
		LockCue.tick(e)
		if e.global_position != was:
			moved = i
		if clicked < 0 and LockCue.since(e) >= 0.0:
			clicked = i
		e.attack._timer -= 0.02
		e.attack.age += 0.02
	assert_int(moved).is_greater(5)
	assert_int(clicked).is_equal(moved + 1)


## 게임이 대장 자료를 만드는 길은 고른 난이도를 넘긴다: 똑똑함 단계 (3장 어려움 = 4)를 넘기면 어려움도 지옥 값이 된다.
func test_the_game_passes_the_picked_difficulty() -> void:
	assert_str(FileAccess.get_file_as_string("res://scripts/game/stage_apply.gd")).contains("BossLevels.apply(boss, maxi(BossDraw.level_of(m), 0))")
	var hard_ch3 := SmartsLadder.get_default().smarts(1, 2)
	assert_int(hard_ch3).is_greater(2)  # 섞으면 드러나는 값


func test_seconds_never_get_shorter() -> void:
	assert_float(AttackLevelData.secs(PackedFloat32Array(), 2, 0.6)).is_equal(0.6)
	assert_float(AttackLevelData.secs(PackedFloat32Array([0, 0, 0.7]), 1, 0.6)).is_equal(0.6)
	assert_float(AttackLevelData.secs(PackedFloat32Array([0, 0, 0.7]), 2, 0.6)).is_equal_approx(0.7, 0.001)
	assert_float(AttackLevelData.secs(PackedFloat32Array([0, 0, 0.5]), 2, 0.6)).is_equal(0.6)


func _enemy(mode: int, d: EnemyAttackData) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = load("res://data/enemies/jurchen_soldier.tres")
	e.difficulty_mode = mode
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.attack.data = d
	e.attack.state = EnemyAttack.State.WINDUP
	e.attack._windup_total = 1.0
	e.attack.windup_serial = 7
	return e


func _leap() -> EnemyAttackData:
	var d := EnemyAttackData.new()
	d.damage = 10
	d.leap = true
	d.leap_lock = 0.4
	return d


## 세 난이도 모두 한 예고에 딱 한 번, 굳는 그 순간에.
func test_one_click_at_the_lock_on_every_difficulty() -> void:
	var heard: Array = []
	var fb: Feedback = auto_free(Feedback.new())
	add_child(fb)
	FeedbackAudio.probe = func(kind: StringName, _g: float, _p: float, _d: float, key: bool) -> void: heard.append([kind, key])
	for mode in 3:
		heard.clear()
		var e := _enemy(mode, _leap())
		for left: float in [0.9, 0.5, 0.41, 0.39, 0.3, 0.1]:
			e.attack._timer = left
			LockCue.tick(e)
			assert_int(heard.size()).override_failure_message("난이도 %d 남은 %.2f" % [mode, left]).is_equal(1 if left < 0.4 else 0)
		assert_array(heard[0]).is_equal([LockCue.SFX, true])
		e.attack.windup_serial += 1  # 다음 예고
		e.attack._timer = 0.2
		LockCue.tick(e)
		assert_int(heard.size()).is_equal(2)


func test_attacks_that_do_not_follow_have_no_lock() -> void:
	var d := EnemyAttackData.new()
	d.damage = 10
	assert_float(LockCue.lock_of(d)).is_equal(0.0)
	d.track = AttackTrackData.new()
	assert_float(LockCue.lock_of(d)).is_equal(d.track.lock)
	d.damage = 0
	assert_float(LockCue.lock_of(d)).is_equal(0.0)


func test_the_dot_is_loose_then_snaps_and_settles() -> void:
	assert_float(LockCue.dot_scale(-1.0)).is_equal(LockCue.LOOSE)
	assert_float(LockCue.dot_scale(LockCue.SNAP * 0.5)).is_equal_approx(LockCue.TIGHT, 0.01)
	assert_float(LockCue.dot_scale(1.0)).is_equal(1.0)


## 12-30 '올챙이 알 같은 동그라미': 뛰는 몸은 과녁 표시 없이 땅 그림자 하나 — 따라오는 동안 작고 옅게, 굳으면 바로 짙어지고 떨어질수록 커진다.
func test_the_hell_jump_shadow_darkens_at_the_lock_and_grows_to_the_ground() -> void:
	var follow := EnemyLeap.hell_shadow(-1.0, 0.0, 1.0)
	var locked := EnemyLeap.hell_shadow(LockCue.SNAP * 0.5, 0.2, 1.0)
	var land := EnemyLeap.hell_shadow(0.4, 1.0, 0.0)
	assert_float(locked.y).is_greater(follow.y * 2.0)
	assert_float(locked.x).is_greater(follow.x * 1.4)
	assert_float(land.x).is_greater(locked.x * 1.2)
	assert_float(land.y).is_equal(locked.y)


## 그 그림자는 지옥의 다치는 뛰기에만 (보통·어려움·땅굴·다치지 않는 걸음은 예전 그대로).
func test_only_harmful_hell_jumps_use_the_hell_shadow() -> void:
	for row: Array in [[0, 0, 10, false], [1, 0, 10, false], [2, 0, 10, true], [2, 1, 10, false], [2, 0, 0, false]]:
		var d := _leap()
		d.leap_style = row[1]
		d.damage = row[2]
		var e := _enemy(row[0], d)
		e.attack.tell_level = row[0]
		EnemyLeap.start(e)
		assert_bool(EnemyLeap.hell_told(e)).override_failure_message(str(row)).is_equal(row[3])


## 무리에 가려진 채 굳으면 붓 획도: 굳을 때 한 번 정하고, 그 뒤 무리가 흩어지거나 모여도 그대로. 다음 예고는 새로.
func test_the_crowd_is_judged_once_at_the_lock() -> void:
	var e := _enemy(2, _leap())
	e.attack.tell_level = 2
	EnemyLeap.start(e)
	var foes: Array[Enemy] = []
	for i in LeapFeelData.default().hell_crowd_n:
		var o := _enemy(2, EnemyAttackData.new())
		o.global_position = e.global_position + Vector2(30.0 * (i + 1), 0.0)
		foes.append(o)
	e.attack.target_point = e.global_position
	e.attack._timer = 0.5
	LockCue.tick(e)
	assert_bool(LockCue.crowded(e)).is_false()  # 굳기 전에는 그림자만
	e.attack._timer = 0.3
	LockCue.tick(e)
	assert_bool(LockCue.crowded(e)).is_true()
	foes[0].global_position += Vector2(900, 0)
	LockCue.tick(e)
	assert_bool(LockCue.crowded(e)).is_true()
	e.attack.windup_serial += 1
	assert_bool(LockCue.crowded(e)).is_false()
	LockCue.tick(e)  # 한 명 빠져 모자람
	assert_bool(LockCue.crowded(e)).is_false()


func test_the_aim_mark_has_no_disc_dot_or_ring_and_jumps_skip_it() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/combat/enemy_art.gd")
	var mark := src.substr(src.find("static func _slam_mark("))
	mark = mark.substr(0, mark.find("\n\n\n"))
	for bad: String in ["wash(", "DOT", "ring(", "stain("]:
		assert_bool(mark.contains(bad)).override_failure_message(bad).is_false()
	assert_int(src.find("if EnemyLeap.jumping(e) and not (EnemyLeap.hell_told(e) and LockCue.crowded(e)):")).is_between(1, src.find("_slam_mark(c, e.to_local"))


func test_the_dot_stands_where_it_will_hit() -> void:
	var e := _enemy(2, _leap())
	e.attack.target_point = Vector2(70, 30)
	assert_vector(LockCue.spot(e.attack)).is_equal(Vector2(70, 30))
	var band := EnemyAttackData.new()
	band.kind = EnemyAttackData.Kind.THRUST
	band.length = 200.0
	e.attack.data = band
	e.attack.aim_origin = Vector2(10, 0)
	e.attack.aim_dir = Vector2.RIGHT
	assert_vector(LockCue.spot(e.attack)).is_equal(Vector2(110, 0))
