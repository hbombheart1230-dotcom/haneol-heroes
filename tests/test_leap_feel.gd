extends GdUnitTestSuite
## 뛰기·땅굴 공통 (LeapFeelData, 사용자 12-08 "땅굴파기와 점프 공격"): 동시 예고 상한 2, 땅굴은 따라가는 동안 예고를 숨기고
## 흙 둔덕 자취만 남기다 끝에서 빨강 테두리, 자취는 간격마다 남고 옅어져 사라진다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const FROG := preload("res://data/enemies/cc_frog.tres")

var player: Player


func before_test() -> void:
	EnemyLeap.live = 0
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)


## 땅굴 솟기 한 수 (옛 개구리 장군 Fr_burrow 값). 오이당은 기술 4개(메인 12-13)로 땅굴을 뺐으니 동작 시험은 제 데이터로.
func _burrow() -> EnemyAttackData:
	var a := EnemyAttackData.new()
	a.kind = EnemyAttackData.Kind.SLAM
	a.anim = &"attack"
	a.live_anim = &"l1_attack"
	a.trigger_range = 700.0
	a.windup = 1.6
	a.radius = 140.0
	a.damage = 25
	a.cooldown = 2.4
	a.recovery = 1.4
	a.bypass_cap = true
	a.leap = true
	a.leap_style = EnemyAttackData.LeapStyle.BURROW
	a.leap_lock = 0.4
	a.leap_follow_speed = 360.0
	return a


## 개구리 땅굴을 졸병처럼 (is_boss 끔) 쓰는 적.
func _digger() -> Enemy:
	var d := FROG.duplicate() as EnemyData
	d.is_boss = false
	d.boss_feel = null
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = d
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.target = player
	e.global_position = Vector2.ZERO
	e.attack.data = _burrow()
	return e


func test_data_defaults() -> void:
	var f := LeapFeelData.default()
	assert_int(f.max_at_once).is_equal(2)
	assert_float(f.burrow_tell_show).is_greater_equal(0.6)  # 예고는 0.6초 이상 읽힘


func test_cap_two_at_once() -> void:
	var leap := _burrow()
	var plain := EnemyAttackData.new()
	assert_bool(EnemyLeap.can_start(leap)).is_true()
	EnemyLeap.live = 2
	assert_bool(EnemyLeap.can_start(leap)).is_false()
	assert_bool(EnemyLeap.can_start(plain)).is_true()  # 다른 공격은 상관없음


func test_begin_windup_refuses_third_leap() -> void:  # 모든 시작 길(북 사격 따라붙기·밀려 돌아오기 등)이 지나는 곳 (독립 검토)
	var e := _digger()
	player.global_position = Vector2(0, 600)
	EnemyLeap.live = 2
	assert_bool(e.attack.begin_windup(e.global_position, player)).is_false()
	assert_int(e.attack.state).is_equal(EnemyAttack.State.READY)
	EnemyLeap.live = 1
	assert_bool(e.attack.begin_windup(e.global_position, player)).is_true()


func test_live_counts_start_and_land() -> void:
	var e := _digger()
	player.global_position = Vector2(0, 600)
	assert_bool(e.attack.begin_windup(e.global_position, player)).is_true()
	EnemyActions.on_windup(e)
	assert_int(EnemyLeap.live).is_equal(1)
	EnemyLeap.land(e)
	assert_int(EnemyLeap.live).is_equal(0)
	await get_tree().process_frame
	assert_int(EnemyLeap.live).is_equal(0)  # 나무에서 빠질 때 두 번 빼지 않음


func test_freed_while_hidden_uncounts() -> void:
	var e := _digger()
	player.global_position = Vector2(0, 600)
	e.attack.begin_windup(e.global_position, player)
	EnemyActions.on_windup(e)
	assert_int(EnemyLeap.live).is_equal(1)
	e.free()
	assert_int(EnemyLeap.live).is_equal(0)


func test_burrow_tell_hidden_until_near_end() -> void:
	var e := _digger()
	player.global_position = Vector2(0, 600)
	e.attack.begin_windup(e.global_position, player)
	EnemyActions.on_windup(e)
	var f := LeapFeelData.default()
	e.attack._timer = f.burrow_tell_show + 0.5
	assert_bool(EnemyLeap.tell_hidden(e)).is_true()  # 따라가는 동안: 자취만
	e.attack._timer = f.burrow_tell_show * 0.5
	assert_bool(EnemyLeap.tell_hidden(e)).is_false()  # 끝: 빨강 테두리


func test_boss_burrow_keeps_tell() -> void:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = FROG
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.target = player
	e.attack.data = _burrow()
	player.global_position = Vector2(0, 600)
	e.attack.begin_windup(e.global_position, player)
	EnemyActions.on_windup(e)
	e.attack._timer = 5.0
	assert_bool(EnemyLeap.tell_hidden(e)).is_false()  # burrow_tell_late_boss 끔: 우두머리는 예전대로


func test_dig_line_from_entry_and_left_on_ground() -> void:  # 12-09 Codex: 땅굴 = 들어간 자리부터 긴 금 한 줄
	var e := _digger()
	player.global_position = Vector2(0, 2000)
	var start := e.global_position
	e.attack.begin_windup(e.global_position, player)
	EnemyActions.on_windup(e)
	var s := EnemyLeap.of(e)
	assert_vector(s._dig_from).is_equal(start)
	e.global_position += Vector2(0, 200)
	var parent := e.get_parent()
	var before := parent.get_children().filter(func(c: Node) -> bool: return c is CrackMark).size()
	s._restore()
	var lines := parent.get_children().filter(func(c: Node) -> bool: return c is CrackMark and (c as CrackMark).line_to != Vector2.ZERO)
	assert_int(lines.size()).is_greater_equal(1)
	assert_vector((lines[0] as CrackMark).line_to).is_equal(Vector2(0, 200))
	assert_int(parent.get_children().filter(func(c: Node) -> bool: return c is CrackMark).size()).is_greater(before)


func after_test() -> void:
	EnemyAttack.active_windups = 0
	EnemyLeap.live = 0


func test_reset_clears_live_count() -> void:  # 통합 18.8 Codex: 판 시작·BossSim이 남은 셈을 비운다
	EnemyLeap.live = 3
	BossSim.reset_globals()
	assert_int(EnemyLeap.live).is_equal(0)
	assert_str(FileAccess.get_file_as_string("res://scripts/game/main.gd")).contains("EnemyLeap.reset()")
