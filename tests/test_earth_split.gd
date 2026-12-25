extends CardsV4Rig
## 뇌진격 쓸어버리기 '땅 가르기' (32): 완성의 솟음이 원 끝에서 멈추지 않고 앞과 양옆 세 줄로 340까지 이어진다. 원 밖은 줄 위의 적만 한 번.

const DT := 1.0 / 60.0
const CARDS := {&"quake_heavy": 3, &"quake_wide": 3, &"major_aftershock": 1, &"earth_split": 1}


func _q() -> QuakeSkill:
	var q := _build(GW, CARDS).hero.kit.tap as QuakeSkill
	player.facing = Vector2.RIGHT
	ctx.fx = auto_free(FxLayer.new())
	add_child(ctx.fx)
	ctx.skill = q
	return q


func _n(e: Enemy) -> int:
	return int(e.get_meta(&"n"))


func _play(run: EarthSplitRun, stop_at: float = INF) -> void:
	var t := 0.0
	while not run.finished and t < 3.0:
		t += DT
		if t >= stop_at:
			run.cancel()
		run.tick(DT)


func test_only_foes_on_the_three_lines_are_hit_outside() -> void:
	var q := _q()
	assert_float(q.rift_len).is_between(q.reach() + 60.0, 340.0)
	var on := [_foe(Vector2(310, 0), SOLDIER)]
	for s: float in [1.0, -1.0]:
		on.append(_foe(Vector2.from_angle(deg_to_rad(q.rift_fan * s)) * 310.0, SOLDIER))
	var between := _foe(Vector2.from_angle(deg_to_rad(q.rift_fan * 0.5)) * 330.0, SOLDIER)
	var behind := _foe(Vector2(-330, 0), SOLDIER)
	var past := _foe(Vector2(430, 0), SOLDIER)
	var inside := _foe(Vector2(-90, 0), SOLDIER)
	var run := EarthSplitRun.new(q, ctx, Vector2.ZERO)
	assert_int(run.ways.size()).is_equal(3)
	_play(run)
	assert_array(on.map(_n)).is_equal([1, 1, 1])
	assert_array([between, behind, past].map(_n)).is_equal([0, 0, 0])
	assert_int(_n(inside)).is_equal(1)
	assert_int(int(inside.get_meta(&"raw"))).is_equal(roundi(roundi(q.damage * q.aftershock_ratio) * q.rift_crowd))


func test_near_foes_first_and_early() -> void:
	var q := _q()
	var near := _foe(Vector2(60, 0), SOLDIER)
	var far := _foe(Vector2(330, 0), SOLDIER)
	var run := EarthSplitRun.new(q, ctx, Vector2.ZERO)
	var at := [-1.0, -1.0]
	var t := 0.0
	while not run.finished and t < 3.0:
		t += DT
		run.tick(DT)
		for i in 2:
			if at[i] < 0.0 and _n([near, far][i]) > 0:
				at[i] = t
	assert_float(at[0]).is_between(0.0, at[1] - 0.05)
	assert_float(at[1] - q.aftershock_delay).is_less(0.45)  # 솟는 순간과 줄이 뻗는 순간이 한 박자 (메인 12-26)


func test_lines_turn_a_little_toward_foes() -> void:
	var q := _q()
	_foe(Vector2.from_angle(deg_to_rad(24.0)) * 320.0, SOLDIER)
	var run := EarthSplitRun.new(q, ctx, Vector2.ZERO)
	_play(run)
	assert_int(run.hits).is_equal(1)
	assert_float(absf(run.ways[1].angle_to(Vector2.RIGHT))).is_less_equal(deg_to_rad(24.1))


func test_cancel_stops_the_lines() -> void:
	var q := _q()
	var far := _foe(Vector2(330, 0), SOLDIER)
	var run := EarthSplitRun.new(q, ctx, Vector2.ZERO)
	_play(run, q.aftershock_delay + 0.05)
	assert_bool(run.cancelled).is_true()
	assert_int(_n(far)).is_equal(0)


## 처음 그어진 큰 금이 그대로 자란다: 금이 늘지 않고, 그 끝이 줄 쪽 340에 닿는다.
func test_the_same_cracks_grow() -> void:
	var q := _q()
	var fx := QuakeEarthFx.spawn(ctx, q.earth, Vector2.ZERO, q.reach() + q.ring_edge_px, 4, q.wide_k())
	var count := fx._paths.size()
	var run := EarthSplitRun.new(q, ctx, Vector2.ZERO, Vector2.ZERO, fx)
	_play(run)
	assert_int(fx._paths.size()).is_equal(count)
	var grown := fx._paths.filter(func(p: Dictionary) -> bool: return p.has("from"))
	assert_int(grown.size()).is_equal(3)
	for w in run.ways:
		assert_bool(grown.any(func(p: Dictionary) -> bool: return QuakeEarthFx._tip(p).distance_to(w * q.rift_len) < 1.0)).is_true()
	fx.free()


func test_grain_keeps_ends() -> void:
	for wide: float in [0.0, 0.5, 1.0]:
		assert_float(QuakeEarthFx.grain(0.0, wide)).is_equal_approx(0.0, 0.001)
		assert_float(QuakeEarthFx.grain(1.0, wide)).is_equal_approx(1.0, 0.001)
	assert_float(QuakeEarthFx.grain(0.6, 0.0)).is_equal_approx(0.6, 0.001)  # 완성은 예전 그대로
