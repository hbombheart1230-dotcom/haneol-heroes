extends PilsalWindowRig
## 올가미로 끌고 달림 (BossDragRun, 갈로한 광폭 29): 대장이 달리고 영웅이 끌려간다, 대장 반대로 내달으면 끊긴다, 보통은 짧고 약하다.

const GALO := "res://data/enemies/boss_general.tres"


func _hit(mode: int = 0) -> Enemy:
	var b := _open(load(GALO), false, false)
	b.difficulty_mode = mode
	player.cc_guard = CcGuard.new()
	b.attack.data = BossDebuff.fit_chain(b.data.boss_feel.frenzy_skill.attack_for(mode), mode)
	b.attack.state = EnemyAttack.State.RECOVER
	player.global_position = b.global_position + Vector2(0, 260)
	assert_bool(BossDebuff.land(b, b.attack.data, player)).is_true()
	return b


## 한 틱: 대장과 영웅을 진짜 속도대로 옮긴다.
func _ride(b: Enemy, walls := false) -> void:
	now += DT
	if not walls:
		b.global_position += EnemySteer.busy(b) * DT
	player.global_position += player.compute_velocity(DT) * DT
	BossDebuff.tick(b)


func test_the_boss_runs_and_the_hero_is_dragged_behind() -> void:
	for mode in 3:
		var b := _hit(mode)
		var d := b.attack.data.debuff
		var boss_from := b.global_position
		var hero_from := player.global_position
		var secs := 0.0
		var most := 0.0
		while BossDebuff.of(b) and secs < 4.0:
			_ride(b)
			secs += DT
			most = maxf(most, player.global_position.distance_to(b.global_position))
		assert_float(secs).is_between(d.seconds[mode] - 0.05, d.seconds[mode] + 0.05)
		assert_float(b.global_position.distance_to(boss_from)).is_between(d.pull_px[mode] * 0.6, d.pull_px[mode] * 1.05)
		assert_float(player.global_position.distance_to(hero_from)).is_greater(d.pull_px[mode] * 0.45)
		assert_float(most).is_less(d.rope_px + d.stretch_px + 20.0)
		assert_int(int(b.get_meta(BossDebuff.BROKEN, 0))).is_equal(0)
		assert_object(BossDragRun.riding(b)).is_null()
		_drop()


func test_only_a_dash_away_from_the_boss_cuts_the_rope() -> void:
	var b := _hit()
	for i in 10:
		_ride(b)
	var away := (player.global_position - b.global_position).normalized()
	assert_bool(player.request_dash(-away)).is_true()
	for i in 30:  # 대장을 뚫고 반대쪽으로 나가도 안 끊긴다 (한 번에 한 번만 본다)
		_ride(b)
	assert_object(BossDebuff.of(b)).is_not_null()  # 대장 쪽으로는 안 끊긴다
	PlayerDash.cut(player)
	player.dash.charges = 1
	player._dash_dir = Vector2.ZERO
	away = (player.global_position - b.global_position).normalized()
	assert_bool(player.request_dash(away)).is_true()
	_ride(b)
	assert_object(BossDebuff.of(b)).is_null()
	assert_int(int(b.get_meta(BossDebuff.BROKEN, 0))).is_equal(1)
	assert_vector(player.hinder.drift()).is_equal(Vector2.ZERO)


func test_there_is_always_one_dash_to_get_out() -> void:
	player.dash.charges = 0
	_hit()
	assert_int(player.dash.charges).is_equal(1)


func test_walking_against_it_slows_the_boss() -> void:
	var gone: Array[float] = []
	for walk: float in [0.0, 1.0]:
		var b := _hit()
		var from := b.global_position
		for i in 60:
			player.move_input = (player.global_position - b.global_position).normalized() * walk
			_ride(b)
		gone.append(b.global_position.distance_to(from))
		player.move_input = Vector2.ZERO
		_drop()
	assert_float(gone[1]).is_less(gone[0])


func test_a_blocked_boss_turns_and_nothing_hangs() -> void:
	var b := _hit()
	for i in 200:
		_ride(b, true)
	assert_object(BossDebuff.of(b)).is_null()
	assert_vector(player.hinder.drift()).is_equal(Vector2.ZERO)


## 바로 앞에서 대장 쪽으로 내달아 뚫고 지나가도 안 끊긴다.
func test_dashing_through_the_boss_does_not_cut_it() -> void:
	var b := _hit()
	player.global_position = b.global_position + Vector2(0, 110)
	assert_bool(player.request_dash(Vector2.UP)).is_true()
	for i in 20:
		_ride(b)
	assert_object(BossDebuff.of(b)).is_not_null()


func test_data_keeps_the_rules() -> void:
	var s := (load(GALO) as EnemyData).boss_feel.frenzy_skill
	var d := s.attack.debuff
	assert_int(d.kind).is_equal(BossDebuffData.Kind.DRAG)
	assert_float(d.seconds[0]).is_less_equal(2.0)
	assert_float(s.attack.windup).is_greater_equal(0.9)
	assert_float(d.hell_follow.windup).is_greater_equal(0.9)
	assert_str(d.word).is_not_empty()
