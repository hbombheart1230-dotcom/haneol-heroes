extends PilsalWindowRig
## 넓은 미끄러운 바닥 (WetDeck, 구루시마 광폭 "갑판 덮는 파도" 27): 띠에서 번지고, 마른 자리는 안 미끄럽고, 내닫기는 그대로,
## 필살이 시작되면 마른다. 난이도와 지옥의 겹치는 수는 디버프 틀(BossDebuff.fit_chain) 그대로.

const KURU := "res://data/enemies/myeongnyang_kurushima.tres"


func _wave(mode: int) -> EnemyAttackData:
	var s := (load(KURU) as EnemyData).boss_feel.frenzy_skill
	return BossDebuff.fit_chain(s.attack_for(mode), mode)


func _lay(b: Enemy, mode: int = 0) -> WetDeck:
	b.difficulty_mode = mode
	var a := _wave(mode)
	var f := SlipField.lay(b, a.debuff, Vector2.ZERO, Vector2.DOWN, a.length, a.width) as WetDeck
	f.set_physics_process(false)
	return f


func test_wave_spreads_and_leaves_dry_spots() -> void:
	var b := _open(load(KURU), false, false)
	player.global_position = Vector2(0, 400)
	var f := _lay(b)
	assert_object(f).is_not_null()
	assert_int(f.spots.size()).is_equal(3)
	assert_bool(f.covers(Vector2(0, 400))).is_false()  # 물마루가 아직 안 닿음
	for i in 40:
		f._physics_process(DT)
	assert_bool(f.covers(Vector2(0, 400))).is_true()
	assert_bool(f.covers(Vector2(300, 700))).is_true()  # 맞는 띠 밖까지 번졌다
	assert_bool(f.covers(Vector2(500, 700))).is_false()
	for s in f.spots:
		var at := f.to_global(Vector2(s.x, s.y))
		assert_bool(f.covers(at)).is_false()
		assert_float(absf(s.y) - s.z).is_greater_equal(_wave(0).width * 0.5)  # 마른 자리는 파도가 치는 띠 밖
	assert_float(f.nearest_dry(player.global_position).distance_to(player.global_position)).is_less(260.0)  # 비킨 걸음이 닿는 곳
	f.free()
	_drop()


func test_walk_slides_but_the_dash_answers() -> void:
	var b := _open(load(KURU), false, false)
	player.global_position = Vector2(0, 600)
	var f := _lay(b)
	f._t = 1.0
	player.move_input = Vector2.DOWN
	for i in 20:
		f._physics_process(DT)
		player.compute_velocity(DT)
	assert_bool(player.hinder.slipping()).is_true()
	assert_float(player.walk_velocity().length()).is_greater(player.move_speed * 0.8)  # 느려지지 않는다
	player.move_input = Vector2.ZERO
	f._physics_process(DT)
	player.compute_velocity(DT)
	assert_float(player.walk_velocity().length()).is_greater(player.move_speed * 0.6)  # 서려 해도 밀려간다
	assert_bool(player.request_dash(Vector2.LEFT)).is_true()
	assert_bool(player.is_dashing()).is_true()
	assert_float(player.compute_velocity(DT).normalized().dot(Vector2.LEFT)).is_greater(0.99)
	f.free()
	_drop()


func test_dries_when_the_pilsal_starts_or_the_boss_falls() -> void:
	var b := _open(load(KURU), false, false)
	for how in 2:
		BossBigBeat.of(b).state = BossBigBeat.State.WAIT
		var f := _lay(b)
		f._physics_process(DT)
		assert_float(f.left).is_greater(1.5)
		if how == 0:
			BossBigBeat.of(b).state = BossBigBeat.State.FIGHT
		else:
			b.health.current = 0
		f._physics_process(DT)
		assert_float(f.left).is_less_equal(SlipField.DRY * 0.5)
		f.free()
	_drop()


func test_difficulty_and_the_hell_overlap() -> void:
	for mode in 3:
		var a := _wave(mode)
		assert_float(a.windup).is_greater_equal(0.9)
		assert_object(a.follow_up).override_failure_message("난이도 %d" % mode).is_equal(a.debuff.hell_follow if mode == 2 else null)
	var d := _wave(0).debuff
	assert_float(BossDebuffData.at(d.seconds, 0)).is_less_equal(2.5)  # 보통은 짧게
	assert_float(BossDebuffData.at(d.slip, 0)).is_less(BossDebuffData.at(d.slip, 1))
	assert_float(d.hell_follow.windup).is_greater_equal(0.9)
	assert_str(d.word).is_not_empty()


func test_the_frenzy_wave_lays_the_floor() -> void:
	FrenzyRoll.override = FrenzyRoll.legacy()
	var b := _open(load(KURU), false, false)
	BossBigBeat.of(b).clock.pending = false
	_hurt_to(b, 0.5)
	for i in 1200:
		_step(b)
		BossBigBeat.of(b).clock.pending = false
		if BossDebuff.floor_of(b):
			break
	assert_object(BossDebuff.floor_of(b) as WetDeck).is_not_null()
	_drop()
	FrenzyRoll.override = null
	BossSim.reset_globals()


## 이만주 "땅 얼리기": 내려찍은 자리에서 둥글게 번지고, 밖은 안 미끄럽고, 필살이 시작되면 걷힌다. 지옥만 먼 돌진이 겹친다.
func test_ice_spreads_from_the_slam_and_clears_for_the_pilsal() -> void:
	var d := load("res://data/enemies/four_garrisons_chief.tres") as EnemyData
	var b := _open(d, false, false)
	for mode in 3:
		var a := BossDebuff.fit_chain(d.boss_feel.frenzy_skill.attack_for(mode), mode)
		assert_float(a.windup).is_greater_equal(0.9)
		assert_object(a.follow_up).is_equal(a.debuff.hell_follow if mode == 2 else null)
	var s := BossFrenzySkill.built(d.boss_feel.frenzy_skill, b)
	b.attack.data = s
	b.attack.target_point = Vector2(100, 200)
	BossDebuff.on_result(b, false)
	var f := BossDebuff.floor_of(b) as IceSheet
	assert_object(f).is_not_null()
	f.set_physics_process(false)
	assert_vector(f.global_position).is_equal(Vector2(100, 200))
	var small := f.radius_now()
	for i in 40:
		f._physics_process(DT)
	assert_float(f.radius_now()).is_greater(small + 100.0)
	assert_bool(f.covers(Vector2(100, 500))).is_true()
	assert_bool(f.covers(Vector2(100, 545))).is_false()
	player.global_position = Vector2(100, 300)
	f._physics_process(DT)
	assert_bool(player.hinder.slipping()).is_true()
	BossBigBeat.of(b).state = BossBigBeat.State.FIGHT
	f._physics_process(DT)
	assert_float(f.left).is_less_equal(SlipField.DRY * 0.5)
	f.free()
	_drop()


## 필살이 걸려 기다리는 동안(시계가 찼지만 아직 시작 전)에는 걷히지 않는다 (통합 검토 12-24).
func test_a_waiting_pilsal_does_not_clear_the_floor() -> void:
	var b := _open(load(KURU), false, false)
	var bb := BossBigBeat.of(b)
	bb.state = BossBigBeat.State.WAIT
	bb.clock.pending = true
	bb.clock.gap_left = 0.0
	assert_bool(BossBigBeat.active(b)).is_false()
	var f := _lay(b)
	var full := f.left
	f._physics_process(DT)
	assert_float(f.left).is_equal_approx(full - DT, 0.001)
	f.free()
	_drop()


## 갑판 가장자리: 마른 자리가 걸을 수 없는 곳에 남지 않는다.
func test_dry_spots_stay_on_the_deck_at_its_edge() -> void:
	var b := _open(load(KURU), false, false)
	player.global_position = Vector2(-60, 500)
	sp.walk_area = PackedVector2Array([Vector2(-120, -200), Vector2(420, -200), Vector2(420, 640), Vector2(-120, 640)])
	var f := _lay(b)
	assert_int(f.spots.size()).is_equal(3)
	for s in f.spots:
		var at := f.to_global(Vector2(s.x, s.y))
		assert_bool(WalkArea.contains(sp.walk_area, at)).override_failure_message(str(at)).is_true()
		f._t = 2.0
		assert_bool(f.covers(at)).is_false()
	assert_bool(WalkArea.contains(sp.walk_area, f.nearest_dry(player.global_position))).is_true()
	f.free()
	sp.walk_area = PackedVector2Array()
	_drop()
