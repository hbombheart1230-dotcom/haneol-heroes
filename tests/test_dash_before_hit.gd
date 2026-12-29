extends GdUnitTestSuite
## 맞기 전에 누른 내닫기는 늘 피한 것이다 (37, 사용자 기록 '맞고 0.02초 안에 내닫기 46번'): 1·2·5틱 앞에 누르고, 그 틱에 타격.
## 칼이 박힌 멈춤(BladeBite)만 내닫기를 쥐고 있다가 그 사이 맞았다 → 맞을 참이면 바로 내보낸다.
## 둘째 묶음: 늦은 회피 봐주기(LateDodge) 뒤에 이어진 타.

const CHASER := preload("res://data/enemies/chaser.tres")
const DT := 1.0 / 60.0

var player: Player
var evades := 0
var _t := 100.0


func before_test() -> void:
	GameTime.reset_all()
	EnemyAttack.active_windups = 0
	evades = 0
	_t = 100.0
	LateDodge.clock = func() -> Array: return [_t, DT]
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.evaded.connect(func() -> void: evades += 1)


func after_test() -> void:
	LateDodge.clock = Callable()
	GameTime.reset_all()
	EnemyAttack.active_windups = 0


func _aimed() -> EnemyAttack:
	var a := EnemyAttack.new(CHASER.attack, 0.0)
	a.begin_windup(player.global_position + Vector2(-30, 0), player)
	return a


func _tick() -> void:
	_t += DT
	PlayerMove.compute(player, DT)
	player.apply_contact_damage(DT, 0)


## 상태를 만든다.
func _put(state: String) -> void:
	match state:
		"평타 중":
			player._swing_mult = 0.35
			player._swing_left = 0.4
		"기술 중":
			player.walk_locked = true
		"칼 박힘":
			assert_bool(player.bite.start(BladeBiteData.new(), 0.1)).is_true()
		"맞는 순간 멈춤 중":
			player._hurt_cd = 0.0
			GameTime.stop_world(get_tree(), 0.06, 0.05, 0.0, false, 0.0, &"hero_hurt")


func test_a_dash_pressed_before_the_hit_is_a_dodge() -> void:
	for state: String in ["서 있음", "평타 중", "기술 중", "칼 박힘", "맞는 순간 멈춤 중"]:
		for ticks: int in [0, 1, 2, 5]:
			before_test()
			var hp := player.health.current
			var a := _aimed()
			_put(state)
			var why := "%s %d틱 앞" % [state, ticks]
			assert_bool(player.request_dash(Vector2.UP)).override_failure_message(why).is_true()
			for i in ticks:
				_tick()
			var r := EnemyAttackPhase.land(a, player)
			assert_int(r).override_failure_message(why).is_equal(EnemyAttack.Result.EVADED)
			assert_int(player.health.current).override_failure_message(why).is_equal(hp)
			assert_int(evades).override_failure_message(why).is_equal(1)
			assert_int(player.dash.charges).override_failure_message(why).is_equal(player.dash.max_charges - 1)


func test_other_blows_also_let_the_held_dash_out() -> void:
	player.bite.start(BladeBiteData.new(), 0.1)
	player.request_dash(Vector2.UP)
	assert_bool(player.is_dashing()).is_false()
	assert_bool(player.apply_hit(5, &"arrow")).is_false()
	assert_bool(player.is_dashing()).is_true()
	before_test()
	player.bite.start(BladeBiteData.new(), 0.1)
	player.request_dash(Vector2.UP)
	assert_bool(player.apply_contact_damage(DT, 20)).is_false()
	assert_bool(player.is_dashing()).is_true()


func test_a_bite_without_a_press_changes_nothing() -> void:
	player.bite.start(BladeBiteData.new(), 0.1)
	assert_int(EnemyAttackPhase.land(_aimed(), player)).is_equal(EnemyAttack.Result.HIT)
	assert_bool(player.is_dashing()).is_false()


## 봐준 뒤 내닫는 동안 둘째 타는 제때 피한 것과 같고, 내닫기가 끝난 뒤 또 맞으면 그대로 맞는다 (칸을 더 써야만 또 봐준다).
func test_a_second_blow_after_forgiveness() -> void:
	player.dash.charges = 1
	var hp := player.health.current
	var a := _aimed()
	var b := _aimed()
	assert_int(EnemyAttackPhase.land(a, player)).is_equal(EnemyAttack.Result.HIT)
	_tick()
	player.request_dash(Vector2.UP)
	assert_int(player.health.current).is_equal(hp)
	_tick()
	assert_int(EnemyAttackPhase.land(b, player)).is_equal(EnemyAttack.Result.EVADED)
	assert_int(player.health.current).is_equal(hp)
	while player.is_dashing() or player.is_invulnerable():
		_tick()
	for i in 20:
		_tick()
	player.dash.charges = 0
	assert_int(EnemyAttackPhase.land(_aimed(), player)).is_equal(EnemyAttack.Result.HIT)
	var after := player.health.current
	assert_int(after).is_less(hp)
	_tick()
	assert_bool(player.request_dash(Vector2.UP)).is_false()
	assert_int(player.health.current).is_equal(after)


func test_veil_lets_go_when_the_second_blow_is_forgiven() -> void:
	GameTime.film_ms = 5000
	var cue := HurtCue.attach(self, player)
	cue.show_hit(false)
	GameTime.film_ms += 450
	cue.show_hit(false)
	player.hurt_undone.emit()
	GameTime.film_ms += int(cue.data.fade * 1000.0) + 20
	assert_float(cue.veil_now()).is_equal(0.0)
	cue.free()
	GameTime.film_ms = -1
