extends CardsV4Rig
## 유성 변형 둘 (32): 쓸어버리기 '쏟아지는 별' · 몰아치기 '꽂히는 별'. 떠도는 별을 대신하고, 한쪽은 여럿 한 번씩, 한쪽은 가장 센 적에게 별마다 한 번.

const SJ := preload("res://data/heroes/sejong.tres")
const DT := 1.0 / 60.0
const FULL := {&"meteor_wide": 3, &"meteor_dmg": 3, &"orbit_stars": 1}


func _finish(form: StringName, foes: Array) -> Dictionary:
	var cards := FULL.duplicate()
	if form != &"":
		cards[form] = 1
	var s := _build(SJ, cards).hero.kit.dash as MeteorSkill
	enemies.clear()
	var made: Array[Enemy] = []
	for f in foes:
		made.append(_foe(f[0], f[1]))
	ctx.skill = s
	MeteorForms.finish(s, ctx, Vector2.ZERO)
	return {"s": s, "foes": made, "fx": _fx()}


func _fx() -> Array:
	return get_children().filter(func(n: Node) -> bool: return (n is StarRainFx or n is StarDiveFx) and not n.is_queued_for_deletion())


func _orbits() -> int:
	return get_children().filter(func(n: Node) -> bool: return n is OrbitStars and not n.is_queued_for_deletion()).size()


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
		if n is StarRainFx or n is StarDiveFx or n is OrbitGlyphs:
			n.free()


func test_completion_without_a_form_still_orbits() -> void:
	var r := _finish(&"", [[Vector2(40, 0), BOSS]])
	assert_int(r.fx.size()).is_equal(0)
	assert_int(_orbits()).is_equal(1)


func test_rain_hits_many_once_each() -> void:
	var foes := []
	for i in 12:
		foes.append([Vector2.from_angle(TAU * i / 12.0) * 200.0, SOLDIER])
	var r := _finish(&"meteor_rain", foes)
	assert_int(r.fx.size()).is_equal(1)
	assert_int(_orbits()).is_equal(0)
	_run(r.fx[0], 3.0)
	assert_int(_hits(r).max()).is_equal(1)
	assert_int(_hits(r).count(1)).is_greater_equal(9)  # 떼의 거의 모두
	assert_bool(r.fx[0].is_queued_for_deletion()).is_true()


## 물결은 안에서 밖으로, 뒤 별이 앞 별보다 먼저 닿지 않는다.
func test_rain_spreads_outward() -> void:
	var d := MeteorFormData.get_default()
	var stars := StarRainFx.plan(130.0, d, 0.0)
	assert_int(stars.size()).is_equal(Array(d.rain_waves).reduce(func(a: int, b: int) -> int: return a + b, 0))
	for i in range(1, stars.size()):
		assert_float(stars[i].z).is_greater_equal(stars[i - 1].z)
	assert_float(Vector2(stars[0].x, stars[0].y).length()).is_less(Vector2(stars[-1].x, stars[-1].y).length())


func test_dive_hits_only_the_strongest_once_a_star() -> void:
	var r := _finish(&"meteor_dive", [[Vector2(20, 0), SOLDIER], [Vector2(-90, 0), UnframedBoss.of(BOSS)], [Vector2(0, 80), MID]])
	assert_int(_orbits()).is_equal(0)
	var n := MeteorFormData.get_default().dive_stars
	_run(r.fx[0], 3.0)
	assert_array(_hits(r)).is_equal([0, n, 0])
	assert_int(int(r.foes[1].get_meta(&"raw"))).is_equal(roundi(r.s.damage * r.s.dive_ratio) * n)
	assert_bool(r.fx[0].is_queued_for_deletion()).is_true()


## 별은 도는 자리에서 떠나 적에게 닿는다. 층은 적 예고 테와 그 밑 채움보다 아래.
func test_dive_flies_from_the_orbit_to_the_foe() -> void:
	var r := _finish(&"meteor_dive", [[Vector2(-90, 0), BOSS]])
	var fx: StarDiveFx = r.fx[0]
	assert_float(fx.spot(0, 0.0).length()).is_equal_approx(r.s.orbit_radius, 0.5)
	assert_float(fx.spot(0, fx.leaves(0) + fx.d.dive_time).distance_to(fx._aim - fx.global_position)).is_less(1.0)
	assert_int(fx.z_index).is_less(Enemy.ai_data().telegraph_rim_z - 1)


## 고른 적이 쓰러지면 남은 별은 다음 센 적에게.
func test_dive_moves_on_when_the_foe_falls() -> void:
	var r := _finish(&"meteor_dive", [[Vector2(40, 0), BOSS], [Vector2(-60, 0), SOLDIER]])
	r.foes[0].health.current = 0
	_run(r.fx[0], 3.0)
	assert_int(_hits(r)[0]).is_equal(0)
	assert_int(_hits(r)[1]).is_greater(0)


## 실제 시전 길: 별이 떨어지면 고른 변형만 한 번.
func test_cast_fires_the_picked_form_once() -> void:
	for form: StringName in [&"meteor_rain", &"meteor_dive"]:
		var cards := FULL.duplicate()
		cards[form] = 1
		var s := _build(SJ, cards).hero.kit.dash as MeteorSkill
		enemies.clear()
		_foe(Vector2(40, 0), BOSS)
		ctx.skill = s
		var run := s.cast(ctx, 0.0)
		for i in 120:
			if run.tick(DT):
				break
		assert_int(_fx().size()).override_failure_message(String(form)).is_equal(1)
		assert_int(_orbits()).is_equal(0)
		for n in get_children():
			if n is StarRainFx or n is StarDiveFx or n is BeatHits:
				n.free()


func test_no_foe_no_dive() -> void:
	assert_int(_finish(&"meteor_dive", []).fx.size()).is_equal(0)


## 저마다 제 자리에서 이긴다: 떼에서는 쏟아지는 별 > 떠도는 별, 대장에게는 꽂히는 별 > 떠도는 별 > 쏟아지는 별. 표 줄 [sj-form].
func test_each_side_wins_in_its_own_place() -> void:
	var crowd := []
	for i in 24:
		crowd.append([Vector2.from_angle(i * 2.4) * lerpf(40.0, 340.0, sqrt(i / 23.0)), SOLDIER])
	var raw := {}
	for form: StringName in [&"", &"meteor_rain", &"meteor_dive"]:
		var got := []
		for foes: Array in [crowd, [[Vector2(60, 0), BOSS]], [[Vector2(120, 0), BOSS]], [[Vector2(180, 0), BOSS]]]:
			var r := _finish(form, foes)
			for i in 270:
				await get_tree().physics_frame
			got.append(r.foes.reduce(func(n: int, e: Enemy) -> int: return n + int(e.get_meta(&"raw")), 0))
			for n in get_children():
				if n is OrbitGlyphs:
					n.free()
			for e: Enemy in r.foes:
				e.free()
		raw[form] = [got[0], (got[1] + got[2] + got[3]) / 3.0]
		print("[sj-form] %s 졸병 스물넷 %d · 대장 %.1f %s" % [form if form else &"떠도는 별", got[0], raw[form][1], got.slice(1)])
	assert_int(raw[&"meteor_rain"][0]).is_greater(raw[&""][0])
	assert_int(raw[&"meteor_dive"][0]).is_less(raw[&""][0])
	assert_float(raw[&"meteor_dive"][1]).is_greater(raw[&""][1])
	assert_float(raw[&"meteor_rain"][1]).is_less(raw[&""][1])
