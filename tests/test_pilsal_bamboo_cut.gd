extends PilsalWindowRig
## 죽림공 '지금 베어라!' (사용자 12-23 기꺾 당위성): 낫이 박히면 2초 안에 대숲을 손으로 한 번 쳐야 대나무가 쓰러져 덮치고 기꺾. 안 치면 낫을 빼고 이어 싸운다.

var caster: SkillCaster


func _stuck() -> Enemy:
	if caster == null:
		caster = SkillCaster.new()
		caster.name = "SkillCaster"
		caster.kit = player.hero.kit
		caster.player = player
		player.add_child(caster)
		caster.set_process(false)
		caster.set_physics_process(false)
	caster.hand_at = -INF
	var b := _open(load("res://data/enemies/chochungdo2_mantis.tres") as EnemyData)
	var a := PilsalLureAnswer.of(b)
	for i in 60 * 9:
		if a.bitten:
			break
		player.global_position = PilsalLureAnswer.hide_at(a.home, a.spots[0], a.data)
		_step(b)
	assert_bool(a.bitten).is_true()
	return b


func _wait_state(b: Enemy, secs: float) -> void:
	_step(b, roundi(secs / DT))


func test_one_hit_drops_the_bamboo_and_breaks_him() -> void:
	var b := _stuck()
	var a := PilsalLureAnswer.of(b)
	_wait_state(b, 0.6)
	assert_bool(b.has_meta(BossFrame.GROGGY)).is_false()  # 박힌 것만으로는 아직
	assert_bool(BossPilsalAnswer.answering(b)).is_true()
	caster.hand_at = now
	_step(b, 2)
	assert_float(a.cut_at).is_less(INF)
	assert_bool(b.has_meta(BossFrame.GROGGY)).is_false()  # 쓰러지는 중
	_wait_state(b, a.data.lure_fall_time + 0.1)
	assert_bool(b.has_meta(BossFrame.GROGGY)).is_true()
	assert_int(int(b.get_meta(BossPilsalAnswer.OK, 0))).is_equal(1)
	_drop()


## 안 베면: 기꺾도, 반드시 맞는 타도, 쓰러짐 창도 없이 평소 싸움으로. 다시 걸리지도 않는다.
func test_not_cutting_just_goes_on() -> void:
	var b := _stuck()
	var n := int(b.get_meta(BossBigBeat.COUNT, 0))
	var hp := player.health.current
	_wait_state(b, 2.2)
	assert_bool(BossPilsalAnswer.answering(b)).is_false()
	assert_object(PilsalLureAnswer.of(b)).is_null()
	assert_bool(b.has_meta(BossFrame.GROGGY)).is_false()
	assert_bool(b.has_meta(BossPilsalAnswer.MUST_HIT)).is_false()
	assert_bool(b.has_meta(BossPilsalAnswer.SURE)).is_false()
	assert_int(BossBigBeat.of(b).state).is_equal(BossBigBeat.State.WAIT)
	assert_int(int(b.get_meta(BossPilsalAnswer.OK, 0)) + int(b.get_meta(BossPilsalAnswer.FAIL, 0))).is_equal(0)
	assert_int(player.health.current).is_equal(hp)
	var from := b.attack.strikes
	player.global_position = b.global_position + Vector2(0, 110)
	_wait_state(b, 6.0)
	assert_int(b.attack.strikes).is_greater(from)  # 다시 싸운다
	assert_int(int(b.get_meta(BossBigBeat.COUNT, 0))).is_equal(n)
	_drop()


## 박히기 전에 치던 손, 멀리서 친 손은 벤 것이 아니다.
func test_only_a_fresh_hit_beside_it_counts() -> void:
	var b := _stuck()
	var a := PilsalLureAnswer.of(b)
	caster.hand_at = a.bite_at - 0.02
	_step(b, 3)
	assert_float(a.cut_at).is_equal(INF)
	player.global_position = a.spots[a.caught] + Vector2(0, a.data.lure_cut_px + 40.0)
	caster.hand_at = now
	_step(b, 2)
	assert_float(a.cut_at).is_equal(INF)
	_drop()


## 박힌 동안 66%·50%를 넘어도 베는 창은 끊기지 않고, 넘김은 그 뒤에.
func test_crossing_a_line_while_stuck_waits() -> void:
	var b := _stuck()
	_hurt_to(b, 0.6)
	_wait_state(b, 0.5)
	assert_object(PilsalLureAnswer.of(b)).is_not_null()
	assert_float(b.phase_invuln).is_equal(0.0)
	var crossed := false
	for i in roundi(4.0 / DT):
		_step(b)
		crossed = crossed or b.phase_invuln > 0.0
	assert_bool(crossed).is_true()  # 정말 넘어갔다 (phase_index는 미루는 동안에도 먼저 오른다)
	assert_bool(b.has_meta(BossPhases.PENDING)).is_false()
	_drop()


## 가장 늦게 숨고 가장 늦게 베어도 필살이 저절로 접히기 전에 끝난다.
func test_the_latest_cut_still_fits() -> void:
	var d := load("res://data/enemies/chochungdo2_mantis.tres") as EnemyData
	var a := d.boss_feel.frame.pilsal_answer
	var worst := a.time_for(0) + a.lure_stand + a.lure_dash + a.lure_cut_time + a.lure_fall_time
	assert_float(worst).is_less(a.time_for(0) + d.boss_feel.big_beat.max_wait - 0.3)


## 쓰러져 있는 동안 누른 것은 벤 것이 아니다.
func test_a_tap_while_knocked_down_does_not_cut() -> void:
	var b := _stuck()
	var a := PilsalLureAnswer.of(b)
	_wait_state(b, 0.4)
	player.knock.phase = 2  # DOWN
	assert_bool(player.knock.active()).is_true()
	caster.hand_at = now
	_step(b, 2)
	assert_float(a.cut_at).is_equal(INF)
	player.knock.phase = 0
	caster.hand_at = now
	_step(b, 2)
	assert_float(a.cut_at).is_less(INF)
	_drop()
