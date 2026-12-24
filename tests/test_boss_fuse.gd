extends PilsalWindowRig
## 몸에 붙는 심지 (BossFuse, 소다 광폭 29): 내닫기 두 번이면 떨어지고, 안 떨치면 한 번 터지고, 손발은 그대로다.

const SODA := "res://data/enemies/tsushima_pirate_chief.tres"


func _hit(mode: int = 0) -> Enemy:
	var b := _open(load(SODA), false, false)
	b.difficulty_mode = mode
	player.cc_guard = CcGuard.new()
	b.attack.data = BossDebuff.fit_chain(b.data.boss_feel.frenzy_skill.attack_for(mode), mode)
	b.attack.state = EnemyAttack.State.RECOVER
	player.global_position = b.global_position + Vector2(0, 300)
	assert_bool(BossDebuff.land(b, b.attack.data, player)).is_true()
	return b


func _step(b: Enemy, n: int = 1) -> void:
	for i in n:
		now += DT
		player.global_position += player.compute_velocity(DT) * DT
		BossDebuff.tick(b)


func test_two_dashes_shake_it_off() -> void:
	player.dash.charges = 0
	var b := _hit()
	assert_int(player.dash.charges).is_greater_equal(2)
	var hp := player.health.current
	assert_bool(player.request_dash(Vector2.DOWN)).is_true()
	_step(b, 30)
	var f := BossDebuff.of(b) as BossFuse
	assert_object(f).is_not_null()
	assert_int(f.left_loops()).is_equal(1)
	assert_bool(player.request_dash(Vector2.UP)).is_true()
	_step(b)
	assert_object(BossDebuff.of(b)).is_null()
	assert_int(int(b.get_meta(BossDebuff.BROKEN, 0))).is_equal(1)
	assert_int(player.health.current).is_equal(hp)
	assert_bool(player.dash_started.is_connected(f._on_dash)).is_false()


func test_it_blows_up_once_when_it_burns_down() -> void:
	for mode in 3:
		var b := _hit(mode)
		var d := b.attack.data.debuff
		player.health.current = player.health.max
		player._hurt_cd = 0.0  # 앞 판의 맞은 뒤 무적이 남지 않게
		_step(b, int(d.seconds[mode] / DT) - 3)
		assert_object(BossDebuff.of(b)).is_not_null()
		assert_int(player.health.current).is_equal(player.health.max)
		_step(b, 8)
		assert_object(BossDebuff.of(b)).is_null()
		var lost := player.health.max - player.health.current
		assert_int(lost).is_between(1, ceili(player.health.max * d.blast_frac[mode]) + 1)
		_step(b, 60)
		assert_int(player.health.max - player.health.current).is_equal(lost)
		_drop()


## 맞은 뒤 무적이 터짐을 막아 주지 않는다. 내닫는 순간은 지킨다.
func test_being_hit_just_before_does_not_cancel_the_blast() -> void:
	var b := _hit(2)
	player._hurt_cd = 0.5
	var hp := player.health.current
	(BossDebuff.of(b) as BossFuse).until = now
	_step(b)
	assert_int(player.health.current).is_less(hp)


func test_hands_and_feet_stay_free() -> void:
	var b := _hit()
	_step(b, 5)
	assert_bool(player.hinder.locked()).is_false()
	assert_bool(player.hinder.walk_blocked()).is_false()
	player.move_input = Vector2.DOWN
	var from := player.global_position
	_step(b, 30)
	assert_float(player.global_position.distance_to(from)).is_greater(60.0)
	player.move_input = Vector2.ZERO


## 걷고 있어도 원 안이면 붙는다. 안 붙는 때는 앞선 제어 뒤의 버팀(CcGuard)이 남았을 때뿐 — 그래도 타는 맞는다 (촬영에서 안 붙던 까닭, 12-24).
func test_it_sticks_to_a_walking_hero_unless_the_guard_is_up() -> void:
	for guarded: bool in [false, true]:
		var b := _open(load(SODA), false, false)
		player.cc_guard = CcGuard.new()
		player._hurt_cd = 0.0
		player.health.current = player.health.max
		if guarded:
			assert_bool(player.cc_guard.take(null, 0.1, 3.0)).is_true()
		var d := b.data.boss_feel.frenzy_skill.attack
		player.global_position = b.global_position + Vector2(0, 300)
		player.move_input = Vector2.RIGHT
		b.attack.data = d
		b.attack.target_point = player.global_position
		b.attack.state = EnemyAttack.State.WINDUP
		for i in 12:  # 원 안에서 걷는 중
			player.global_position += player.compute_velocity(DT) * DT
		assert_bool(b.attack.contains(player.global_position)).is_true()
		var r := b.attack.strike(player)
		assert_int(r).is_equal(EnemyAttack.Result.HIT)
		assert_bool(BossDebuff.land(b, d, player)).is_equal(not guarded)
		assert_int(player.health.current).is_less(player.health.max)
		player.move_input = Vector2.ZERO
		_drop()


func test_a_dead_boss_takes_the_fuse_with_him() -> void:
	var b := _hit()
	var hp := player.health.current
	b.health.current = 0
	_step(b, 200)
	assert_object(BossDebuff.of(b)).is_null()
	assert_int(player.health.current).is_equal(hp)


func test_data_keeps_the_rules() -> void:
	var s := (load(SODA) as EnemyData).boss_feel.frenzy_skill
	var d := s.attack.debuff
	assert_int(d.kind).is_equal(BossDebuffData.Kind.FUSE)
	assert_float(d.seconds[0]).is_less_equal(2.5)
	assert_float(s.attack.windup).is_greater_equal(0.9)
	assert_float(d.hell_follow.windup).is_greater_equal(0.9)
	assert_str(d.word).is_not_empty()
