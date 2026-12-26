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
	var fx: StarRayFx = auto_free(StarRayFx.new())
	fx.add(Vector2.ZERO, 100.0, 0.0, false)
	assert_int(fx.ray_count()).is_equal(0)
	assert_int(fx.spark_count()).is_greater(0)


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


## 터지는 별은 떼의 몫: 대장에게는 pop_boss만큼만.
func test_pop_is_weaker_on_bosses() -> void:
	var r := _finish(&"star_pop", [[Vector2(0, -60), BOSS], [Vector2(110, 0), SOLDIER]])
	_run(r.fx, 4.0)
	assert_int(int(r.foes[0].get_meta(&"raw"))).is_less(int(r.foes[1].get_meta(&"raw")) / 2)


## 고른 것은 완성에 더해진다 (메인 12-27): 갈라진 땅은 두 변형에도 같은 폭·같은 길이로 남되 그림만, 아무도 안 맞는다.
func test_the_cracked_ground_stays_as_a_picture() -> void:
	ctx.fx = auto_free(FxLayer.new())
	add_child(ctx.fx)
	for form: StringName in [&"star_pop", &"star_gather"]:
		var s := _build(SJ, FULL.merged({form: 1})).hero.kit.charge as ConstellationSkill
		enemies.clear()
		var foe := _foe(Vector2(20, -40), SOLDIER)
		var full := ConstellationHold.new(s, ctx, PackedVector2Array(PTS), 1.2)
		var hold := ConstellationHold.new(s, ctx, PackedVector2Array(PTS), 1.2, true)
		assert_object(hold._art).is_not_null()
		assert_float(hold._art.width).is_equal(full._art.width)
		var hits := 0
		for i in 90:
			hits += hold.tick(DT)
		assert_int(hits).is_equal(0)
		assert_int(int(foe.get_meta(&"n"))).is_equal(0)
		assert_int(hold.pulses).is_equal(full.total)  # 고동은 완성만큼
		assert_bool(hold.done()).is_true()
		assert_bool(hold._art.shutting).is_true()
		full.cancel()


## 실제로 쏜 길에서도: 땅은 완성만큼 남되 그림만, 별 띠는 모이는 별빛에만 떠난 자리부터 끝 별까지, 알림은 땅을 기다리지 않는다.
func test_a_real_cast_keeps_the_ground_and_the_band() -> void:
	for form: StringName in [&"star_pop", &"star_gather"]:
		var s := _build(SJ, FULL.merged({form: 1})).hero.kit.charge as ConstellationSkill
		enemies.clear()
		_foe(Vector2(120, 0), BOSS)
		ctx.skill = s
		var run := s.cast(ctx, 1.0) as ConstellationSkill.StarChainRun
		var t := 0.0
		while run.hold == null and t < 8.0:
			run.tick(DT)
			t += DT
		assert_object(run.hold).override_failure_message(form).is_not_null()
		assert_bool(run.hold.quiet).override_failure_message(form).is_true()
		assert_float(run.hold.left).is_equal_approx(s.hold_for(1.0), DT * 2.0)
		assert_int(run.hold.total).is_greater(0)
		assert_bool(run.announce_early).is_true()
		if form == &"star_gather":
			assert_int((run.form as StarGatherFx)._band.size()).is_equal(run.pts.size() + 1)
			assert_vector((run.form as StarGatherFx)._band[0]).is_equal(run.origin)
		run.cancel()
		await get_tree().process_frame


## 모이는 별빛 밑에 완성의 별 띠가 처음 별부터 끝 별까지 다시 그어진다 (그림만), 때리기 전에 다 그어진다.
func test_the_band_is_drawn_again_under_the_gathering() -> void:
	var r := _finish(&"star_gather", [[Vector2(40, 0), BOSS]])
	r.fx.free()
	var fx := StarForms.finish(r.s, ctx, PackedVector2Array(PTS), Vector2(-160, 60)) as StarGatherFx
	_run(fx, fx.strike_at() - DT * 2.0)
	assert_int(fx._linked).is_equal(PTS.size())
	assert_array(_hits(r)).is_equal([0])
	_run(fx, 4.0)
	assert_array(_hits(r)).is_equal([1])


## 모일수록 줄은 짧아지고, 닿는 순간 별이 모두 그 적의 몸에 있다.
func test_the_gathered_line_ends_on_the_foe() -> void:
	var r := _finish(&"star_gather", [[Vector2(40, 0), BOSS]])
	var fx: StarGatherFx = r.fx
	_run(fx, fx.d.wait)
	var far := fx.spot(0).distance_to(fx.heart())
	_run(fx, fx.strike_at() - fx.d.wait - DT * 0.5)
	for i in fx.pts.size():
		assert_float(fx.spot(i).distance_to(fx.heart())).is_less(far * 0.35 + 1.0)
