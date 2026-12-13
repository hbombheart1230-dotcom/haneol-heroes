extends GdUnitTestSuite
## 솟기·뛰기 한 동작 (EnemyLeap, boss_identity_options.md): 예고 동안 몸이 숨고 먹 그림자가 영웅을 따라가다 끝에 멈추고,
## 그 자리에 나타나며 내려친다. 숨은 동안은 맞지 않고, 예고가 끊기면 바로 원래대로. 초충도 개구리 '땅굴 솟기'가 처음 쓴다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const FROG := preload("res://data/enemies/cc_frog.tres")

var player: Player


func before_test() -> void:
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


func _frog() -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = FROG
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.target = player
	e.global_position = Vector2.ZERO
	return e


func test_burrow_shadow_is_ink() -> void:
	var d := _burrow()
	assert_int(d.leap_style).is_equal(EnemyAttackData.LeapStyle.BURROW)
	assert_float(d.leap_shadow_color.r).is_less(0.3)  # 먹 (빨강 아님)


func test_hides_follows_locks_then_lands() -> void:
	var e := _frog()
	var d := _burrow()
	e.attack.data = d
	player.global_position = Vector2(0, 600)
	assert_bool(e.attack.begin_windup(e.global_position, player)).is_true()
	EnemyActions.on_windup(e)
	assert_bool(EnemyLeap.is_hidden(e)).is_true()
	assert_bool(e.health.damageable).is_false()  # 숨은 동안 안 맞음
	EnemyLeap.tick(e, 0.5)
	assert_float(e.global_position.y).is_equal_approx(d.leap_follow_speed * 0.5, 1.0)  # 영웅 쪽으로 그 빠르기
	assert_vector(e.attack.target_point).is_equal(e.global_position)  # 내려칠 자리 = 그림자
	e.attack._timer = d.leap_lock * 0.5  # 끝 몫: 멈춤
	var at := e.global_position
	EnemyLeap.tick(e, 0.5)
	assert_vector(e.global_position).is_equal(at)
	EnemyLeap.land(e)
	await get_tree().process_frame
	assert_bool(EnemyLeap.is_hidden(e)).is_false()
	assert_bool(e.health.damageable).is_true()


func test_cut_windup_restores_at_once() -> void:
	var e := _frog()
	e.attack.data = _burrow()
	player.global_position = Vector2(0, 600)
	assert_bool(e.attack.begin_windup(e.global_position, player)).is_true()
	EnemyActions.on_windup(e)
	e.attack.cancel()  # 기절 등으로 예고가 끊김
	EnemyLeap.tick(e, 0.016)
	await get_tree().process_frame
	assert_bool(EnemyLeap.is_hidden(e)).is_false()
	assert_bool(e.health.damageable).is_true()


func test_other_attacks_do_not_leap() -> void:
	var e := _frog()
	for a: EnemyAttackData in FROG.patterns:
		if not a.leap:
			e.attack.data = a
			break
	player.global_position = Vector2(0, 100)
	e.attack.begin_windup(e.global_position, player)
	EnemyActions.on_windup(e)
	assert_bool(EnemyLeap.is_hidden(e)).is_false()


## 따라가는 동안 일찍 빠져나가도 '피함'이 굳지 않는다 — 피하기는 멈춘 뒤부터 (독립 검토 40dc9dbb).
func test_early_dash_out_does_not_count_as_evade() -> void:
	var e := _frog()
	e.attack.data = _burrow()
	player.global_position = Vector2(0, 600)
	assert_bool(e.attack.begin_windup(e.global_position, player)).is_true()
	EnemyActions.on_windup(e)
	e.attack._evaded = true  # 일찍 대시로 빠져나갔다고 치자
	EnemyLeap.tick(e, 0.1)
	assert_bool(e.attack._evaded).is_false()  # 따라가는 동안엔 지워짐


## 기절·멈춤 중엔 그림자도 멈춘다 (예고 시간도 멈추니).
func test_stun_pauses_the_shadow() -> void:
	var e := _frog()
	e.attack.data = _burrow()
	player.global_position = Vector2(0, 600)
	assert_bool(e.attack.begin_windup(e.global_position, player)).is_true()
	EnemyActions.on_windup(e)
	e._stun_left = 1.0
	var at := e.global_position
	EnemyLeap.tick(e, 0.5)
	assert_vector(e.global_position).is_equal(at)


func after_test() -> void:
	EnemyAttack.active_windups = 0
