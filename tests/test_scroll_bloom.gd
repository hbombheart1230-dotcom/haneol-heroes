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


func test_a_captive_blown_past_340_is_not_struck() -> void:
	var run := _start([[Vector2(90, 0), SOLDIER], [Vector2(-90, 0), SOLDIER]])
	run.radius = 400.0
	enemies[0].global_position = run.center + Vector2(StrongestFoe.PICK + 30.0, 0)
	await _spin(run, 2.4)
	assert_int(run.hits).is_equal(1)
	assert_int(_n(0)).is_equal(0)


## 끌어 조준한 화폭 (가운데가 영웅에서 200)에서도 기술을 낸 자리에서 340 안만 (통합 검토 12-26).
func test_a_steered_bloom_ends_340_from_the_hero() -> void:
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
	assert_float(enemies[0].global_position.x).is_greater(StrongestFoe.PICK + 40.0)
	await _spin(run, 2.4)
	assert_int(_n(0)).is_equal(0)
	assert_int(_n(1)).is_greater(0)


## 첫 타 뒤에 영웅이 쓰러지면 남은 타는 없다.
func test_a_fallen_hero_ends_the_later_beats() -> void:
	var run := _start([[Vector2(90, 0), SOLDIER]])
	assert_int((run.ctx.skill as PlumBlossomSkill).beats).is_greater(1)
	await _to_first_beat(run)
	player.health.current = 0
	await _spin(run, 1.0)
	assert_int(_n(0)).is_equal(1)


## 첫 타 뒤에 340 밖으로 나간 적은 남은 타를 안 맞는다 (화면 밖도 같은 검사 StrongestFoe.fair).
func test_a_foe_gone_far_misses_the_later_beats() -> void:
	var run := _start([[Vector2(90, 0), SOLDIER], [Vector2(80, 30), SOLDIER]])
	await _to_first_beat(run)
	enemies[0].global_position = Vector2(500, 0)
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


func test_the_petals_differ_and_stay_inside_the_flower() -> void:
	var wide := {}
	for p in ScrollBloomFx.PETALS:
		wide[snappedf(ScrollBloomFx.petal_at(100.0, p, 0.6, 1.0).distance_to(ScrollBloomFx.petal_at(100.0, p, 0.6, -1.0)), 0.1)] = true
		for w: float in [-1.0, 0.0, 1.0]:
			assert_float(ScrollBloomFx.petal_at(100.0, p, 1.0, w).length()).is_between(55.0, 114.0)
		assert_float(ScrollBloomFx.petal_at(100.0, p, 0.0, 1.0).length()).is_less(20.0)
	assert_int(wide.size()).is_equal(5)  # 똑같은 꽃잎이 없다
	assert_float(ScrollBloomFx.STEP * 4 + ScrollBloomFx.WASH_ON).is_less_equal(ScrollBloomFx.OPEN + 0.001)  # 마지막 꽃잎도 터지기 전에 다 열린다


## 끌어 펼친 화폭의 꽃잎도 맞는 끝(영웅에서 340)에서 끝난다. 영웅 자리에 펼치면 줄지 않는다.
func test_the_petals_end_where_the_strike_ends() -> void:
	var r := 190.0
	for i in 24:
		var way := TAU * i / 24.0
		assert_float(ScrollBloomFx.far_of(Vector2.ZERO, Vector2.ZERO, way, r * 1.75)).is_greater(r * (1.08 * 1.1 + ScrollBloomFx.FLY) - 32.0)
		var far := ScrollBloomFx.far_of(Vector2(200, 0), Vector2.ZERO, way, r * 1.8)
		for p in ScrollBloomFx.PETALS:
			var big := r * minf(1.0, far / (r * p.y * 1.1))
			var fly := Vector2.from_angle(way) * clampf(far - big * p.y * 1.1, 0.0, r * ScrollBloomFx.FLY)
			var q := p
			for turn: float in [0.0, 0.3]:
				q.x = way + turn
				for w: float in [-1.0, 0.0, 1.0]:
					for s: float in [0.5, 1.0]:
						assert_float((Vector2(200, 0) + fly * (turn / 0.3) + ScrollBloomFx.petal_at(big, q, s, w)).length()).is_less(StrongestFoe.PICK + 12.0)


func test_the_plum_is_a_plain_one_however_grown() -> void:
	var run := _start([[Vector2(90, 0), SOLDIER]], {&"plum_wide": 3})
	var s := run.ctx.skill as PlumBlossomSkill
	assert_int(s.vfx_level).is_equal(0)
	assert_float(s.radius).is_equal(s.radius_base)
	assert_float((player.hero.kit.counter as PlumBlossomSkill).radius).is_greater(s.radius)  # 진짜 매화는 그대로


## 완성한 화폭과 견준 몫 (떼·대장): 는 만큼이 보이되 1.25배 안. [form-ground] 줄에 수를 남긴다.
func test_the_pair_adds_a_measured_share() -> void:
	for g: Array in [["떼", _ring(12, 110.0)], ["대장", [[Vector2(110, 0), UnframedBoss.of(BOSS)]]]]:
		var full := await _dealt(&"charge", &"", g[1])
		var run := _start(g[1])
		await _spin(run, 2.6)
		var more := 0
		for e: Enemy in enemies:
			more += int(e.get_meta(&"raw"))
		var k := 1.0 + float(more) / maxf(full["모두"], 1.0)
		print("[form-ground] 피어난 그림 %s: 화폭 %s + 꽃 %d (%.2f배)" % [g[0], full, more, k])
		assert_float(k).override_failure_message("%s %.2f" % [g[0], k]).is_between(1.05, 1.25)
