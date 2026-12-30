extends CardsV4Rig
## 해시계 변형 둘 (32): 쓸어버리기 '도는 그늘' · 몰아치기 '멎은 바늘'. 남는 그늘에 더해지고, 한쪽은 여럿 한 번씩, 한쪽은 가장 센 적만 한 번.

const SJ := preload("res://data/heroes/sejong.tres")
const DT := 1.0 / 60.0
const FULL := {&"sundial_long": 3, &"sundial_again": 3, &"sundial_shade": 1}

var spawner: EnemySpawner  ## 구역 번호를 보는 시험만 (SundialForms.zone_of)


func _finish(form: StringName, foes: Array) -> Dictionary:
	var s := _build(SJ, {&"sundial_long": 3, &"sundial_again": 3, &"sundial_shade": 1, form: 1}).hero.kit.counter as SundialSkill
	enemies.clear()
	var made: Array[Enemy] = []
	for f in foes:
		made.append(_foe(f[0], f[1]))
	ctx.skill = s
	return {"s": s, "foes": made, "fx": SundialForms.finish(ctx, s, Vector2.ZERO)}


func _hits(r: Dictionary) -> Array:
	return r.foes.map(func(e: Enemy) -> int: return int(e.get_meta(&"n")))


func _run(fx: Node, secs: float) -> void:
	fx.set_physics_process(false)
	for i in ceili(secs / DT):
		if not fx.is_queued_for_deletion():
			fx._physics_process(DT)


func after_test() -> void:
	super.after_test()
	spawner = null
	for n in get_children():
		if n is SundialTurnFx or n is SundialStabFx or n is SundialForms.Omen or n is SundialShade or n is TickDelay:
			n.free()


func _shades() -> int:
	return get_children().filter(func(n: Node) -> bool: return n is SundialShade).size()


## 남는 그늘은 변형을 골라도 그대로 깔린다. 도는 동안의 알림은 변형에만.
func test_form_comes_on_top_of_the_shade() -> void:
	for form: StringName in [&"", &"sundial_turn", &"sundial_stab"]:
		var cards := FULL.duplicate()
		if form != &"":
			cards[form] = 1
		var s := _build(SJ, cards).hero.kit.counter as SundialSkill
		enemies.clear()
		_foe(Vector2(40, 0), SOLDIER)
		ctx.skill = s
		assert_bool(SundialForms.picked(s)).is_equal(form != &"")
		s.cast(ctx, 0.0)
		assert_int(_shades()).override_failure_message(String(form)).is_equal(1)
		assert_int(get_children().filter(func(n: Node) -> bool: return n is SundialForms.Omen).size()).is_equal(0 if form == &"" else 1)
		for n in get_children():
			if n is SundialForms.Omen or n is SundialShade or n is TickDelay:
				n.free()


## 마지막 타 뒤 남은 그늘 그림은 0.3초 안에 판 전체가 똑같이 옅어져 사라진다 (38: 반쪽 원이 남아 보였다). 느려짐은 shade_time 그대로.
func test_shade_picture_goes_evenly_after_the_last_hit() -> void:
	for form: StringName in [&"", &"sundial_turn", &"sundial_stab"]:
		var cards := FULL.duplicate()
		if form != &"":
			cards[form] = 1
		var s := _build(SJ, cards).hero.kit.counter as SundialSkill
		ctx.skill = s
		for turns: int in [1, 5]:
			var z := SundialShade.lay(ctx, s, Vector2.ZERO, turns)
			z.set_physics_process(false)
			var ends := z.sweep * turns + SundialForms.last_hit(s)
			var inks := func(age: float) -> Array:
				z._age = age
				return range(SundialShade.PIECES).map(func(i: int) -> float: return snappedf(z.ink(z.sweep * i / SundialShade.PIECES), 0.001))
			var first := z.sweep * (SundialShade.PIECES - 1) / SundialShade.PIECES
			if form == &"":  # 변형 없는 완성은 전과 같다
				for age: float in [0.3, ends, ends + 0.4]:
					z._age = age
					assert_float(z.ink(0.2)).is_equal(z.depth(0.2))
			else:
				for age: float in [ends - 0.01, ends + 0.1, ends + 0.2]:
					var got: Array = inks.call(age)
					assert_float(got.min()).override_failure_message("%s %d바퀴 %.2f" % [form, turns, age]).is_equal(got.max())
				assert_float((inks.call(ends - 0.01) as Array).min()).is_equal(1.0)
				assert_float((inks.call(ends + 0.301) as Array).max()).is_equal(0.0)
				assert_float(z.depth(first)).is_greater(0.0)  # 느려짐은 아직 남는다
			assert_float(z.duration).is_equal_approx(z.sweep * turns + s.shade_time, 0.001)
			z.free()


func test_turn_hits_everyone_in_reach_once() -> void:
	var foes := []
	for i in 12:
		foes.append([Vector2.from_angle(TAU * i / 12.0) * (100.0 if i % 2 else 300.0), SOLDIER])
	foes.append([Vector2(600, 0), SOLDIER])
	var r := _finish(&"sundial_turn", foes)
	_run(r.fx, 3.0)
	assert_array(_hits(r).slice(0, 12)).contains_exactly([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1])
	assert_int(_hits(r)[12]).is_equal(0)
	assert_bool(r.fx.is_queued_for_deletion()).is_true()  # 끝에 남는 것이 없다


## 금빛 붓 띠의 바깥 끝은 바늘의 끝을 넘지 않는다 (그림의 끝 = 맞는 끝).
func test_the_gold_band_stays_inside_the_needle() -> void:
	var d := SundialFormData.get_default()
	assert_float(d.needle_reach * d.turn_brush_at.x + d.turn_brush_px).is_less_equal(d.needle_reach)


## 한꺼번에가 아니라 바늘이 도는 차례로 맞는다.
func test_turn_goes_round() -> void:
	var r := _finish(&"sundial_turn", [[Vector2(200, 5), SOLDIER], [Vector2(-200, 0), SOLDIER], [Vector2(200, -40), SOLDIER]])
	var fx: SundialTurnFx = r.fx
	_run(fx, fx.d.turn_grow + fx.d.turn_time * 0.3)
	assert_int(_hits(r).reduce(func(a: int, b: int) -> int: return a + b, 0)).is_less(3)
	_run(fx, 3.0)
	assert_array(_hits(r)).is_equal([1, 1, 1])


func test_turn_passes_bosses_by() -> void:
	var r := _finish(&"sundial_turn", [[Vector2(0, 100), BOSS], [Vector2(0, -100), SOLDIER]])
	_run(r.fx, 3.0)
	assert_array(_hits(r)).is_equal([0, 1])


func test_stab_hits_only_the_strongest_and_stops_soldiers() -> void:
	var r := _finish(&"sundial_stab", [[Vector2(20, 0), SOLDIER], [Vector2(-90, 0), UnframedBoss.of(BOSS)], [Vector2(0, 80), MID]])
	_run(r.fx, 3.0)
	assert_array(_hits(r)).is_equal([0, 1, 0])
	assert_int(int(r.foes[1].get_meta(&"raw"))).is_equal(roundi(r.s.damage * r.s.stab_ratio))
	assert_bool(r.foes[0].is_stunned()).is_true()
	assert_bool(r.foes[1].is_stunned()).is_false()
	assert_bool(r.foes[2].is_stunned()).is_false()


## 닿기 0.1초 전에 자리를 정한다: 그 전에는 따라가고, 그 뒤에 크게 뛰어 피하면 빗나간다.
func test_stab_misses_a_foe_that_leaps_after_the_lock() -> void:
	for late: bool in [false, true]:
		var r := _finish(&"sundial_stab", [[Vector2(40, 0), BOSS]])
		var fx: SundialStabFx = r.fx
		_run(fx, fx.land_at() - fx.d.stab_lock * (0.5 if late else 2.0))
		r.foes[0].global_position += Vector2(-250, 0)
		_run(fx, 3.0)
		assert_bool(fx.landed).is_true()
		assert_array(_hits(r)).override_failure_message("late %s" % late).is_equal([0 if late else 1])


## 바늘은 돌다가 적을 가리키며 멎고, 들렸다가 끝이 발밑에 꽂힌다. 몸 위 바늘은 적 예고 테와 그 밑 채움보다 아래.
func test_the_needle_stops_on_the_foe_and_lands_at_the_feet() -> void:
	var r := _finish(&"sundial_stab", [[Vector2(150, 0), BOSS]])
	var fx: SundialStabFx = r.fx
	assert_float(fx.left(0.0)).is_greater(1.0)
	assert_float(absf(fx.left(fx.land_at()))).is_less(0.02)
	assert_vector(fx._way).is_equal_approx(Vector2.RIGHT, Vector2.ONE * 0.01)
	assert_float(fx.lifted(fx.d.stab_rise)).is_equal(0.0)
	assert_float(fx.tip(fx.land_at() + fx.d.stab_dig_time).distance_to(fx.tip(fx.land_at()))).is_equal_approx(fx.d.stab_dig, 0.5)  # 닿은 뒤 더 박힌다
	assert_float(fx.lifted(fx.d.stab_rise + fx.d.stab_hold)).is_equal_approx(1.0, 0.001)
	assert_float(fx.lifted(fx.land_at())).is_equal(0.0)
	assert_float(fx.tip(fx.land_at()).length()).is_less(1.0)
	assert_float(fx.global_position.distance_to(r.foes[0].global_position)).is_less(1.0)
	assert_int(fx._over.z_index).is_less(Enemy.ai_data().telegraph_rim_z - 1)


func test_no_foe_no_stab() -> void:
	assert_object(_finish(&"sundial_stab", []).fx).is_null()


## 닿는 끝은 몸 가운데까지 340px (몸 너비는 더하지 않는다).
func test_turn_stops_at_its_reach() -> void:
	var r := _finish(&"sundial_turn", [[Vector2(336, 0), SOLDIER], [Vector2(344, 0), SOLDIER]])
	_run(r.fx, 3.0)
	assert_array(_hits(r)).is_equal([1, 0])


## 바늘이 도는 사이 쓰러지거나 구역을 넘기면 변형도, 판이 깨지는 한 방도 나오지 않는다.
func test_nothing_comes_after_a_fall_or_a_new_zone() -> void:
	for what: String in ["그대로", "구역", "쓰러짐"]:
		var s := _build(SJ, {&"sundial_long": 3, &"sundial_again": 3, &"sundial_shade": 1, &"sundial_turn": 1}).hero.kit.counter as SundialSkill
		spawner = auto_free(EnemySpawner.new())
		enemies.clear()
		var foe := _foe(Vector2(60, 0), SOLDIER)
		ctx.skill = s
		var waits: Array[TickDelay] = [SundialForms.start(ctx, s, Vector2.ZERO, 1), SundialBreak.start(ctx, s, Vector2.ZERO, {}, 1, 2)]
		if what == "구역":
			spawner.zone_gen += 1
		elif what == "쓰러짐":
			player.health.current = 0
		var omen := get_children().filter(func(n: Node) -> bool: return n is SundialForms.Omen and not n.is_queued_for_deletion())[0] as SundialForms.Omen
		_run(omen, DT)
		assert_bool(omen.is_queued_for_deletion()).override_failure_message(what).is_equal(what != "그대로")
		omen.free()
		for w in waits:
			w.set_physics_process(false)
			w.tick(10.0)
		var fx := get_children().filter(func(n: Node) -> bool: return n is SundialTurnFx)
		assert_int(fx.size()).override_failure_message(what).is_equal(1 if what == "그대로" else 0)
		assert_int(int(foe.get_meta(&"n"))).override_failure_message(what).is_equal(1 if what == "그대로" else 0)
		for n in fx:
			n.free()


## 그림자가 이미 지나간 자리로 걸어 들어온 적은 맞지 않고, 아직 안 지난 자리의 적은 맞는다.
func test_turn_does_not_hit_where_it_has_already_passed() -> void:
	var r := _finish(&"sundial_turn", [[Vector2(900, 0), SOLDIER], [Vector2(901, 0), SOLDIER]])
	var fx: SundialTurnFx = r.fx
	_run(fx, fx.d.turn_grow + fx.d.turn_time * 0.5)
	var now := fx.turned(fx._t)
	assert_float(now).is_between(2.0, 4.5)
	r.foes[0].global_position = Vector2.from_angle(fx.start_ang + fx.dir_sign * now * 0.4) * 150.0
	r.foes[1].global_position = Vector2.from_angle(fx.start_ang + fx.dir_sign * (now + 1.0)) * 150.0
	_run(fx, 3.0)
	assert_array(_hits(r)).is_equal([0, 1])


## 알림은 바늘이 다 도는 때까지만, 변형은 바늘이 선 그 각에서 이어 간다 (그사이 영웅이 돌아서도).
func test_the_form_goes_on_from_where_the_hand_stopped() -> void:
	var s := _build(SJ, {&"sundial_long": 3, &"sundial_again": 3, &"sundial_shade": 1, &"sundial_stab": 1}).hero.kit.counter as SundialSkill
	enemies.clear()
	_foe(Vector2(150, 0), BOSS)
	ctx.skill = s
	player.facing = Vector2.DOWN
	var wait := SundialForms.start(ctx, s, Vector2.ZERO, 2)
	wait.set_physics_process(false)
	var omen := get_children().filter(func(n: Node) -> bool: return n is SundialForms.Omen)[0] as SundialForms.Omen
	_run(omen, s.vfx_impact.piece_sweep * 2.0 - 0.1)
	assert_bool(omen.is_queued_for_deletion()).is_false()
	_run(omen, 0.3)
	assert_bool(omen.is_queued_for_deletion()).is_true()
	player.facing = Vector2.UP
	wait.tick(10.0)
	var fx := get_children().filter(func(n: Node) -> bool: return n is SundialStabFx)[0] as SundialStabFx
	assert_vector(fx.way(0.0)).is_equal_approx(Vector2.DOWN, Vector2.ONE * 0.01)
	assert_vector(fx.way(fx.land_at())).is_equal_approx(fx.plunge(), Vector2.ONE * 0.05)
	assert_vector(fx.way(fx.land_at())).is_equal_approx(Vector2(0.6, 0.8), Vector2.ONE * 0.05)  # 왼쪽 어깨 위에서 아래로
	assert_float(fx.tip(fx.d.stab_rise + fx.d.stab_hold).y).is_less(-100.0)  # 머리 위로 들렸다가
	fx.free()
	s.stab_ratio = 0.0
	s.turn_ratio = 0.6
	assert_float((SundialForms.finish(ctx, s, Vector2.ZERO, 1.0) as SundialTurnFx).start_ang).is_equal(1.0)


## 적이 어느 쪽에 있든, 도는 사이 걸어가도 바늘은 한 틱에 크게 튀지 않는다.
func test_the_needle_never_jumps() -> void:
	for i in 24:
		var r := _finish(&"sundial_stab", [[Vector2.from_angle(TAU * i / 24.0 + 0.02) * 150.0, BOSS]])
		var fx: SundialStabFx = r.fx
		fx.set_physics_process(false)
		var was := fx.way(0.0)
		while fx._t < fx.land_at():
			r.foes[0].global_position = r.foes[0].global_position.rotated(0.01)
			fx._physics_process(DT)
			assert_float(absf(was.angle_to(fx.way(fx._t)))).override_failure_message("쪽 %d, %.2f초" % [i, fx._t]).is_less(1.1)
			was = fx.way(fx._t)
		fx.free()
