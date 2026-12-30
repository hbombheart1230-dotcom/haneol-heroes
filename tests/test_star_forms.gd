extends CardsV4Rig
## 성좌진 변형 둘 (32): 쓸어버리기 '터지는 별' · 몰아치기 '모이는 별빛'. 거듭 긋기를 대신하고, 한쪽은 여럿 한 번씩, 한쪽은 가장 센 적만 한 번.

const SJ := preload("res://data/heroes/sejong.tres")
const DT := 1.0 / 60.0
const FULL := {&"star_dmg": 3, &"star_more": 3, &"star_redraw": 1}
const PTS: Array[Vector2] = [Vector2(-110, 0), Vector2(0, -60), Vector2(110, 0)]


func _finish(form: StringName, foes: Array) -> Dictionary:
	var cards := FULL.duplicate()
	if form != &"":
		cards[form] = 1
	var s := _build(SJ, cards).hero.kit.charge as ConstellationSkill
	enemies.clear()
	var made: Array[Enemy] = []
	for f in foes:
		made.append(_foe(f[0], f[1]))
	ctx.skill = s
	return {"s": s, "foes": made, "fx": StarForms.finish(s, ctx, PackedVector2Array(PTS))}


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
		if n is StarPopFx or n is StarGatherFx:
			n.free()


func test_completion_without_a_form_still_redraws() -> void:
	var r := _finish(&"", [[Vector2(40, 0), BOSS]])
	assert_object(r.fx).is_null()
	assert_int(r.s.redraws).is_greater(0)
	assert_bool(StarForms.picked(r.s)).is_false()


## 줄이 가늘어진 몫: 졸병만 넓게 장 수마다, 거듭 긋는 완성은 조금 더. 대장·0장과 많이만은 그대로.
func test_the_thin_line_keeps_its_share() -> void:
	SkillGrowthData.mode = 0  # 보통: 한 줄 석 장이면 다 찬다
	var one := PackedInt32Array([1000])
	var d := StarFormData.get_default()
	var r := _finish(&"", [[Vector2(40, 0), SOLDIER], [Vector2(-40, 0), BOSS]])
	assert_int(StarForms.line_share(r.s, r.foes[0], one)[0]).is_equal(roundi(1000 * d.line_by_wide[3] * d.line_crowd))
	assert_int(StarForms.line_share(r.s, r.foes[1], one)[0]).is_equal(1000)
	for cards: Dictionary in [{}, {&"star_more": 2}]:
		assert_array(StarForms.line_share(_build(SJ, cards).hero.kit.charge as ConstellationSkill, r.foes[0], one)).is_equal(one)


## 별 줄은 가늘어도 마지막 땅 갈라짐은 31 크기 그대로 (사용자 12-26), 그림과 맞는 곳이 같다. 0장은 별 줄과 같다.
func test_the_cracked_ground_keeps_its_31_size() -> void:
	SkillGrowthData.mode = 1
	var want := [62.0, 83.0, 111.0, 148.0, 197.0]
	for n in 5:
		var s := SkillGrowthData.get_default().scaled_def(_build(SJ, {&"star_dmg": n} if n > 0 else {}).hero.kit.charge) as ConstellationSkill
		assert_float(StarForms.seam_width(s)).is_equal_approx(want[n], 0.6)
		var hold := ConstellationHold.new(s, ctx, PackedVector2Array(PTS), 1.2)
		if hold._art:
			assert_float(hold._art.width).is_equal_approx(want[n] + s.line_edge_px * 2.0, 0.6)


## 완성의 그림 (메인 12-26): 금빛 살·갈색 조각 없이, 흰 붓빛은 절반 넓이로 영웅 밖에서. 0장은 29 그대로, 변형도 짝패의 사본도 완성.
func test_the_finish_drops_the_fans_and_shards() -> void:
	SkillGrowthData.mode = 0  # 보통: 한 줄 석 장이면 다 찬다
	var bare := _build(SJ, {}).hero.kit.charge as ConstellationSkill
	assert_bool(StarForms.finished(bare)).is_false()
	assert_int(bare.effective_hit_style()).is_equal(bare.hit_style)
	for form: StringName in [&"", &"star_pop", &"star_gather"]:
		var s := _finish(form, []).s as ConstellationSkill
		assert_bool(StarForms.finished(s)).is_true()
		assert_bool(StarForms.finished(s.duplicate())).is_true()
		assert_int(s.effective_hit_style()).is_equal(6)
	var l := bare.link_light
	assert_float(l.finish_link.strip_light.bleed_k).is_equal_approx(l.link.strip_light.bleed_k * 0.5, 0.01)
	assert_bool(l.on_link(Vector2.ZERO, Vector2(80, 0), 0, 1.0, Vector2.ZERO, true)).is_false()
	assert_bool(l.on_link(Vector2.ZERO, Vector2(200, 0), 0, 1.0, Vector2.ZERO, true)).is_true()
	assert_float(StarForms.link_k(bare)).is_equal_approx(l.stroke_px.x, 0.01)  # 별 사이 붓 줄은 0장에서 가늘고 완성에서 가장 굵다
	assert_float(StarForms.link_k(_finish(&"", []).s as ConstellationSkill)).is_equal_approx(l.stroke_px.y, 0.01)
	var fx: StarRayFx = auto_free(StarRayFx.new())
	fx.add(Vector2.ZERO, 100.0, 0.0, false)
	assert_int(fx.ray_count()).is_equal(0)
	assert_int(fx.spark_count()).is_greater(0)


## 별 사이 붓 줄 (36): 줄 하나에 획 하나. 거듭 반짝이면 겹쳐 긋지 않고 있던 획이 다시 젖는다. 영웅이 조금 움직여 시작점이 달라도 같다.
func test_a_link_is_one_stroke_that_flashes_again() -> void:
	var was := Feedback.instance
	var fb: Feedback = auto_free(Feedback.new())
	fb.fx = auto_free(FxLayer.new())
	add_child(fb.fx)
	add_child(fb)
	Feedback.instance = fb
	var l := (_build(SJ, {}).hero.kit.charge as ConstellationSkill).link_light
	var a := StarLineFx.spawn(l, Vector2.ZERO, Vector2(200, 0), 11.0)
	assert_object(a).is_not_null()
	a._process(l.stroke_life - 0.02)
	assert_object(StarLineFx.spawn(l, Vector2(l.finish_clear, 0), Vector2(200, 0), 11.0)).is_same(a)
	assert_float(a._t).is_equal_approx(l.stroke_draw, 0.001)
	var look := func(k: String) -> float: return float((a.material as ShaderMaterial).get_shader_parameter(k))
	assert_float(look.call("heat")).is_equal_approx(l.stroke_again_heat, 0.001)  # 거듭 치는 틀에 가장 굵되 처음 그을 때보다 희지 않다 (37)
	assert_float(l.stroke_again_heat).is_less(1.0)
	var fat: float = look.call("thick")
	assert_float(fat).is_greater(11.0 * 1.4)
	a._process(StarLineFx.FLASH)
	assert_float(look.call("thick")).is_equal_approx(11.0, 0.01)
	var b: StarLineFx = auto_free(StarLineFx.spawn(l, Vector2(200, 0), Vector2(300, 90), 11.0))
	assert_object(b).is_not_same(a)
	a._process(l.stroke_life)
	assert_bool(a.is_queued_for_deletion()).is_true()
	var c: StarLineFx = auto_free(StarLineFx.spawn(l, Vector2(0, 300), Vector2(200, 300), 16.0, true))  # 패를 고른 획: 그은 뒤 실선으로, 거듭 반짝여도 다시 굵은 잎이 되지 않는다 (38)
	c._process(l.stroke_draw)
	assert_float(float((c.material as ShaderMaterial).get_shader_parameter("thick"))).is_equal_approx(16.0, 0.01)
	c._process(l.stroke_rest_time)
	StarLineFx.spawn(l, Vector2(0, 300), Vector2(200, 300), 16.0, true)
	assert_float(float((c.material as ShaderMaterial).get_shader_parameter("thick"))).is_less(16.0 * 0.6)
	Feedback.instance = was


## 유성 완성: 곧게 솟는 금빛 줄기 없음, 돌은 그대로.
func test_the_meteor_lands_without_straight_streaks() -> void:
	var m := SJ.kit.dash as MeteorSkill
	assert_bool(m.land_hit.jets).is_false()
	assert_bool(m.land_hit.chips).is_true()


func test_pop_hits_many_once_each() -> void:
	var foes := []
	for p in PTS:
		for i in 4:
			foes.append([p + Vector2.from_angle(TAU * i / 4.0) * 60.0, SOLDIER])
	var r := _finish(&"star_pop", foes)
	_run(r.fx, 4.0)
	assert_int(_hits(r).max()).is_equal(1)
	assert_int(_hits(r).min()).is_equal(1)
	assert_bool(r.fx.is_queued_for_deletion()).is_true()


func test_gather_hits_only_the_strongest_once() -> void:
	var r := _finish(&"star_gather", [[Vector2(20, 0), SOLDIER], [Vector2(-90, 0), UnframedBoss.of(BOSS)], [Vector2(0, 80), MID]])
	_run(r.fx, 4.0)
	assert_array(_hits(r)).is_equal([0, 1, 0])
	assert_int(int(r.foes[1].get_meta(&"raw"))).is_equal(roundi(r.s.damage * r.s.gather_ratio))
	assert_bool(r.fx.is_queued_for_deletion()).is_true()


## 닿기 0.1초 전에 자리를 정한다: 그 전에는 따라가고, 그 뒤에 크게 뛰어 피하면 빗나간다.
func test_gather_misses_a_foe_that_leaps_after_the_lock() -> void:
	for late: bool in [false, true]:
		var r := _finish(&"star_gather", [[Vector2(40, 0), BOSS]])
		var fx: StarGatherFx = r.fx
		_run(fx, fx.strike_at() - fx.d.gather_lock * (0.5 if late else 2.0))
		r.foes[0].global_position += Vector2(-250, 0)
		_run(fx, 4.0)
		assert_bool(fx.struck).is_true()
		assert_array(_hits(r)).override_failure_message("late %s" % late).is_equal([0 if late else 1])


func test_gather_moves_on_when_the_foe_falls() -> void:
	var r := _finish(&"star_gather", [[Vector2(40, 0), BOSS], [Vector2(-60, 0), SOLDIER]])
	r.foes[0].health.current = 0
	_run(r.fx, 4.0)
	assert_array(_hits(r)).is_equal([0, 1])


func test_no_foe_no_gather() -> void:
	assert_object(_finish(&"star_gather", []).fx).is_null()


## 빛점은 서로 떨어져 앉고, 선은 가까운 것끼리 잇는다. 적이 적어도 별자리 꼴은 남는다.
func test_dots_sit_on_foes_and_link_the_near_ones() -> void:
	var all := PackedVector2Array([Vector2(0, 0), Vector2(10, 0), Vector2(300, 0), Vector2(100, 0), Vector2(200, 0)])
	var few := StarPopFx.spread(all, 85.0, 9)
	assert_int(few.size()).is_equal(4)
	var way := StarPopFx.chain(few)
	assert_bool(way[0].x < way[1].x and way[1].x < way[2].x and way[2].x < way[3].x).is_true()
	assert_int(StarPopFx.spread(all, 85.0, 2).size()).is_equal(2)
	var r := _finish(&"star_pop", [[Vector2(0, -60), BOSS]])
	_run(r.fx, r.fx.pop_at())
	assert_int(r.fx.nodes.size()).is_greater(1)


## 빛점과 선의 맞는 끝은 마지막 별에서 340 안.
func test_pop_stays_inside_the_edge() -> void:
	var foes := []
	for i in 12:
		foes.append([PTS[-1] + Vector2.from_angle(TAU * i / 12.0) * (200.0 + 30.0 * (i % 6)), SOLDIER])
	var r := _finish(&"star_pop", foes)
	_run(r.fx, r.fx.pop_at() - DT)
	for p: Vector2 in r.fx.nodes:
		assert_float(p.distance_to(PTS[-1]) + r.fx.d.pop_line).is_less_equal(StrongestFoe.PICK + 0.01)
	_run(r.fx, 4.0)
	for i in foes.size():
		if (foes[i][0] as Vector2).distance_to(PTS[-1]) > StrongestFoe.PICK:
			assert_int(_hits(r)[i]).is_equal(0)


## 선에서 먼 적은 맞지 않는다.
func test_pop_misses_foes_off_the_line() -> void:
	var r := _finish(&"star_pop", [[Vector2(-110, 0), SOLDIER], [Vector2(110, 0), SOLDIER], [Vector2(0, 420), SOLDIER]])
	_run(r.fx, 4.0)
	assert_array(_hits(r)).is_equal([1, 1, 0])


## 터지는 붓 별의 끝은 맞는 폭 + 졸병 몸을 넘지 않는다 (그림의 끝 = 맞는 끝).
func test_the_popping_stars_stay_inside_the_hit() -> void:
	var d := StarFormData.get_default()
	assert_float(maxf(d.pop_star.x, d.pop_star.y)).is_less_equal(d.pop_line + 20.0)
	assert_float(d.pop_bow_max + d.pop_flash_px * 0.5 * d.pop_thin * 1.5).is_less_equal(d.pop_line)  # 잇는 획의 휜 쪽도


## 터지는 별은 떼의 몫: 대장에게는 pop_boss만큼만.
func test_pop_is_weaker_on_bosses() -> void:
	var r := _finish(&"star_pop", [[Vector2(0, -60), BOSS], [Vector2(110, 0), SOLDIER]])
	_run(r.fx, 4.0)
	assert_int(int(r.foes[0].get_meta(&"raw"))).is_less(int(r.foes[1].get_meta(&"raw")) / 2)


## 고른 것은 완성에 더해진다 (메인 12-27): 실제로 쏘면 갈라진 땅이 완성과 같은 폭으로 남되 그림만. 금빛 고동은 한 방이 터질 때 한 번, 그 뒤 옅어지며 걷힌다. 조금 모아도 한 방까지는 기다린다.
func test_the_cracked_ground_stays_and_glows_with_the_blow() -> void:
	ctx.fx = auto_free(FxLayer.new())
	add_child(ctx.fx)
	var was := ctx
	for form: StringName in [&"star_pop", &"star_gather"]:
		for charge: float in [1.0, 0.0]:
			var why := "%s %.0f" % [form, charge]
			var s := _build(SJ, FULL.merged({form: 1})).hero.kit.charge as ConstellationSkill
			ctx.fx = was.fx
			enemies.clear()
			var foe := _foe(Vector2(120, 0), BOSS)
			ctx.skill = s
			var run := s.cast(ctx, charge) as ConstellationSkill.StarChainRun
			var t := 0.0
			while run.hold == null and t < 8.0:
				run.tick(DT)
				t += DT
			assert_object(run.hold).override_failure_message(why).is_not_null()
			assert_bool(run.hold.quiet and run.announce_early).override_failure_message(why).is_true()
			assert_object(run.hold._art).override_failure_message(why).is_not_null()
			assert_float(run.hold._art.width).is_equal_approx(StarForms.seam_width(s) + s.line_edge_px * 2.0, 0.1)
			assert_object(run.form).override_failure_message(why).is_not_null()
			run.form.set_physics_process(false)
			var n := int(foe.get_meta(&"n"))
			var glow := []
			var beat := run.hold._art._beat
			t = 0.0
			while not run.hold.done() and t < 6.0:
				var hits := run.hold.tick(DT)
				assert_int(hits).is_equal(0)
				if is_instance_valid(run.hold._art) and run.hold._art._beat < beat:
					glow.append(StarForms.landed(run.form))
					run.hold._art._beat = beat
				if not run.hold.flashed:
					assert_int(int(foe.get_meta(&"n"))).override_failure_message(why).is_equal(n)  # 땅은 아무도 안 친다
					run.form._physics_process(DT)
				t += DT
			assert_array(glow).override_failure_message(why).is_equal([true])
			assert_int(run.hold.pulses).is_equal(0)
			assert_float(t).override_failure_message(why).is_less(3.0)
			run.cancel()
			await get_tree().process_frame


## 모일수록 줄은 짧아지고, 닿는 순간 별이 모두 그 적의 몸에 있다.
func test_the_gathered_line_ends_on_the_foe() -> void:
	var r := _finish(&"star_gather", [[Vector2(40, 0), BOSS]])
	var fx: StarGatherFx = r.fx
	_run(fx, fx.d.wait)
	var far := fx.spot(0).distance_to(fx.heart())
	_run(fx, fx.strike_at() - fx.d.wait - DT * 0.5)
	for i in fx.pts.size():
		assert_float(fx.spot(i).distance_to(fx.heart())).is_less(far * 0.35 + 1.0)


## 36: 가장 센 끝 타가 치는 바로 그 틱에 갈라진 땅이 영웅 쪽부터 끝 별까지 다 벌어져 있다 (예전에는 0.1초 뒤에야).
func test_the_ground_is_fully_cracked_when_the_last_star_hits() -> void:
	SkillGrowthData.mode = 0
	for cards: Dictionary in [{}, FULL]:
		ctx = null
		var s := _build(SJ, cards).hero.kit.charge as ConstellationSkill
		ctx.fx = auto_free(FxLayer.new())
		add_child(ctx.fx)
		enemies.clear()
		_foe(Vector2(120, 0), BOSS)
		ctx.skill = s
		var run := s.cast(ctx, 1.0) as ConstellationSkill.StarChainRun
		var t := 0.0
		while t < 8.0 and not run.shower.has_core():
			run.tick(DT)
			t += DT
		assert_object(run.hold).is_null()
		while t < 8.0 and run.shower.has_core():
			run.tick(DT)
			t += DT
		if s.redraws == 0:  # 거듭 긋는 완성은 다시 긋기가 끝난 뒤 갈라진다
			assert_object(run.hold).is_not_null()
		while t < 8.0 and run.hold == null:
			run.tick(DT)
			t += DT
		var m := run.hold._art.material as ShaderMaterial
		var age: float = m.get_shader_parameter("age")
		assert_float(age - float(m.get_shader_parameter("run"))).is_greater(float(m.get_shader_parameter("grow")))
		run.cancel()
		await get_tree().process_frame


## 36: 별자리가 다 이어질 때의 반짝임은 작다 (예전에는 별마다 큰 가산 빛이 겹쳐 땅이 순백이었다). 밝은 넓이 = 별 조각의 네모 합, 화면의 3%보다 작다.
func test_the_joining_sparkle_stays_small() -> void:
	var s := _build(SJ, {}).hero.kit.charge as ConstellationSkill
	var v := s.link_light.flash
	assert_object(v.decal).is_null()
	assert_float(v.glow).is_equal(0.0)
	assert_float(v.count * v.size.y * v.size.y * (s.max_stars + 1)).is_less(720.0 * 1280.0 * 0.03)
	assert_array([v.level_count, v.level_size]).is_equal([0.0, 0.0])  # 완성에서도 그대로
	assert_float(v.color.b).is_less(0.7)  # 순백이 아니라 연노랑


## 넓게 장 수마다 대장과 중장이 더 받는다 (39). 0장, 졸병은 그대로이고 장이 늘 때 줄지 않는다.
func test_wide_cards_hit_bosses_harder_only() -> void:
	enemies.clear()
	var boss := _foe(Vector2(40, 0), BOSS)
	var man := _foe(Vector2(-40, 0), SOLDIER)
	var last := 0.0
	for n in 4:
		var s := _build(SJ, {&"star_dmg": n} if n > 0 else {}).hero.kit.charge as ConstellationSkill
		var k := StarForms.boss_k(s, boss)
		assert_float(StarForms.line_k(s, boss)).is_equal(k)
		assert_float(StarForms.boss_k(s, man)).is_equal(1.0)
		assert_float(k).is_equal_approx(StarFormData.get_default().boss_by_wide[n], 0.001)
		assert_float(k).is_greater(last)
		last = k
