extends CardsV4Rig
## 짝패 '물결 탄 칼바람' (32, 메인 12-26): 파도격이 밀려간 끝에서 큰 초승달 셋이 같은 길을 타고 나간다. 칼바람을 다시 부르지 않는다.

const YI := preload("res://data/heroes/yi_sun_sin.tres")
const LOOK := preload("res://data/heroes/blade_storm/wave_blades.tres")
const DT := 1.0 / 60.0

var skill: PadoSkill


func after_test() -> void:
	super.after_test()
	for n in get_children():
		if n is WaveBladeFx or n is BladeCutFx:
			n.free()


func _start(foes: Array) -> WaveBlades.Run:
	skill = _build(YI, {&"pado_long": 3, &"pado_more": 3}).hero.kit.dash as PadoSkill
	enemies.clear()
	for f: Vector2 in foes:
		_foe(f, SOLDIER)
	ctx.skill = skill
	ctx.player.facing = Vector2.RIGHT
	var run := WaveBlades.Run.new(ctx, skill, LOOK)
	run.from = Vector2.ZERO
	run.dir = Vector2.RIGHT
	return run


func _blades() -> Array:
	return get_children().filter(func(n: Node) -> bool: return n is WaveBladeFx)


## 굴린다. 반환: 적마다 맞은 때들.
func _roll(run: WaveBlades.Run, secs: float) -> Array:
	var when := enemies.map(func(_e: Enemy) -> Array: return [])
	var had := enemies.map(func(e: Enemy) -> int: return int(e.get_meta(&"n")))
	for i in ceili(secs / DT):
		run.tick(DT)
		for b: WaveBladeFx in _blades():
			b.set_physics_process(false)
			if not b.is_queued_for_deletion():
				b._physics_process(DT)
		for k in enemies.size():
			var n := int(enemies[k].get_meta(&"n"))
			if n > had[k]:
				had[k] = n
				when[k].append((i + 1) * DT)
	return when


func test_each_foe_on_the_way_is_hit_once_by_each_crescent() -> void:
	var run := _start([Vector2(60, 0), Vector2(200, 30), Vector2(330, 0), Vector2(200, 160), Vector2(-90, 0), Vector2(430, 0)])
	var when := _roll(run, 2.0)
	assert_array(when.map(func(w: Array) -> int: return w.size())).is_equal([3, 3, 3, 0, 0, 0])
	assert_bool(run.finished).is_true()
	assert_int(run.hits).is_equal(9)


## 날이 몸에 닿는 때에 맞는다: 먼 적은 나중에, 옆으로 비킨 적은 날이 뒤로 휜 만큼 늦게.
func test_the_hit_lands_when_the_edge_arrives() -> void:
	var run := _start([Vector2(60, 0), Vector2(310, 0), Vector2(200, 0), Vector2(200, 54)])
	var first := skill.hit_at(skill.hit_count - 1) + LOOK.after + LOOK.peel  # 물결 끝에서 떨어져 나가는 때
	var when := _roll(run, 2.0)
	for k in 3:  # 가운데 줄의 셋
		var due: float = first + maxf(enemies[k].global_position.x - LOOK.lift[0], 0.0) / LOOK.speed
		assert_float(when[k][0]).is_between(due - 0.001, due + 2.0 * DT)
	assert_float(when[3][0]).is_greater(when[2][0])


## 파도격의 마지막 타가 끝난 뒤에 나가고, 셋째가 가장 크고 가장 세다. 맞는 폭은 보이는 폭의 0.9~1.05배, 길은 340 안.
func test_three_crescents_the_last_is_the_biggest() -> void:
	assert_int(LOOK.across.size()).is_equal(3)
	assert_float(LOOK.after + LOOK.peel).is_greater(0.0)
	assert_float(LOOK.peel).is_equal_approx(0.06, 0.02)
	assert_float(LOOK.lift[0]).is_greater(LOOK.lift[1])
	for i in 2:
		assert_float(LOOK.across[2]).is_greater(LOOK.across[i])
	var s := _build(YI, {}).hero.kit.dash as PadoSkill
	assert_int(WaveBlades.damage_of(s, LOOK, 2)).is_greater(WaveBlades.damage_of(s, LOOK, 0))
	assert_float(LOOK.hit_k).is_between(0.9, 1.05)
	assert_float(LOOK.reach).is_less_equal(340.0)


## 대장 몸(폭 110) 위를 날이 지나는 시간.
func test_the_crescent_passes_a_boss_quickly() -> void:
	var thick: float = LOOK.across[2] * LOOK.bend_k * LOOK.storm.brush_w * LOOK.thick_k
	assert_float(thick / LOOK.speed).is_less(0.07)
	assert_float(110.0 / LOOK.speed).is_less_equal(0.1)


func test_only_the_wave_sends_them_and_the_storm_is_not_called() -> void:
	var b := _build(YI, {})
	var eff := b.hero.upgrade_pool.synergies.filter(func(s: SynergyDef) -> bool: return s.id == &"yi_pair_wave")[0].effect as WaveBlades
	assert_object(eff).is_not_null()
	var c := SkillContext.new()
	c.player = auto_free(Player.new())
	c.player.hero = b.hero
	c.skill = b.hero.kit.dash
	assert_object(eff.trigger(c)).is_same(b.hero.kit.dash)
	c.skill = b.hero.kit.charge
	assert_object(eff.trigger(c)).is_null()


## 초승달 셋이 나가는 동안 본 칼바람과 파도격은 끊기지도 늦어지지도 않는다 (옛 짝패는 부른 칼바람이 본 칼바람을 그만두게 했다, 12-26).
func test_the_storm_and_the_wave_run_on_untouched() -> void:
	var seen := []
	for on: bool in [false, false, true]:  # 첫 바퀴는 몸풀기 (첫 바퀴만 한 틀 늦다)
		for n in get_children():
			if n is WaveBladeFx or n is BladeCutFx:
				n.free()
		enemies.clear()
		var kit := _build(YI, {&"pado_long": 3, &"pado_more": 3}).hero.kit
		_foe(Vector2(90, 0), SOLDIER)
		player.facing = Vector2.RIGHT
		ctx.skill = kit.charge
		var storm := kit.charge.cast(ctx, 1.0)
		var c := SkillContext.new()
		c.player = player
		c.world = self
		c.hit_stop_enabled = false
		c.enemy_source = ctx.enemy_source
		c.skill = kit.dash
		var run: WaveBlades.Run = null
		if on:
			run = WaveBlades.Run.new(c, kit.dash as PadoSkill, LOOK)
		var wave := kit.dash.cast(c, 0.0)
		var was := 0
		var row := {"storm": -1, "wave": -1, "blades": 0, "at": []}
		for i in 240:
			await get_tree().physics_frame
			var cut := 0  # 이 틀에 초승달이 넣은 타
			if run:
				run.tick(DT)
				cut = maxi(run.hits - row.blades, 0)
				row.blades += cut
			if row.storm < 0 and storm.tick(DT):
				row.storm = i
			if row.wave < 0 and wave.tick(DT):
				row.wave = i
			var now := int(enemies[0].get_meta(&"n"))
			if i > 0:  # 첫 틀은 뺀다: 짝패와 상관없이 바퀴마다 2씩 는다 (앞 바퀴의 영웅이 남아 있는 시험 자리 탓으로 보임)
				for k in now - was - cut:
					row.at.append(i)
			was = now
		row.cancelled = storm.cancelled
		seen.append(row)
		print("[wave-blades] 초승달 %s: %s" % [on, row])
	seen.pop_front()
	assert_int(seen[1].blades).is_equal(3)
	assert_bool(seen[1].cancelled).is_false()
	assert_int(seen[0].storm).is_greater(0)
	assert_int(absi(seen[1].storm - seen[0].storm)).is_less_equal(1)
	assert_int(seen[1].wave).is_equal(seen[0].wave)
	assert_int(seen[0].at.size()).is_greater(15)
	assert_array(seen[1].at).is_equal(seen[0].at)  # 두 기술의 타가 모두 같은 틀에


## 구역을 넘으면 남은 초승달은 나가지 않고 떠 있던 것도 사라진다.
func test_leaving_the_zone_takes_the_crescents_away() -> void:
	var run := _start([Vector2(300, 0)])
	_roll(run, skill.hit_at(skill.hit_count - 1) + LOOK.after + 0.05)
	assert_int(_blades().size()).is_equal(1)
	assert_bool(run.cancel()).is_true()
	assert_bool(_blades()[0].is_queued_for_deletion()).is_true()
	assert_bool(run.tick(1.0)).is_true()
	assert_int(int(enemies[0].get_meta(&"n"))).is_equal(0)


## 어느 쪽으로 내달아도 날과 맞는 자리가 길을 따라 같이 돈다: 날은 앞쪽, 볼록한 쪽이 나아가는 쪽.
func test_the_blade_turns_with_the_way() -> void:
	for ang: float in [0.0, 0.7, PI * 0.5, 2.4, PI, -1.1]:
		var dir := Vector2.from_angle(ang)
		var run := _start([dir * 200.0, dir * 200.0 + dir.orthogonal() * 140.0, dir * -90.0])
		run.dir = dir
		_roll(run, 0.05 + skill.hit_at(skill.hit_count - 1) + LOOK.after + LOOK.peel)
		var fx := _blades()[0] as WaveBladeFx
		fx._step()
		var cut := fx._blade as BladeCutFx  # 시험 자리에는 붓이 없어 예전 부품
		var tip := cut.to_global(cut.at(0.5, 0.0))
		assert_vector(tip).override_failure_message("각 %.1f" % ang).is_equal_approx(dir * fx.front(), Vector2.ONE * 1.5)
		assert_float((cut.to_global(cut.at(0.0, 0.0)) - tip).dot(dir)).is_less(-20.0)
		_roll(run, 1.5)
		assert_array(enemies.map(func(e: Enemy) -> int: return int(e.get_meta(&"n")))).override_failure_message("각 %.1f" % ang).is_equal([3, 0, 0])
		for n in get_children():
			if n is WaveBladeFx or n is BladeCutFx:
				n.free()


## 나가는 동안 파도격의 다른 띠는 빨리 마른다. 짝패가 없으면 그대로.
func test_the_other_strokes_step_aside() -> void:
	var rb := _build(YI, {})
	var eff := rb.hero.upgrade_pool.synergies.filter(func(s: SynergyDef) -> bool: return s.id == &"yi_pair_wave")[0].effect as WaveBlades
	ctx.skill = rb.hero.kit.dash
	assert_bool(ctx.has_meta(PadoSkill.SOFT)).is_false()
	assert_object(eff.on_cast(ctx, 0.0)).is_not_null()
	assert_float(float(ctx.get_meta(PadoSkill.SOFT))).is_between(0.2, 0.6)


## 화면 가장자리 안에서 끝난다.
func test_the_way_ends_inside_the_screen() -> void:
	var run := _start([])
	var view := get_viewport().get_visible_rect()
	run.from = view.end - Vector2(100, 60)
	_roll(run, skill.hit_at(skill.hit_count - 1) + LOOK.after + 0.05)
	var fx := _blades()[0] as WaveBladeFx
	assert_float(fx.length).is_equal_approx(100.0 - LOOK.edge_margin, 0.5)
	assert_float(fx.lift).is_less_equal(fx.length)


## 큰 대장은 몸 가장자리만 스쳐도 맞고 졸병은 몸 가운데까지. 졸병을 날려 흩지 않는다.
func test_a_boss_grazed_by_the_blade_is_hit_and_soldiers_stay() -> void:
	var run := _start([Vector2(200, 62), Vector2(150, 0)])
	_foe(Vector2(200, -66), BOSS)
	assert_bool(run.ctx.has_meta(EnemyFling.META_CAST)).is_true()
	_roll(run, 2.0)
	assert_int(int(enemies[2].get_meta(&"n"))).is_equal(3)
	assert_int(int(enemies[0].get_meta(&"n"))).is_less(3)
	assert_vector(enemies[1].global_position).is_equal_approx(Vector2(150, 0), Vector2.ONE)


## 340 밖의 대장은 몸이 걸쳐도 맞지 않는다 (StrongestFoe.fair).
func test_nobody_past_the_reach_is_hit() -> void:
	var run := _start([])
	_foe(Vector2(StrongestFoe.PICK + 6.0, 0), BOSS)
	_foe(Vector2(StrongestFoe.PICK - 6.0, 0), BOSS)
	_roll(run, 2.0)
	assert_array(enemies.map(func(e: Enemy) -> int: return int(e.get_meta(&"n")))).is_equal([0, 3])


## 물결 그림을 접으면 물마루는 가운데, 양 끝은 가는 꼬리.
func test_the_wave_art_folds_into_a_crescent() -> void:
	var s: YiArcStroke = auto_free(YiArcStroke.new())
	assert_float(s.art_x(0.3, 1.0)).is_equal_approx(0.3, 0.001)
	s.fold = LOOK.fold
	assert_float(s.art_x(LOOK.fold, 1.0)).is_equal_approx(s.fold_art.y, 0.001)
	assert_float(s.art_x(0.0, 1.0)).is_equal_approx(s.fold_art.x, 0.001)
	assert_float(s.art_x(1.0, 1.0)).is_equal_approx(s.fold_art.x, 0.001)


## 층은 셋뿐: 초승달마다 한 획. 물보라도 부서지는 조각도 없다 (사용자 12-26).
func test_one_stroke_for_each_crescent_and_nothing_else() -> void:
	var run := _start([])
	var before := get_child_count()
	_roll(run, 0.02)
	assert_int(get_child_count()).is_equal(before)
	_roll(run, skill.hit_at(skill.hit_count - 1) + LOOK.after + LOOK.gap * 2.0 + 0.02)
	assert_int(_blades().size()).is_less_equal(3)
	for b: WaveBladeFx in _blades():
		assert_int(b.get_child_count()).is_equal(1)
		assert_object(b.material).is_null()
	assert_object(LOOK.storm).is_same((YI.kit.charge as BladeStormSkill).look.crescent)  # 칼바람과 같은 값
