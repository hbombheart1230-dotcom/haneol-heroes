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
	var run := _cast([[Vector2(-200, -330), SOLDIER], [Vector2(0, -200), UnframedBoss.of(BOSS)], [Vector2(200, -330), SOLDIER]])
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

## 정음진의 졸병 채움: 넓게 0장은 그대로, 1장부터 1.15. 정예·대장은 늘 그대로. 짝패의 글자에는 안 간다.
func test_the_rings_soldier_fill_stays_with_the_ring() -> void:
	var run := _cast([[Vector2(0, -200), SOLDIER]], {&"jeong_wide": 2})
	assert_int(run.ctx.skill.soldier_fill.size()).is_equal(0)
	assert_int(run.ctx.skill.filled(100, enemies[0])).is_equal(100)
	var elite := _foe(Vector2(60, 0), load("res://data/enemies/waegun_elite.tres"))
	var boss := _foe(Vector2(90, 0), UnframedBoss.of(BOSS))
	for wide in 4:
		var s := _build(SJ, {&"jeong_wide": wide} if wide > 0 else {}).hero.kit.tap as JeongeumSkill
		assert_int(s.filled(100, enemies[0])).override_failure_message("넓게 %d장" % wide).is_equal(100 if wide == 0 else 115)
		assert_int(s.filled(100, elite)).is_equal(100)
		assert_int(s.filled(100, boss)).is_equal(100)


## 자모는 한 적에 하나, 별 셋의 줄도 한 적에 한 번.
func test_each_foe_is_hit_once_by_letters_and_once_by_the_line() -> void:
	var foes := [[Vector2(0, -200), UnframedBoss.of(BOSS)]]
	for i in 14:
		foes.append([Vector2(0, -200) + Vector2.from_angle(i * 2.4) * (60.0 + 16.0 * i), SOLDIER])
	var run := _cast(foes)
	var fx := _until_called(run)
	_spin(run, fx.part_at() - 0.05)
	var before := []
	for i in foes.size():
		before.append(_n(i))
		assert_int(_n(i)).is_less_equal(1)
	assert_int(_n(0)).is_equal(1)
	_spin(run, 0.8)
	var lined := 0
	for i in foes.size():
		assert_int(_n(i) - int(before[i])).is_between(0, 1)
		lined += _n(i) - int(before[i])
	assert_int(lined).is_greater(1)
	assert_int(fx.inked if is_instance_valid(fx) else 2).is_equal(2)
	assert_bool(run.finished).is_true()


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


## 첫 자모는 큰 별이나 고른 변형의 한 방 바로 다음에 찍힌다.
func test_letters_come_after_the_finish_of_the_constellation() -> void:
	_build(SJ)
	var s := player.hero.kit.charge.duplicate() as ConstellationSkill
	var eff := _eff()
	var f := StarFormData.get_default()
	assert_float(eff.wait_after(s) + eff.write).is_greater(s.fall_delay + s.core_delay)
	s.pop_ratio = 1.0
	assert_float(eff.wait_after(s) + eff.write).is_greater(f.wait + f.pop_swell)
	s.pop_ratio = 0.0
	s.gather_ratio = 1.0
	assert_float(eff.wait_after(s) + eff.write).is_greater(f.wait + f.gather_late + f.gather_flow)


## 짝을 고른 시전에서만 거듭 긋기를 뺀다: 기술 자료는 그대로다.
func test_the_line_takes_the_place_of_the_redraw() -> void:
	var run := _cast([[Vector2(0, -200), BOSS]])
	var s := player.hero.kit.charge as ConstellationSkill
	s.redraws = 1
	run.chain.skill = s
	run._take_redraw()
	assert_int(run.chain.skill.redraws).is_equal(0)
	assert_int(s.redraws).is_equal(1)
	s.pop_ratio = 1.0  # 변형은 거듭 긋지 않으니 그대로 둔다
	run.chain.skill = s
	run._take_redraw()
	assert_object(run.chain.skill).is_same(s)


## 하늘에서 한글 짜임대로 '별'로 모인다: 화면 반 너비 안, 센 적의 머리 위, 화면 위 줄 아래. 자리가 없으면 몸 옆으로 비킨다.
func test_the_word_gathers_in_the_sky() -> void:
	_build(SJ)
	var eff := _eff()
	var box := eff.sky_box()
	var view := Rect2(-360, -640, 720, 1280)
	assert_float(box.size.x).is_less(360.0)
	for head: Vector2 in [Vector2(0, 0), Vector2(-250, -100), Vector2(300, -200), Vector2(0, -420), Vector2(-250, -560), Vector2(260, -560)]:
		var at := eff.sky(head, 60.0, view)
		var word := Rect2(at + box.position, box.size)
		assert_float(word.position.y).is_greater_equal(view.position.y + eff.sky_top - 0.5)
		assert_bool(view.encloses(word)).is_true()
		assert_bool(word.intersects(Rect2(head + Vector2(-60, 0), Vector2(120, 150)))).is_false()


## 몸 위에는 찍히는 순간 0.1초까지만: 그 밖에는 몸 아래거나 하늘에 있다.
func test_letters_cover_bodies_only_for_the_stamp() -> void:
	var run := _cast([[Vector2(0, -200), UnframedBoss.of(BOSS)]])
	var fx := _until_called(run)
	var on_body := [0, 0, 0]
	var held := 0
	while fx._t < fx.part_at():
		_spin(run, DT)
		if fx.worded and fx.merged() == 0.0:  # 모인 글자가 머무는 동안은 저마다 제자리
			held += 1
			for i in 3:
				assert_vector(fx.place(i)).is_equal_approx(fx.seat(i), Vector2.ONE)
		for i in 3:
			if fx.over(i) and fx.risen(i) < StarLettersFx.CLEAR:
				on_body[i] += 1
	for i in 3:
		assert_int(on_body[i]).is_between(3, 6)
	assert_int(held).is_greater(3)
	for i in 3:
		assert_vector(fx.place(i)).is_equal_approx(fx.core(), Vector2.ONE)  # 끝에는 획이 큰 별 하나로 모인다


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


## 소리: 맑은 음(편경 따위)은 쓰지 않는다 (오락실 소리로 들린다, 12-26). 모두 소리 은행에 있다.
func test_sounds_are_dull_and_real() -> void:
	var bank := load("res://data/audio/sfx_bank.tres") as SoundBank
	var eff := SynergyStarLetters.new()
	assert_int(eff.stamp_sfx.size()).is_equal(eff.stamp_db.size())
	assert_int(eff.stamp_sfx.size()).is_equal(eff.pitches.size())
	for k: StringName in eff.stamp_sfx + ([eff.word_sfx, eff.line_sfx, SynergyNoonStar.new().rise_sfx] as Array[StringName]):
		assert_bool(bank.sounds.has(k)).override_failure_message(k).is_true()
		assert_bool(k in bank.tonal).override_failure_message(k).is_false()


## 센 적 바로 위에 졸병이 있어도 (짜임 자리 둘을 다 막는다) 자모와 별은 늘 셋이고 서로 떨어져 있다.
func test_always_three_letters_and_three_stars_apart() -> void:
	for at: Vector2 in [Vector2(0, -400), Vector2(30, -480), Vector2(-60, -380), Vector2(0, -20), Vector2(180, -200)]:
		var run := _cast([[Vector2(0, -200), UnframedBoss.of(BOSS)], [at, UnframedBoss.of(BOSS)]])
		_clock += 10.0
		var fx := _until_called(run)
		_spin(run, fx.part_at() + 0.03)
		for pts: PackedVector2Array in [fx.spots, fx.stars]:
			assert_int(pts.size()).override_failure_message(str(at)).is_equal(3)
			for i in 3:
				for j in i:
					assert_float(pts[i].distance_to(pts[j])).override_failure_message("%s %s" % [at, pts]).is_greater_equal(run.eff.apart - 1.0)
		run.cancel()


## 별자리의 마지막 별(100, -300)에서 340 밖의 적은 센 적 곁이라도, 줄이 스쳐도 맞지 않는다.
func test_nobody_beyond_the_reach_is_hit() -> void:
	var foes := [[Vector2(0, -200), UnframedBoss.of(BOSS)]]
	for i in 24:
		foes.append([Vector2(100, -300) + Vector2.from_angle(TAU * i / 24.0) * (330.0 if i % 2 == 0 else 365.0), SOLDIER])
	var run := _cast(foes)
	var fx := _until_called(run)
	_spin(run, fx.over_at() - 0.02)
	for i in range(1, foes.size()):
		if i % 2 == 0:
			assert_int(_n(i)).is_equal(0)


## 별자리와 짝패를 secs초 함께 돌린다 (짝패가 없으면 run = null). 반환: 적마다 맞은 횟수.
func _draw_out(chain: ConstellationSkill.StarChainRun, run: SynergyStarLetters.LettersRun, secs: float) -> Array:
	for i in ceili(secs / DT):
		await get_tree().physics_frame
		if not chain.finished:
			chain.tick(DT)
		if run and not run.finished:
			run.tick(DT)
	return enemies.map(func(e: Enemy) -> int: return int(e.get_meta(&"n")))


## 짝패가 칠 적이 없으면 (첫 별 곁에만 있음, 마지막 별에서 340 밖) 완성의 두 번째 긋기는 그대로 나온다: 골라서 약해지지 않는다.
func test_letters_that_cannot_strike_leave_the_redraw() -> void:
	var foes := [[Vector2(-175, -45), UnframedBoss.of(BOSS)]]
	var plain := _cast(foes, {&"star_redraw": 1})
	assert_int(plain.chain.skill.redraws).is_equal(1)
	var without: Array = await _draw_out(plain.chain, null, 3.0)
	_clock += 10.0
	var run := _cast(foes, {&"star_redraw": 1})
	run._take_redraw()
	var with: Array = await _draw_out(run.chain, run, 3.0)
	assert_object(run.fx).is_null()
	assert_int(without[0]).is_greater(1)
	assert_array(with).is_equal(without)


## 다 그은 때는 칠 적이 있었지만 글자가 써지기 전에 떠나도 마찬가지.
func test_letters_that_lose_their_foe_give_the_redraw_back() -> void:
	var foes := [[Vector2(-175, -45), UnframedBoss.of(BOSS)], [Vector2(100, -300), SOLDIER]]
	var got := []
	for pair: bool in [false, true]:
		_clock += 10.0
		var run := _cast(foes, {&"star_redraw": 1})
		if pair:
			run._take_redraw()
		while run.chain.next < run.chain.pts.size():
			await _draw_out(run.chain, run if pair else null, DT)
		enemies[1].global_position = Vector2(2000, 2000)
		got.append((await _draw_out(run.chain, run if pair else null, 3.0))[0])
		if pair:
			assert_object(run.fx).is_null()
	assert_int(got[1]).is_equal(got[0])


## 앞 성좌진의 검은 금: 자모가 다 찍힐 때까지는 가늘게 남고, 그 뒤 걷힌다. 글자가 안 나오면 제 굵기로 (메인 12-27).
func test_cracks_thin_for_the_stamps_then_clear() -> void:
	for lost: bool in [false, true]:
		_clock += 10.0
		var run := _cast([[Vector2(100, -300), UnframedBoss.of(BOSS)]])
		run.chain.hold = ConstellationHold.new(run.chain.skill, ctx, run.chain.pts, 3.0)
		_finish(run)
		_spin(run, run.eff.wait_after(run.chain.skill) - 0.05)
		assert_object(run.fx).is_null()
		assert_float(run.chain.hold.calmed.x).is_between(0.2, 0.99)
		if lost:
			enemies[0].global_position = Vector2(2000, 2000)
			_spin(run, 0.3)
			assert_object(run.fx).is_null()
			assert_vector(run.chain.hold.calmed).is_equal(Vector2.ZERO)
			continue
		var fx := _until_called(run)
		_spin(run, fx.stamp_at(fx.spots.size() - 1) - 0.05)
		assert_vector(run.chain.hold.calmed).is_equal(Vector2(1, 0))
		_spin(run, run.CALM + 0.1)
		assert_vector(run.chain.hold.calmed).is_equal(Vector2(1, 1))


## 늦게 돌려받은 거듭 긋기는 한 틱에 한 줄씩만 긋는다 (밀린 시간만큼 몰려 나오지 않게).
func test_a_late_redraw_does_not_rush() -> void:
	_clock += 10.0
	var run := _cast([[Vector2(-175, -45), UnframedBoss.of(BOSS)], [Vector2(100, -300), SOLDIER]], {&"star_redraw": 1})
	run._take_redraw()
	while run.chain.next < run.chain.pts.size():
		await _draw_out(run.chain, run, DT)
	enemies[1].global_position = Vector2(2000, 2000)
	while not run.finished:
		await _draw_out(run.chain, run, DT)
	assert_float(run.chain.wait).is_greater_equal(0.0)
