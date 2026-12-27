extends FormGroundRig
## 사임당 짝패 '피어난 그림' (32): 화폭이 닫히면 남은 먹이 꽃으로 피어 가둔 적을 한 번씩 훑는다. 안 갇힌 적은 안 맞고, 3초에 한 번, 화폭의 피해는 그대로.

const PAIR := &"pair_bloom"
const DT := 1.0 / 60.0

var _clock := 0.0


func before_test() -> void:
	super()
	_clock = 100.0
	EnemyAttack.clock = func() -> float: return _clock


func after_test() -> void:
	EnemyAttack.clock = Callable()
	super()


func _eff() -> SynergyScrollBloom:
	return player.hero.upgrade_pool.synergies.filter(func(s: SynergyDef) -> bool: return s.id == &"sa_pair_bloom")[0].effect


func _start(foes: Array, cards: Dictionary = {}) -> SynergyScrollBloom.BloomRun:
	var rb := _build(SA, cards)
	enemies.clear()
	for f: Array in foes:
		_foe(f[0], f[1])
	ctx.skill = rb.hero.kit.charge
	return _eff().on_cast(ctx, 1.0) as SynergyScrollBloom.BloomRun


func _spin(run: SkillRun, secs: float) -> void:
	for i in ceili(secs / DT):
		run.tick(DT)
		await get_tree().physics_frame


func _n(i: int) -> int:
	return int(enemies[i].get_meta(&"n"))


func test_picking_the_pair_turns_it_on_and_it_needs_a_finished_canvas() -> void:
	var rb := _full(&"charge", &"")
	assert_int(PairCards.ready(rb, {}).size()).is_equal(0)  # 매화에 점이 없다
	rb.apply(_card(rb.hero, &"plum_wide"))
	assert_array(PairCards.ready(rb, {}).map(func(u: UpgradeDef) -> String: return String(u.id))).is_equal(["pair_bloom"])
	rb.apply(_card(rb.hero, PAIR))
	assert_bool(SynergyState.is_active(&"sa_pair_bloom")).is_true()


func test_only_the_captives_bloom_when_the_scroll_closes() -> void:
	var run := _start([[Vector2(90, 0), SOLDIER], [Vector2(-200, 40), UnframedBoss.of(BOSS)], [Vector2(700, 0), SOLDIER]])
	var close := (player.hero.kit.charge as CanvasSkill).done_at()
	enemies[2].global_position = Vector2(60, 60)  # 펼친 뒤에 들어온 적은 가둔 적이 아니다
	await _spin(run, close)
	assert_int(_n(0)).is_equal(0)  # 닫히기 전에는 안 핀다
	await _spin(run, 1.4)
	var plum := run.ctx.skill as PlumBlossomSkill
	assert_array([_n(0), _n(1), _n(2)]).is_equal([plum.beats, plum.beats, 0])
	assert_int(int(enemies[0].get_meta(&"raw"))).is_equal(plum.damage)
	assert_float(float(enemies[1].get_meta(&"raw"))).is_equal_approx(plum.damage * _eff().boss_mult / _eff().call_mult, plum.beats)


func test_no_captive_no_bloom_and_no_lock() -> void:
	assert_object(_start([[Vector2(700, 0), SOLDIER]])).is_null()
	_foe(Vector2(80, 0), SOLDIER)
	assert_object(_eff().on_cast(ctx, 1.0)).is_not_null()
	assert_object(_eff().on_cast(ctx, 1.0)).is_null()  # 3초에 한 번
	_clock += _eff().lock + 0.05
	assert_object(_eff().on_cast(ctx, 1.0)).is_not_null()


func test_a_captive_that_dies_first_is_skipped() -> void:
	var run := _start([[Vector2(90, 0), SOLDIER], [Vector2(-90, 0), SOLDIER]])
	var gone: Enemy = enemies.pop_front()
	gone.free()
	await _spin(run, 2.4)
	assert_int(run.hits).is_equal(1)
	assert_int(_n(0)).is_equal((run.ctx.skill as PlumBlossomSkill).beats)


func test_a_captive_that_hid_meanwhile_is_not_struck() -> void:
	var run := _start([[Vector2(90, 0), SOLDIER], [Vector2(-90, 0), SOLDIER]])
	enemies[0].health.damageable = false
	await _spin(run, 2.4)
	assert_int(run.hits).is_equal(1)
	assert_int(_n(0)).is_equal(0)


func test_a_captive_blown_past_the_end_is_not_struck() -> void:
	var run := _start([[Vector2(90, 0), SOLDIER], [Vector2(-90, 0), SOLDIER]])
	run.radius = 400.0
	enemies[0].global_position = run.center + Vector2(run.end + 30.0, 0)
	await _spin(run, 2.4)
	assert_int(run.hits).is_equal(1)
	assert_int(_n(0)).is_equal(0)


## 놓는 기술: 끌어 조준한 화폭 (가운데가 영웅에서 200)은 꽃이 놓인 자리에서 화폭의 끝(464)을 잰다 (메인 12-26).
func test_a_steered_bloom_measures_its_end_from_where_it_lies() -> void:
	var rb := _build(SA, {})
	enemies.clear()
	var s := rb.hero.kit.charge as CanvasSkill
	_foe(Vector2(s.steer_offset + s.radius_for(1.0) - 5.0, 0), SOLDIER)
	_foe(Vector2(120, 0), SOLDIER)
	ctx.skill = s
	ctx.aim_steered = true
	ctx.aim_dir = Vector2.RIGHT
	var run := _eff().on_cast(ctx, 1.0) as SynergyScrollBloom.BloomRun
	assert_float(run.center.x).is_equal_approx(s.steer_offset, 0.1)
	run.radius = 400.0
	enemies[1].global_position = run.center + Vector2(-run.end - 20.0, 0)  # 영웅에게는 가깝지만 꽃에서 멀다
	await _spin(run, 2.4)
	assert_int(_n(0)).is_equal((run.ctx.skill as PlumBlossomSkill).beats)
	assert_int(_n(1)).is_equal(0)


## 첫 타 뒤에 영웅이 쓰러지면 남은 타는 없다.
func test_a_fallen_hero_ends_the_later_beats() -> void:
	var run := _start([[Vector2(90, 0), SOLDIER]])
	assert_int((run.ctx.skill as PlumBlossomSkill).beats).is_greater(1)
	await _to_first_beat(run)
	player.health.current = 0
	await _spin(run, 1.0)
	assert_int(_n(0)).is_equal(1)


## 첫 타 뒤에 끝 밖으로 나간 적은 남은 타를 안 맞는다.
func test_a_foe_gone_far_misses_the_later_beats() -> void:
	var run := _start([[Vector2(90, 0), SOLDIER], [Vector2(80, 30), SOLDIER]])
	await _to_first_beat(run)
	enemies[0].global_position = Vector2(600, 0)
	await _spin(run, 1.0)
	assert_int(_n(0)).is_equal(1)
	assert_int(_n(1)).is_equal((run.ctx.skill as PlumBlossomSkill).beats)


func _to_first_beat(run: SkillRun) -> void:
	for i in 200:
		if _n(0) > 0:
			break
		run.tick(DT)
		await get_tree().physics_frame
	assert_int(_n(0)).is_equal(1)


func test_the_bloom_waits_for_the_whole_scroll() -> void:
	var s := _build(SA, {}).hero.kit.charge as CanvasSkill
	assert_float(s.done_at()).is_equal_approx(s.delay, 0.001)
	s.twin = 1
	assert_float(s.done_at()).is_equal_approx(s.twin_gap + s.delay + CanvasSkill.TWIN_LATE, 0.001)  # 작은 화폭까지
	s.unroll_ratio = 1.0
	assert_float(s.done_at()).is_equal_approx(s.delay + s.curl_secs + CanvasForms.SPREAD, 0.001)
	s.unroll_ratio = 0.0
	s.clamp_ratio = 1.0
	assert_float(s.done_at()).is_equal_approx(s.delay + s.curl_secs * 0.8 + CanvasForms.BEATS[-1], 0.001)


func test_the_ink_runs_forward_and_never_repaints() -> void:
	var f: Feedback = auto_free(Feedback.new())
	var d: VfxDecals = auto_free(VfxDecals.new())
	d.visible = false  # 때만 본다 (그리기 칸은 비어 있다)
	add_child(d)
	d.set_process(false)
	var was := Feedback.instance
	Feedback.instance = f
	f.decals = d
	var mine := (_build(SA, {}).hero.kit.charge as CanvasSkill).final_vfx
	var young := {"data": mine, "pos": Vector2.ZERO, "t": 0.02, "life": 0.55, "rot": 0.0, "spin": 0.0}
	var other := {"data": SkillVfxData.new(), "pos": Vector2.ZERO, "t": 0.02, "life": 0.55, "rot": 0.0, "spin": 0.0}
	var far := {"data": mine, "pos": Vector2(900, 0), "t": 0.02, "life": 0.55, "rot": 0.0, "spin": 0.0}
	for it: Dictionary in [young, other, far]:
		d._items.append(it)
	var c := VfxClear.hurry([mine], Vector2.ZERO, 150.0, 0.1)
	c.set_process(false)
	var late := {"data": mine, "pos": Vector2.ZERO, "t": 0.0, "life": 0.55, "rot": 0.0, "spin": 0.0}
	d._items.append(late)  # 한 틱 늦게 터진 먹
	var last := 0.02
	for i in 13:
		c.step(DT)
		d.step(DT)
		assert_float(young["t"]).is_greater_equal(last)
		last = young["t"]
	Feedback.instance = was
	assert_array(d._items).is_equal([other, far])


## 완성은 베낀 그림으로 터진다: 화폭과 발묵 모두 화면에 나간 그 그림이 걷힌다 (독립 검토 12-26).
func test_the_finished_bursts_are_cleared_too() -> void:
	var canvas := _full(&"charge", &"").hero.kit.charge as CanvasSkill
	assert_object(canvas._ink_only(canvas.final_vfx)).is_not_same(canvas.final_vfx)
	var ink := _full(&"dash", &"").hero.kit.dash as InkBleedSkill
	var f: Feedback = auto_free(Feedback.new())
	var d: VfxDecals = auto_free(VfxDecals.new())
	d.visible = false
	add_child(d)
	d.set_process(false)
	var was := Feedback.instance
	Feedback.instance = f
	f.decals = d
	for pair: Array in [[canvas._ink_only(canvas.final_vfx), SynergyScrollBloom.inks(canvas)], [canvas._ink_only(canvas.beat_vfx), SynergyScrollBloom.inks(canvas)],
			[ink._bloom_of(ink.finale_vfx), SynergyInkButterfly.inks(ink)]]:
		d._items.clear()
		d._items.append({"data": pair[0], "pos": Vector2.ZERO, "t": 0.02, "life": 0.55, "rot": 0.0, "spin": 0.0})
		var c := VfxClear.hurry(pair[1], Vector2.ZERO, 150.0, 0.1)
		c.set_process(false)
		for i in 9:
			c.step(DT)
			d.step(DT)
		assert_array(d._items).is_empty()
	Feedback.instance = was


func test_the_petals_differ_and_stay_inside_the_flower() -> void:
	var wide := {}
	for p in ScrollBloomFx.PETALS:
		wide[snappedf(ScrollBloomFx.petal_at(100.0, p, 0.6, 1.0).distance_to(ScrollBloomFx.petal_at(100.0, p, 0.6, -1.0)), 0.1)] = true
		for w: float in [-1.0, 0.0, 1.0]:
			assert_float(ScrollBloomFx.petal_at(100.0, p, 1.0, w).length()).is_between(55.0, 114.0)
		assert_float(ScrollBloomFx.petal_at(100.0, p, 0.0, 1.0).length()).is_less(20.0)
	assert_int(wide.size()).is_equal(5)  # 똑같은 꽃잎이 없다
	assert_float(ScrollBloomFx.STEP * 4 + ScrollBloomFx.WASH_ON).is_less_equal(ScrollBloomFx.OPEN + 0.001)  # 마지막 꽃잎도 터지기 전에 다 열린다


func test_the_plum_is_a_plain_one_however_grown() -> void:
	var run := _start([[Vector2(90, 0), SOLDIER]], {&"plum_wide": 3})
	var s := run.ctx.skill as PlumBlossomSkill
	assert_int(s.vfx_level).is_equal(0)
	assert_float(s.radius).is_equal(s.radius_base)
	assert_float((player.hero.kit.counter as PlumBlossomSkill).radius).is_greater(s.radius)  # 진짜 매화는 그대로


## 가만히 선 판에서 완성한 화폭 하나와 견준 몫: 떼는 1.25배 안. 대장 몫은 움직이는 판(화폭 + 매화를 합친 피해와 견줌)의 1.1~1.2배에 맞춰, 화폭만과 견주면 1.6배까지. [form-ground] 줄에 수를 남긴다.
func test_the_pair_adds_a_measured_share() -> void:
	for g: Array in [["떼", _ring(12, 110.0), 1.25], ["대장", [[Vector2(110, 0), UnframedBoss.of(BOSS)]], 1.6]]:
		var full := await _dealt(&"charge", &"", g[1])
		var run := _start(g[1])
		await _spin(run, 2.6)
		var more := 0
		for e: Enemy in enemies:
			more += int(e.get_meta(&"raw"))
		var k := 1.0 + float(more) / maxf(full["모두"], 1.0)
		print("[form-ground] 피어난 그림 %s: 화폭 %s + 꽃 %d (%.2f배)" % [g[0], full, more, k])
		assert_float(k).override_failure_message("%s %.2f" % [g[0], k]).is_between(1.05, g[2])


## 가둘 때만 화면 안: 처음부터 화면 밖이면 꽃이 안 피고, 갇힌 뒤 화면 밖이 된 적은 꽃잎이 닿으면 맞는다 (사용자 12-27).
func test_only_the_capture_asks_for_the_screen() -> void:
	for seen_first: bool in [true, false]:
		_build(SA, {})
		var cam := Camera2D.new()
		add_child(cam)
		cam.make_current()
		var hidden := Vector2(-200.0 - get_viewport().get_visible_rect().size.x * 0.5, 0)  # 오른쪽 끝이 -200
		cam.global_position = Vector2.ZERO if seen_first else hidden
		cam.reset_smoothing()
		await get_tree().process_frame
		await get_tree().process_frame
		player.free()
		var run := _start([[Vector2(90, 0), SOLDIER]])
		assert_bool(run != null).is_equal(seen_first)
		if run:
			cam.global_position = hidden
			cam.reset_smoothing()
			await _spin(run, (player.hero.kit.charge as CanvasSkill).done_at() + 1.4)
			assert_bool(StrongestFoe.seen(enemies[0])).is_false()
			assert_int(_n(0)).is_greater(0)
		cam.free()
		for e: Enemy in enemies:
			e.free()
		player.free()
