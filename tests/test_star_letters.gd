extends CardsV4Rig
## 세종 짝패 '별이 된 글자' (32): 별자리가 다 이어지면 큰 글자 셋이 한 박자에 하나씩 찍히고 떠올라 별이 된다. 끝 글자는 가장 센 적, 한 적은 한 번만, 3초에 한 번.

const SJ := preload("res://data/heroes/sejong.tres")
const DT := 1.0 / 60.0

var _clock := 0.0


func before_test() -> void:
	super.before_test()
	_clock = 100.0
	EnemyAttack.clock = func() -> float: return _clock


func after_test() -> void:
	EnemyAttack.clock = Callable()
	super.after_test()
	for n in get_children():
		if n is StarLettersFx:
			n.free()


func _eff() -> SynergyStarLetters:
	return player.hero.upgrade_pool.synergies.filter(func(s: SynergyDef) -> bool: return s.id == &"sj_pair_letters")[0].effect


## 성좌진을 놓은 셈 (별자리는 막 다 이어졌다). 별은 영웅 위쪽 네 자리.
func _cast(foes: Array, cards := {}) -> SynergyStarLetters.LettersRun:
	var rb := _build(SJ, cards)
	enemies.clear()
	for f in foes:
		_foe(f[0], f[1])
	var s := rb.hero.kit.charge as ConstellationSkill
	ctx.skill = s
	var run := _eff().on_cast(ctx, 1.0) as SynergyStarLetters.LettersRun
	run.chain = ConstellationSkill.StarChainRun.new(s, ctx, PackedVector2Array([Vector2(-150, -80), Vector2(120, -160), Vector2(-80, -260), Vector2(100, -300)]), true, 1.0)
	return run


func _finish(run: SynergyStarLetters.LettersRun) -> void:
	run.chain.next = run.chain.pts.size()


func _spin(run: SynergyStarLetters.LettersRun, secs: float) -> void:
	for i in ceili(secs / DT):
		run.tick(DT)
		if is_instance_valid(run.fx) and not run.fx.is_queued_for_deletion():
			run.fx.set_physics_process(false)
			run.fx._physics_process(DT)


func _until_called(run: SynergyStarLetters.LettersRun) -> StarLettersFx:
	_finish(run)
	for i in 300:
		if run.fx == null:
			_spin(run, DT)
	return run.fx


func _n(i: int) -> int:
	return int(enemies[i].get_meta(&"n"))


func test_letters_wait_for_the_whole_constellation() -> void:
	var run := _cast([[Vector2(0, -200), BOSS]])
	_spin(run, 2.0)
	assert_object(run.fx).is_null()
	assert_object(_until_called(run)).is_not_null()
	assert_int(run.fx.spots.size()).is_equal(3)


func test_one_letter_a_beat_and_the_last_on_the_strongest() -> void:
	var run := _cast([[Vector2(-70, -340), SOLDIER], [Vector2(0, -200), UnframedBoss.of(BOSS)], [Vector2(68, -340), SOLDIER]])
	var fx := _until_called(run)
	assert_object(fx.foe).is_same(enemies[1])
	assert_vector(fx.spots[2]).is_equal_approx(enemies[1].global_position, Vector2.ONE)
	var beats := []
	while fx.struck < 3 and beats.size() < 200:
		_spin(run, DT)
		beats.append(fx.struck)
	for n in [1, 2]:
		assert_int(beats.count(n)).is_between(roundi(run.eff.beat * 60.0) - 2, roundi(run.eff.beat * 60.0) + 2)
	for i in 3:
		assert_int(_n(i)).is_equal(1)
	assert_int(int(enemies[1].get_meta(&"raw"))).is_equal(roundi(fx.unit * run.eff.hits[2]))


func test_each_foe_is_hit_once_at_most() -> void:
	var foes := [[Vector2(0, -200), UnframedBoss.of(BOSS)]]
	for i in 14:
		foes.append([Vector2(0, -200) + Vector2.from_angle(i * 2.4) * (60.0 + 16.0 * i), SOLDIER])
	var run := _cast(foes)
	_until_called(run)
	_spin(run, 1.2)
	for i in foes.size():
		assert_int(_n(i)).is_less_equal(1)
	assert_int(_n(0)).is_equal(1)


func test_a_foe_that_leaps_after_the_lock_is_missed() -> void:
	var run := _cast([[Vector2(0, -200), BOSS]])
	var fx := _until_called(run)
	_spin(run, fx.stamp_at(2) - run.eff.lock_before * 0.5 - fx._t)
	enemies[0].global_position += Vector2(400, 0)
	_spin(run, 0.5)
	assert_int(_n(0)).is_equal(0)


func test_a_foe_that_walks_before_the_lock_is_followed() -> void:
	var run := _cast([[Vector2(0, -200), BOSS]])
	var fx := _until_called(run)
	enemies[0].global_position += Vector2(90, 40)
	_spin(run, 0.02)
	assert_vector(fx.spots[2]).is_equal_approx(enemies[0].global_position, Vector2.ONE)
	_spin(run, 1.2)
	assert_int(_n(0)).is_equal(1)


func test_no_foe_no_letters_and_no_lock() -> void:
	var run := _cast([])
	_finish(run)
	_spin(run, 4.0)
	assert_bool(run.finished).is_true()
	assert_object(run.fx).is_null()
	assert_object(_eff().on_cast(ctx, 1.0)).is_not_null()


func test_three_seconds_between_calls_and_only_the_constellation_calls() -> void:
	var run := _cast([[Vector2(0, -200), BOSS]])
	_until_called(run)
	assert_object(_eff().on_cast(ctx, 1.0)).is_null()
	_clock += _eff().lock + 0.05
	assert_object(_eff().on_cast(ctx, 1.0)).is_not_null()
	ctx.skill = player.hero.kit.tap
	assert_object(_eff().on_cast(ctx, 1.0)).is_null()


## 큰 별, 거듭 긋기, 고른 변형의 한 방이 다 지난 다음에 나온다.
func test_letters_come_after_the_finish_of_the_constellation() -> void:
	_build(SJ)
	var s := player.hero.kit.charge.duplicate() as ConstellationSkill
	var f := StarFormData.get_default()
	assert_float(_eff().wait_after(s, 10)).is_greater(s.fall_delay + s.core_delay)
	s.redraws = 1
	assert_float(_eff().wait_after(s, 10)).is_greater(s.star_step * s.redraw_k * 10)
	s.pop_ratio = 1.0
	assert_float(_eff().wait_after(s, 10)).is_greater(f.wait + f.pop_swell)
	s.pop_ratio = 0.0
	s.gather_ratio = 1.0
	assert_float(_eff().wait_after(s, 10)).is_greater(f.wait + f.gather_late + f.gather_flow)


## 셋이 한글 짜임대로 '별'로 모인다: ㅂ 왼쪽 위, ㅕ 오른쪽 위, ㄹ 아래. 다 합쳐 화면 반 너비 안, 셋이 다 찍힌 뒤에야 떠오른다.
func test_three_letters_make_one_word() -> void:
	var run := _cast([[Vector2(0, -200), UnframedBoss.of(BOSS)]])
	var fx := _until_called(run)
	assert_float(fx.spots[0].x).is_less(fx.spots[1].x)
	assert_float(fx.spots[2].y).is_greater(fx.spots[0].y + 60.0)
	var wide := Rect2(fx.spots[0], Vector2.ZERO)
	for i in 3:
		var r := Vector2.ONE * run.eff.sizes[i] * 0.4
		wide = wide.merge(Rect2(fx.spots[i] - r, r * 2.0))
	assert_float(wide.size.x).is_less(360.0)
	for i in 3:
		assert_float(fx.rise_at(i)).is_greater(fx.stamp_at(2) + 0.15)


## 화면 위쪽의 센 적이면 윗글자가 그 적에게 가서 셋이 다 화면 안에 든다.
func test_letters_stay_on_screen() -> void:
	_build(SJ)
	var eff := _eff()
	var view := Rect2(-360, -640, 720, 1280)
	assert_int(eff.main_letter(Vector2.ZERO, view)).is_equal(2)
	for at: Vector2 in [Vector2(0, -540), Vector2(-250, -540), Vector2(250, -540)]:
		var m := eff.main_letter(at, view)
		assert_int(m).is_not_equal(2)
		for i in 3:
			assert_bool(view.has_point(at + eff.layout[i] - eff.layout[m])).is_true()


## 글자가 찍히는 사이 구역을 넘으면 (진행을 그만두면) 남은 글자는 안 찍힌다.
func test_leaving_mid_letters_drops_the_rest() -> void:
	var run := _cast([[Vector2(0, -200), BOSS]])
	var fx := _until_called(run)
	_spin(run, run.eff.write + 0.05)
	assert_int(fx.struck).is_equal(1)
	assert_bool(run.finished).is_false()
	run.cancel()
	assert_bool(fx.is_queued_for_deletion()).is_true()
	assert_int(_n(0)).is_equal(0)


func test_a_waiting_constellation_keeps_the_lock() -> void:
	var one := _cast([[Vector2(0, -200), BOSS]])
	var two := _eff().on_cast(ctx, 1.0) as SynergyStarLetters.LettersRun
	two.chain = one.chain
	_until_called(one)
	_spin(two, 4.0)
	assert_bool(two.finished).is_true()
	assert_object(two.fx).is_null()


func test_leaving_drops_the_letters() -> void:
	var run := _cast([[Vector2(0, -200), BOSS]])
	run.chain.cancel()
	_spin(run, 2.0)
	assert_bool(run.finished).is_true()
	assert_object(run.fx).is_null()
	assert_int(_n(0)).is_equal(0)
