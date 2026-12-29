extends CardsV4Rig
## 유성 변형 둘 (32): 쓸어버리기 '쏟아지는 별' · 몰아치기 '꽂히는 별'. 떠도는 별을 대신하고, 한쪽은 여럿 한 번씩, 한쪽은 가장 센 적만 한 번.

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
	var o: OrbitStars = get_children().filter(func(n: Node) -> bool: return n is OrbitStars)[0]
	assert_float(o.tail).is_less_equal(TAU / 8.0)  # 꼬리 셋이 이어져 고리로 보이지 않게
	assert_float(o.tail_px).is_less_equal(o.glyph_radius * 2.0)  # 꼬리는 맞는 폭 안
	assert_object(o._tails).is_not_null()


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
	assert_float(stars[0].w).is_less(stars[-1].w)  # 바깥 물결일수록 크다


func test_dive_hits_only_the_strongest_once() -> void:
	var r := _finish(&"meteor_dive", [[Vector2(20, 0), SOLDIER], [Vector2(-90, 0), UnframedBoss.of(BOSS)], [Vector2(0, 80), MID]])
	assert_int(_orbits()).is_equal(0)
	_run(r.fx[0], 3.0)
	assert_array(_hits(r)).is_equal([0, 1, 0])
	assert_int(int(r.foes[1].get_meta(&"raw"))).is_equal(roundi(r.s.damage * r.s.dive_ratio))
	assert_bool(r.fx[0].is_queued_for_deletion()).is_true()


## 별 셋은 도는 자리에서 떠나 하늘 한 점에 모이고, 유성은 그 점에서 적의 발밑으로. 층은 적 예고 테와 그 밑 채움보다 아래.
func test_dive_gathers_in_the_sky_and_lands_at_the_feet() -> void:
	var r := _finish(&"meteor_dive", [[Vector2(-90, 0), BOSS]])
	var fx: StarDiveFx = r.fx[0]
	for i in StarDiveFx.STARS:
		assert_float(fx.spot(i, 0.0).distance_to(fx._home)).is_equal_approx(r.s.orbit_radius, 0.5)
		assert_float(fx.spot(i, fx.d.dive_gather).distance_to(fx.sky())).is_less(1.0)
	assert_float(fx._fall(fx.land_at()).distance_to(r.foes[0].global_position)).is_less(1.0)
	assert_int(fx.z_index).is_less(Enemy.ai_data().telegraph_rim_z - 1)


## 닿기 0.1초 전에 자리를 정한다: 그 뒤에 크게 뛰어 피하면 빗나간다.
func test_dive_misses_a_foe_that_leaps_after_the_lock() -> void:
	var r := _finish(&"meteor_dive", [[Vector2(40, 0), BOSS]])
	var fx: StarDiveFx = r.fx[0]
	_run(fx, fx.land_at() - fx.d.dive_lock * 0.5)
	r.foes[0].global_position += Vector2(400, 0)
	_run(fx, 3.0)
	assert_bool(fx.landed).is_true()
	assert_array(_hits(r)).is_equal([0])


## 터짐이 좁다: 자리를 정한 뒤 100px만 비켜도 빗나가고, 살짝(40) 밀린 것은 맞는다.
func test_dive_misses_a_foe_a_step_away() -> void:
	for step: float in [40.0, 100.0]:
		var r := _finish(&"meteor_dive", [[Vector2(40, 0), BOSS]])
		var fx: StarDiveFx = r.fx[0]
		_run(fx, fx.land_at() - fx.d.dive_lock * 0.5)
		r.foes[0].global_position += Vector2(step, 0)
		_run(fx, 3.0)
		assert_array(_hits(r)).override_failure_message("비킨 거리 %.0f" % step).is_equal([1 if step < 80.0 else 0])


## 쏟아지는 별의 맞는 끝은 떨어진 자리에서 340 안 (넓게를 다 골라도).
func test_rain_stays_inside_the_edge() -> void:
	var d := MeteorFormData.get_default()
	for r: float in [130.0, 200.0, 254.0, 320.0]:
		for s in StarRainFx.plan(r, d, 0.4):
			assert_float(Vector2(s.x, s.y).length() + d.rain_radius * s.w).is_less_equal(StrongestFoe.PICK + 0.01)
	assert_float(d.rain_edge).is_less_equal(StrongestFoe.PICK)


## 고른 적이 쓰러지면 남은 별은 다음 센 적에게.
func test_dive_moves_on_when_the_foe_falls() -> void:
	var r := _finish(&"meteor_dive", [[Vector2(40, 0), BOSS], [Vector2(-60, 0), SOLDIER]])
	r.foes[0].health.current = 0
	_run(r.fx[0], 3.0)
	assert_int(_hits(r)[0]).is_equal(0)
	assert_int(_hits(r)[1]).is_equal(1)


## 영웅이 쓰러진 뒤에는 이미 나온 변형도 치지 않고, 새로 나오지도 않는다.
func test_forms_stop_when_the_hero_falls() -> void:
	for form: StringName in [&"meteor_rain", &"meteor_dive"]:
		var r := _finish(form, [[Vector2(40, 0), BOSS], [Vector2(-60, 0), SOLDIER]])
		player.health.current = 0
		_run(r.fx[0], 4.0)
		assert_array(_hits(r)).override_failure_message(String(form)).is_equal([0, 0])
		MeteorForms.finish(r.s, ctx, Vector2.ZERO)
		assert_int(_fx().size()).is_equal(0)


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
			if n is StarRainFx or n is StarDiveFx or n is WaveRake:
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


## 대장이 받는 채움은 별이 정말 돌 때만 꺼진다: 변형을 고르면 도는 별이 없으니 넓게 장 수의 채움 그대로 (졸병 셈과 같은 갈림).
func test_the_boss_fill_stays_when_no_star_orbits() -> void:
	for form: StringName in [&"", &"meteor_rain", &"meteor_dive"]:
		var r := _finish(form, [[Vector2(40, 0), BOSS], [Vector2(60, 0), SOLDIER]])
		var s: MeteorSkill = r.s
		var w := SkillRows.wide_of(s.vfx_level)
		var fill := s.boss_by_wide[mini(w, s.boss_by_wide.size() - 1)]
		assert_float(fill).is_greater(1.0)
		assert_float(s.crowd_share(r.foes[0])).override_failure_message("대장 %s" % form).is_equal_approx(1.0 if form == &"" else fill, 0.001)
		assert_float(s.crowd_share(r.foes[1])).override_failure_message("졸병 %s" % form).is_equal_approx(s.crowd_orbit if form == &"" else s.crowd_by_wide[mini(w, s.crowd_by_wide.size() - 1)], 0.001)


## 완성의 도는 별은 영웅 둘레만 돈다: 그 끝이 안 닿는 먼 적은 앞 장의 몫을 그대로 받고 (완성을 골라 약해지지 않게), 닿는 적만 줄어든 몫. 대장도 같다.
func test_far_foes_keep_the_fill_of_the_cards() -> void:
	for wide: int in [3, 4]:
		var got := {}
		for full: bool in [false, true]:
			var cards := {&"meteor_wide": wide, &"meteor_dmg": wide}
			if full:
				cards[&"orbit_stars"] = 1
			var s := _build(SJ, cards).hero.kit.dash as MeteorSkill
			if not full:
				s.orbit_stars = 0
			enemies.clear()
			ctx.skill = s
			var edge := s.orbit_radius + s.orbit_px * 0.5
			var foes: Array[Enemy] = []
			for d: EnemyData in [SOLDIER, UnframedBoss.of(BOSS)]:
				for gap: float in [-4.0, 4.0]:  # 도는 별이 막 닿는 자리와 막 안 닿는 자리
					var e := _foe(Vector2.ZERO, d)
					e.global_position = Vector2(edge + SkillContext.edge_of(e) + gap, 0)
					foes.append(e)
			s.strike(ctx, Vector2(edge, 0), 1000, 300.0)
			for i in 60:
				await get_tree().physics_frame
			got[full] = foes.map(func(e: Enemy) -> int: return int(e.get_meta(&"raw")))
		var why := "넓게 %d장: 앞 장 %s 완성 %s (졸병 닿음·안 닿음, 대장 닿음·안 닿음)" % [wide, got[false], got[true]]
		for far: int in [1, 3]:
			assert_int(got[true][far]).override_failure_message(why).is_equal(got[false][far])
		for near: int in [0, 2]:
			assert_int(got[true][near]).override_failure_message(why).is_less(got[false][near])


## 쏟아지는 별: 터짐 그림의 보이는 반지름(그림의 0.43배)이 맞는 반경과 15% 안 (눌린 쪽까지, 37).
func test_star_rain_burst_matches_its_reach() -> void:
	var d := load("res://data/vfx/meteor_forms.tres") as MeteorFormData
	var seen := d.rain_land_px * 0.43
	assert_float(seen).is_between(d.rain_radius * 0.85, d.rain_radius * 1.15)
	assert_float(seen * StarRainFx.FLAT).is_greater_equal(d.rain_radius * 0.85)
