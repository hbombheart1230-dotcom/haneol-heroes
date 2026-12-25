extends CardsV4Rig
## 해시계 변형 둘 (32): 쓸어버리기 '도는 그늘' · 몰아치기 '멎은 바늘'. 남는 그늘을 대신하고, 한쪽은 여럿 한 번씩, 한쪽은 가장 센 적만 한 번.

const SJ := preload("res://data/heroes/sejong.tres")
const DT := 1.0 / 60.0
const FULL := {&"sundial_long": 3, &"sundial_again": 3, &"sundial_shade": 1}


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
	for n in get_children():
		if n is SundialTurnFx or n is SundialStabFx or n is SundialShade or n is TickDelay:
			n.free()


func _shades() -> int:
	return get_children().filter(func(n: Node) -> bool: return n is SundialShade).size()


## 완성은 남는 그늘 그대로, 변형을 고르면 그늘이 깔리지 않는다.
func test_form_takes_the_place_of_the_shade() -> void:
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
		assert_int(_shades()).override_failure_message(String(form)).is_equal(1 if form == &"" else 0)
		for n in get_children():
			if n is SundialShade or n is TickDelay:
				n.free()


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


## 그림자는 돌다가 적을 가리키며 멎고, 금빛 획은 바깥에서 발밑으로. 몸 위 빛은 적 예고 테와 그 밑 채움보다 아래.
func test_shadow_stops_on_the_foe_and_the_stroke_lands_at_the_feet() -> void:
	var r := _finish(&"sundial_stab", [[Vector2(150, 0), BOSS]])
	var fx: SundialStabFx = r.fx
	assert_float(fx.left(0.0)).is_greater(1.0)
	assert_float(absf(fx.left(fx.land_at()))).is_less(0.02)
	assert_vector(fx._way).is_equal_approx(Vector2.RIGHT, Vector2.ONE * 0.01)
	assert_float(fx.tip(0.0).length()).is_greater(300.0)
	assert_float(fx.tip(fx.land_at()).length()).is_less(1.0)
	assert_float(fx.global_position.distance_to(r.foes[0].global_position)).is_less(1.0)
	assert_int(fx._over.z_index).is_less(Enemy.ai_data().telegraph_rim_z - 1)


func test_no_foe_no_stab() -> void:
	assert_object(_finish(&"sundial_stab", []).fx).is_null()
