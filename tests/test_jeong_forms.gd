extends CardsV4Rig
## 정음진 변형 둘 (32): 쓸어버리기 '흩날리는 글자' · 몰아치기 '찍히는 글자'. 완성의 스물여덟 자를 대신하고, 한쪽은 여럿 한 번씩, 한쪽은 가장 센 적만 한 번.

const SJ := preload("res://data/heroes/sejong.tres")
const DT := 1.0 / 60.0
const FULL := {&"jeong_wide": 3, &"jeong_dmg": 3, &"glyph_burst": 1}

var _was: Feedback
var _swapped := false


## 앞 시험이 남긴 난이도(보통이면 석 장에 완성이 저절로 얹혀 스물여덟 자가 두 번)에 기대지 않게.
func before_test() -> void:
	super.before_test()
	SkillGrowthData.mode = -1


func _finish(form: StringName, foes: Array) -> Dictionary:
	var cards := FULL.duplicate()
	if form != &"":
		cards[form] = 1
	var s := _build(SJ, cards).hero.kit.tap as JeongeumSkill
	enemies.clear()
	var made: Array[Enemy] = []
	for f in foes:
		made.append(_foe(f[0], f[1]))
	ctx.skill = s
	ctx.projectile_scene = preload("res://scenes/projectile.tscn")
	JeongForms.finish(s, ctx, Vector2.ZERO)
	return {"s": s, "foes": made, "fx": _fx()}


func _fx() -> Array:
	return get_children().filter(func(n: Node) -> bool: return (n is StampLetterFx or n is GaleLettersFx) and not n.is_queued_for_deletion())


func _letters() -> int:
	return get_children().filter(func(n: Node) -> bool: return n is GlyphWriter).size()


func _run(fx: Node, secs: float) -> void:
	fx.set_physics_process(false)
	for i in ceili(secs / DT):
		if not fx.is_queued_for_deletion():
			fx._physics_process(DT)


## 층을 보는 시험만: 바닥 층 값을 아는 Feedback (트리에 넣지 않는다).
func _feedback() -> void:
	_was = Feedback.instance
	var fb: Feedback = auto_free(Feedback.new())
	fb.fx = auto_free(FxLayer.new())
	add_child(fb.fx)
	Feedback.instance = fb
	_swapped = true


func after_test() -> void:
	super.after_test()
	if _swapped:
		Feedback.instance = _was
		_swapped = false
	for n in get_children():
		if n is StampLetterFx or n is GaleLettersFx or n is GlyphWriter or n is Projectile or n is OrbitGlyphs:
			n.free()


func test_stamp_hits_only_the_strongest_once() -> void:
	var r := _finish(&"jeong_stamp", [[Vector2(20, 0), SOLDIER], [Vector2(-90, 0), UnframedBoss.of(BOSS)], [Vector2(0, 80), MID]])
	assert_int(r.fx.size()).is_equal(1)
	assert_int(_letters()).is_equal(0)  # 스물여덟 자와 함께 나오지 않는다
	_run(r.fx[0], 3.0)
	assert_array(r.foes.map(func(e: Enemy) -> int: return int(e.get_meta(&"n")))).is_equal([0, 1, 0])
	assert_int(int(r.foes[1].get_meta(&"raw"))).is_equal(roundi(r.s.damage * r.s.stamp_ratio))
	assert_bool(r.fx[0].is_queued_for_deletion()).is_true()


## 내려찍는 0.15초만 도는 글자 층, 그때도 적 예고(테와 그 밑 채움)보다 아래. 앞뒤로는 바닥 층.
func test_stamp_is_over_bodies_only_while_it_lands() -> void:
	_feedback()
	var r := _finish(&"jeong_stamp", [[Vector2(40, 0), BOSS]])
	var fx: StampLetterFx = r.fx[0]
	fx.set_physics_process(false)
	var up := 0
	while not fx.is_queued_for_deletion():
		fx._physics_process(DT)
		up += 1 if fx._up else 0
		assert_bool(fx.z_index == fx.over).is_equal(fx._up)  # 그 밖에는 늘 바닥 층
		if not fx._up:
			assert_int(fx.z_index).is_equal(Feedback.instance.feel.skill_art_z)
		assert_int(fx.z_index).is_less(Enemy.ai_data().telegraph_rim_z - 1)
	assert_float(up * DT).is_equal_approx(fx.d.stamp_down + fx.d.stamp_press, 0.03)
	assert_bool(fx._up).is_false()


func test_stamp_fits_the_foe() -> void:
	var last := 0.0
	for kind: EnemyData in [SOLDIER, preload("res://data/enemies/elite_warrior.tres"), BOSS]:
		var fx: StampLetterFx = _finish(&"jeong_stamp", [[Vector2(40, 0), kind]]).fx.back()
		var k := fx.size() / fx.tall
		assert_float(k).is_greater(last)
		last = k


func test_no_foe_no_stamp_and_a_dead_foe_is_not_hit() -> void:
	assert_int(_finish(&"jeong_stamp", []).fx.size()).is_equal(0)
	assert_int(_letters()).is_equal(0)
	var r := _finish(&"jeong_stamp", [[Vector2(40, 0), SOLDIER]])
	r.foes[0].health.current = 0
	_run(r.fx[0], 3.0)
	assert_int(int(r.foes[0].get_meta(&"n"))).is_equal(0)


func test_gale_hits_everyone_once_and_pushes_grunts_out() -> void:
	var r := _finish(&"jeong_gale", [[Vector2(60, 0), SOLDIER], [Vector2(-200, 0), SOLDIER], [Vector2(0, 240), SOLDIER], [Vector2(0, -120), BOSS], [Vector2(900, 0), SOLDIER]])
	assert_int(r.fx.size()).is_equal(1)
	assert_int(_letters()).is_equal(0)
	_run(r.fx[0], 3.0)
	assert_array(r.foes.map(func(e: Enemy) -> int: return int(e.get_meta(&"n")))).is_equal([1, 1, 1, 1, 0])
	assert_int(int(r.foes[3].get_meta(&"raw"))).is_equal(roundi(r.s.damage * r.s.gale_ratio * r.fx[0].d.gale_boss))
	assert_int(int(r.foes[0].get_meta(&"raw"))).is_equal(r.s.filled(roundi(r.s.damage * r.s.gale_ratio), r.foes[0]))  # 졸병 채움 (넓게 3장)
	assert_bool(r.fx[0].is_queued_for_deletion()).is_true()


## 고리가 있던 자리에서 272(정음진 넓게 4장의 맞는 끝) 밖은 글자가 스쳐도 안 맞는다. 글자가 나간 뒤 영웅이 옮겨 가도 그대로 (메인·통합 12-26).
func test_gale_stays_within_the_widest_ring() -> void:
	var r := _finish(&"jeong_gale", [[Vector2(262, 0), SOLDIER], [Vector2(-310, 0), SOLDIER], [Vector2(0, 385), SOLDIER]])
	player.global_position = Vector2(-200, 0)
	_run(r.fx[0], 3.0)
	assert_array(r.foes.map(func(e: Enemy) -> int: return int(e.get_meta(&"n")))).is_equal([1, 0, 0])
	assert_float(r.fx[0].d.gale_reach + r.fx[0].d.gale_px * 0.4).is_equal_approx(272.0, 1.0)


func test_finish_without_a_form_is_unchanged() -> void:
	var r := _finish(&"", [[Vector2(60, 0), SOLDIER]])
	assert_int(r.s.burst_glyphs).is_equal(28)
	assert_int(r.fx.size()).is_equal(0)
	assert_int(_letters()).is_equal(1)
	var plain := (SJ.kit.tap as JeongeumSkill)
	assert_bool(JeongForms.has_finish(plain)).is_false()  # 0장은 끝마무리 없음


## 도는 고리에 또 써서 이어 갈 때도 고른 변형이 나온다. 앞서 찍힌 글자는 겹치지 않게 마르기 시작한다.
func test_recast_brings_the_form_and_dries_the_last_letter() -> void:
	var s := _build(SJ, {&"jeong_wide": 3, &"jeong_dmg": 3, &"jeong_stamp": 1}).hero.kit.tap as JeongeumSkill
	var foe := _foe(Vector2(120, 0), BOSS)
	ctx.skill = s
	ctx.projectile_scene = preload("res://scenes/projectile.tscn")
	s.cast(ctx, 0.0)
	assert_int(_fx().size()).is_equal(0)  # 고리가 도는 동안은 아직
	s.cast(ctx, 0.0)
	assert_int(_letters()).is_equal(0)
	assert_int(_fx().size()).is_equal(1)
	var first: StampLetterFx = _fx()[0]
	_run(first, 0.6)
	assert_bool(first.stamped).is_true()
	StampLetterFx.spawn(ctx, foe, 1)
	assert_float(first._t).is_greater_equal(first._hit_at + first.d.stamp_stay)


## 고리가 다 돌아 끝날 때 (실제 길): 고른 변형만 한 번, 스물여덟 자는 없다.
func test_ring_end_fires_the_picked_form_once() -> void:
	for form: StringName in [&"jeong_gale", &"jeong_stamp"]:
		var s := _build(SJ, {&"jeong_wide": 3, &"jeong_dmg": 3, &"glyph_burst": 1, form: 1}).hero.kit.tap as JeongeumSkill
		enemies.clear()
		_foe(Vector2(120, 0), BOSS)
		ctx.skill = s
		ctx.projectile_scene = preload("res://scenes/projectile.tscn")
		s.cast(ctx, 0.0)
		var ring: OrbitGlyphs = get_children().filter(func(n: Node) -> bool: return n is OrbitGlyphs and not (n as OrbitGlyphs).show_only)[0]
		ring.end_now()
		assert_int(_fx().size()).override_failure_message(String(form)).is_equal(1)
		assert_int(_letters()).is_equal(0)
		for n in get_children():
			if n is OrbitGlyphs or n is StampLetterFx or n is GaleLettersFx:
				n.free()


## 날아오는 사이 고른 적이 쓰러지면 둘레의 다음 센 적에게 옮겨 가 찍힌다.
func test_stamp_moves_on_when_the_foe_falls() -> void:
	var r := _finish(&"jeong_stamp", [[Vector2(40, 0), BOSS], [Vector2(-60, 0), SOLDIER]])
	r.foes[0].health.current = 0
	_run(r.fx[0], 3.0)
	assert_array(r.foes.map(func(e: Enemy) -> int: return int(e.get_meta(&"n")))).is_equal([0, 1])


## 찍히기 0.1초 전에 자리를 정한다: 그 앞의 움직임은 따라가고, 그 뒤에 크게 뛰면 빗나간다.
func test_stamp_misses_a_foe_that_leaps_after_the_lock() -> void:
	for late: bool in [false, true]:
		var r := _finish(&"jeong_stamp", [[Vector2(40, 0), BOSS]])
		var fx: StampLetterFx = r.fx.back()
		fx.set_physics_process(false)
		var foe: Enemy = r.foes[0]
		_run(fx, fx._hit_at - (fx.d.stamp_lock * 0.5 if late else fx.d.stamp_lock + 0.2))
		foe.global_position += Vector2(200, 0)
		_run(fx, 3.0)
		assert_bool(fx.stamped).is_true()
		assert_int(int(foe.get_meta(&"n"))).override_failure_message("늦게 뜀 %s" % late).is_equal(0 if late else 1)
		fx.free()


## 고리 자리에서 PICK 밖의 적은 고르지도, 밖으로 따라가지도 않는다. 세운 것과 숨은 적도 고르지 않는다.
func test_stamp_stays_in_reach() -> void:
	assert_int(_finish(&"jeong_stamp", [[Vector2(StrongestFoe.PICK + 30, 0), BOSS]]).fx.size()).is_equal(0)
	var r := _finish(&"jeong_stamp", [[Vector2(300, 0), BOSS]])
	var fx: StampLetterFx = r.fx.back()
	r.foes[0].global_position = Vector2(700, 0)
	_run(fx, 3.0)
	assert_float(fx.global_position.length()).is_less_equal(StrongestFoe.PICK + 0.1)
	assert_int(int(r.foes[0].get_meta(&"n"))).is_equal(0)


## 대장이 고리를 떨쳐 깨도 (BossShake) 찍히는 글자는 그 대장에게 절반 피해로 한 번. 완성과 흩날리는 글자는 그대로 없다.
func test_shaken_ring_still_stamps_for_half() -> void:
	for form: StringName in [&"", &"jeong_gale", &"jeong_stamp"]:
		var cards := FULL.duplicate()
		if form != &"":
			cards[form] = 1
		var s := _build(SJ, cards).hero.kit.tap as JeongeumSkill
		enemies.clear()
		var foe := _foe(Vector2(120, 0), BOSS)
		ctx.skill = s
		ctx.projectile_scene = preload("res://scenes/projectile.tscn")
		s.cast(ctx, 0.0)
		for n in get_children():
			if n is OrbitGlyphs and not (n as OrbitGlyphs).show_only:
				(n as OrbitGlyphs).shatter(foe)
		assert_int(_letters()).is_equal(0)
		assert_int(_fx().size()).override_failure_message(String(form)).is_equal(1 if form == &"jeong_stamp" else 0)
		if form == &"jeong_stamp":
			foe.set_meta(&"n", 0)
			_run(_fx()[0], 3.0)
			assert_int(int(foe.get_meta(&"n"))).is_equal(1)
			assert_int(int(foe.get_meta(&"raw"))).is_equal(roundi(s.damage * s.stamp_ratio * 0.5))


func test_cards_open_both_sides() -> void:
	var two := FormSides.cards(SJ, &"tap")
	assert_array(two.map(func(u: UpgradeDef) -> String: return String(u.id))).is_equal(["jeong_gale", "jeong_stamp"])
	for u in two:
		assert_int(u.line.replace(" ", "").length()).is_less_equal(12)
		assert_str(u.description).not_contains("%")


## 저마다 제 자리에서 이긴다 (메인 12-26): 떼에서는 쓸어버리기 > 완성, 대장에게는 몰아치기 > 완성 > 쓸어버리기. 표 줄 [sj-form].
func test_each_side_wins_in_its_own_place() -> void:
	var crowd := []
	for i in 24:  # 가운데에서 넓게 4장의 맞는 끝까지 고르게
		crowd.append([Vector2.from_angle(i * 2.4) * lerpf(40.0, 272.0, sqrt(i / 23.0)), SOLDIER])
	var raw := {}
	for form: StringName in [&"", &"jeong_gale", &"jeong_stamp"]:
		var got := []
		var bosses := []
		for x: float in [40.0, 120.0, 200.0, 280.0]:  # 대장이 고리 가운데에서 벗어난 만큼
			bosses.append([[Vector2(x, 0), BOSS]])
		for foes: Array in [crowd] + bosses:
			var r := _finish(form, foes)
			for i in 150:
				await get_tree().physics_frame
			got.append(r.foes.reduce(func(n: int, e: Enemy) -> int: return n + int(e.get_meta(&"raw")), 0))
			for e: Enemy in r.foes:
				e.free()
		raw[form] = [got[0], (got[1] + got[2] + got[3] + got[4]) / 4.0]
		print("[sj-form] %s 졸병 스물넷 %d · 대장 한 번에 %.1f %s" % [form if form else &"완성", got[0], raw[form][1], got.slice(1)])
	assert_int(raw[&"jeong_gale"][0]).is_greater(raw[&""][0])
	assert_int(raw[&"jeong_stamp"][0]).is_less(raw[&""][0])
	assert_float(raw[&"jeong_stamp"][1]).is_greater(raw[&""][1])
	assert_float(raw[&"jeong_gale"][1]).is_less(raw[&""][1])


## 영웅이 쓰러진 뒤에는 이미 나온 글자도 치지 않고, 새로 나오지도 않는다.
func test_forms_stop_when_the_hero_falls() -> void:
	for form: StringName in [&"jeong_gale", &"jeong_stamp"]:
		var r := _finish(form, [[Vector2(40, 0), BOSS], [Vector2(-60, 0), SOLDIER]])
		player.health.current = 0
		_run(r.fx[0], 3.0)
		assert_array(r.foes.map(func(e: Enemy) -> int: return int(e.get_meta(&"n")))).override_failure_message(String(form)).is_equal([0, 0])
		JeongForms.finish(r.s, ctx, Vector2.ZERO)
		assert_int(_fx().size()).is_equal(0)


## 끝마무리를 이미 찍은 고리가 스러지는 사이 대장이 떨쳐도 한 번 더 찍지 않는다.
func test_a_fading_ring_does_not_stamp_twice() -> void:
	var s := _build(SJ, {&"jeong_wide": 3, &"jeong_dmg": 3, &"glyph_burst": 1, &"jeong_stamp": 1}).hero.kit.tap as JeongeumSkill
	enemies.clear()
	var foe := _foe(Vector2(40, 0), BOSS)
	ctx.skill = s
	var o := OrbitGlyphs.new()
	o.show_only = true
	o.set_physics_process(false)
	add_child(o)
	JeongForms.arm(o, s, ctx)
	o.fade_out(0.15)
	assert_int(_fx().size()).is_equal(1)
	o.shatter(foe)
	assert_int(_fx().size()).is_equal(1)
