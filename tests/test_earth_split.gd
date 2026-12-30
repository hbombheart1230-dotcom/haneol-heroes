extends CardsV4Rig
## 뇌진격 쓸어버리기 '땅 가르기' (32): 완성의 솟음이 원 끝에서 멈추지 않고 앞과 양옆 세 줄로 340까지, 뒤쪽 비스듬히 두 줄은 조금 짧게 이어진다 (38). 원 밖은 줄 위의 적만 한 번.

const DT := 1.0 / 60.0
const CARDS := {&"quake_heavy": 3, &"quake_wide": 3, &"major_aftershock": 1, &"earth_split": 1}


## 싸움에서 쓰는 그대로 (경지 배율까지). 어려움은 넓게 넷.
func _q(hard: bool = false) -> QuakeSkill:
	SkillGrowthData.mode = 1 if hard else 0
	var cards := CARDS.duplicate()
	if hard:
		cards[&"quake_wide"] = 4
	var q := SkillGrowthData.get_default().scaled_def(_build(GW, cards).hero.kit.tap) as QuakeSkill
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


func test_only_foes_on_the_lines_are_hit_outside() -> void:
	var q := _q()
	assert_float(q.rift_len).is_between(q.reach() + 50.0, 340.0)
	var on := [_foe(Vector2(310, 0), SOLDIER)]
	for s: float in [1.0, -1.0]:
		on.append(_foe(Vector2.from_angle(deg_to_rad(q.rift_fan * s)) * 310.0, SOLDIER))
	for b in q.rift_back:
		on.append(_foe(Vector2.from_angle(deg_to_rad(b.x)) * (q.rift_len * b.y - 10.0), SOLDIER))
	var between := _foe(Vector2.from_angle(deg_to_rad(q.rift_fan * 0.5)) * 330.0, SOLDIER)
	var behind := _foe(Vector2(-340, 0), SOLDIER)
	var past := _foe(Vector2(430, 0), SOLDIER)
	var inside := _foe(Vector2(-90, 0), SOLDIER)
	var run := EarthSplitRun.new(q, ctx, Vector2.ZERO)
	assert_int(run.ways.size()).is_equal(5)
	_play(run)
	assert_array(on.map(_n)).is_equal([1, 1, 1, 1, 1])
	assert_array([between, behind, past].map(_n)).is_equal([0, 0, 0])
	assert_int(_n(inside)).is_equal(1)
	assert_int(int(inside.get_meta(&"raw"))).is_equal(roundi(roundi(q.damage * q.aftershock_ratio) * q.rift_crowd * q.fill_of(inside)))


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


## 뒤쪽 두 줄 (38): 뒤에 적이 몰려도 앞줄은 바라보는 쪽 그대로, 두 줄은 길이가 다르고 앞줄보다 짧고, 어느 두 줄 사이도 고른 별(72도)이 아니다.
func test_the_back_lines_follow_the_front() -> void:
	var q := _q()
	for b in q.rift_back:
		for off: float in [12.0, 24.0]:
			_foe(Vector2.from_angle(deg_to_rad(b.x + off * signf(b.x))) * (q.rift_len * b.y - 10.0), SOLDIER)
	var run := EarthSplitRun.new(q, ctx, Vector2.ZERO)  # 적은 옆줄(78 + 24도)이 못 닿는 뒤쪽에만
	assert_float(absf(run.ways[1].angle_to(Vector2.RIGHT))).is_less(0.001)
	assert_float(run.slims[3]).is_less(0.8)
	assert_float(run.slims[4]).is_less(run.slims[3])
	assert_float(run.fars[3]).is_less(run.fars[1])
	assert_float(absf(run.fars[3] - run.fars[4])).is_greater(15.0)
	var angles := Array(run.ways).map(func(w: Vector2) -> float: return fposmod(rad_to_deg(w.angle()), 360.0))
	angles.sort()
	var gaps := range(5).map(func(i: int) -> float: return fposmod(angles[(i + 1) % 5] - angles[i], 360.0))
	assert_float(gaps.max() - gaps.min()).is_greater(20.0)


## 원에 닿는 적은 어차피 맞는다: 그쪽으로 돌다가 멀리 있는 적을 놓치지 않는다 (검토 12-28).
func test_foes_the_circle_reaches_do_not_turn_the_lines() -> void:
	var q := _q()
	var far := _foe(Vector2(320, 0), SOLDIER)
	for a: float in [23.0, 25.0]:
		_foe(Vector2.from_angle(deg_to_rad(a)) * (q.reach() - 44.0), SOLDIER)
	var run := EarthSplitRun.new(q, ctx, Vector2.ZERO)
	_play(run)
	assert_int(_n(far)).is_equal(1)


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
	VfxRng.seed_for_test(7)
	var fx := QuakeEarthFx.spawn(ctx, q.earth, Vector2.ZERO, q.reach() + q.ring_edge_px, 4, q.wide_k())
	var count := fx._paths.size()
	var run := EarthSplitRun.new(q, ctx, Vector2.ZERO, Vector2.ZERO, fx)
	var seen := _watch(run, fx)
	assert_int(seen.filter(func(v: float) -> bool: return v > 0.05 and v < 0.95).size()).is_greater_equal(5)  # 여러 틀에 걸쳐 자란다
	assert_float(seen[-1]).is_equal_approx(1.0, 0.01)
	assert_int(fx._paths.size()).is_equal(count)
	assert_bool(run.finished).is_true()
	assert_float(fx._kick_at).is_equal_approx(run.skill.aftershock_delay + run.time, 0.04)  # 다 갈라진 순간에 한 번 벌컥
	fx._t = fx._kick_at
	assert_float(fx.jolt()).is_equal_approx(EarthSplitRun.SPLIT, 0.001)
	fx._t += QuakeEarthFx.KICK
	assert_float(fx.jolt()).is_equal_approx(0.0, 0.001)
	var grown := fx._paths.filter(func(p: Dictionary) -> bool: return p.has("from"))
	assert_int(grown.size()).is_equal(5)
	for i in run.ways.size():
		assert_bool(grown.any(func(p: Dictionary) -> bool: return QuakeEarthFx._tip(p).distance_to(run.ways[i] * run.fars[i]) < 1.0)).is_true()
	fx.free()


## 그림 시계를 판정과 같이 돌리며 틀마다 자란 몫을 적는다.
func _watch(run: EarthSplitRun, fx: QuakeEarthFx) -> Array:
	var seen := []
	fx.set_process(false)
	var t := 0.0
	while t < q_end(run):
		t += DT
		run.tick(DT)
		fx._t += DT
		for p: Dictionary in fx._paths:
			if p.has("from"):
				seen.append(fx._share(p))
				break
	return seen


func q_end(run: EarthSplitRun) -> float:
	return run.skill.aftershock_delay + run.time + 0.05


## 어려움에서 넓게를 다 모으면 원이 261이다 (12-26 전에는 340): 줄이 340을 넘지 않고, 한순간에 바뀌지 않고 차츰 굵어진다 (검토 12-26).
func test_full_width_on_hard_still_grows_smoothly() -> void:
	var q := _q(true)
	assert_float(q.reach()).is_between(258.0, 264.0)
	var fx := QuakeEarthFx.spawn(ctx, q.earth, Vector2.ZERO, q.reach() + q.ring_edge_px, 4, q.wide_k())
	var inside := _foe(Vector2(200, 0), SOLDIER)
	var past := _foe(Vector2(430, 0), SOLDIER)
	var run := EarthSplitRun.new(q, ctx, Vector2.ZERO, Vector2.ZERO, fx)
	var seen := _watch(run, fx)
	assert_int(seen.filter(func(v: float) -> bool: return v > 0.05 and v < 0.95).size()).is_greater_equal(5)
	assert_int(_n(inside)).is_equal(1)
	assert_int(_n(past)).is_equal(0)
	fx.free()


## 자라다 그만두면 거기서 멈춘 채 마른다 (한순간에 줄지 않는다).
func test_calm_keeps_what_has_grown() -> void:
	var q := _q()
	var fx := QuakeEarthFx.spawn(ctx, q.earth, Vector2.ZERO, q.reach() + q.ring_edge_px, 4, q.wide_k())
	fx.set_process(false)
	fx.heave(0.0, 0.25)
	fx.rift(PackedVector2Array([Vector2.RIGHT]), PackedFloat32Array([340.0]))
	fx._t += 0.22
	var p: Dictionary = fx._paths.filter(func(d: Dictionary) -> bool: return d.has("from"))[0]
	var before := fx._share(p)
	assert_float(before).is_greater(0.1)
	fx.calm()
	fx._t += 0.1
	assert_float(fx._share(p)).is_equal_approx(before, 0.001)
	fx.free()


## 그림이 닿으면 맞는다: 원 밖에서 보이는 금의 굵기(짙은 데, 가까운 자리끼리 평균)는 어디서도 맞는 폭의 1.15배를 넘지 않는다. 벌컥 벌어지는 순간에도 (메인 12-28).
## 거꾸로 맞는 폭이 그림보다 한참 넓지도 않다 (먼 끝의 rift_width만 빼고).
func test_the_split_stays_near_the_hit_width() -> void:
	for wide: int in [0, 1, 2, 3, 4]:
		CARDS_WIDE[&"quake_wide"] = wide
		SkillGrowthData.mode = 1 if wide > 3 else 0
		var q := SkillGrowthData.get_default().scaled_def(_build(GW, CARDS_WIDE).hero.kit.tap) as QuakeSkill
		player.facing = Vector2.RIGHT
		ctx.fx = auto_free(FxLayer.new())
		add_child(ctx.fx)
		var ink := q.earth.crack_tex.get_image()
		if ink.is_compressed():
			ink.decompress()
		var fx := QuakeEarthFx.spawn(ctx, q.earth, Vector2.ZERO, q.reach() + q.ring_edge_px, 4, q.wide_k())
		var run := EarthSplitRun.new(q, ctx, Vector2.ZERO, Vector2.ZERO, fx)
		_watch(run, fx)
		var calm := _most(fx, run, ink)
		fx._t = fx._kick_at
		assert_float(fx.jolt()).is_greater(0.5)
		var burst := _most(fx, run, ink)
		var said := "넓게 %d: 맞는 폭 %.0f → %.0f, 그림/맞는 폭 잔잔 %.2f~%.2f 벌컥 %.2f" % [wide, run.hit_width(q.reach()), run.hit_width(q.rift_len), calm.x, calm.y, burst.y]
		print("[split-width] ", said)
		assert_float(burst.y).override_failure_message(said).is_less(1.15)
		assert_float(calm.y).override_failure_message(said).is_less(1.15)
		assert_float(calm.x).override_failure_message(said).is_greater(0.4)
		assert_float(run.hit_width(q.rift_len)).is_equal(q.rift_width)
		assert_float(fx._lift(0.6, 1.0)).is_greater(0.7)  # 원 안은 확 벌어진다
		fx.free()


var CARDS_WIDE := CARDS.duplicate()


## 원 밖에서 보이는 굵기 / 맞는 폭: [맞는 폭이 rift_width보다 넓은 데의 가장 작은 값, 가장 큰 값].
func _most(fx: QuakeEarthFx, run: EarthSplitRun, ink: Image) -> Vector2:
	var out := Vector2(INF, 0.0)
	for p: Dictionary in fx._paths:
		if not p.has("from"):
			continue
		var pts: PackedVector2Array = p["pts"]
		for k in 100:
			var s := (k + 0.5) / 100.0
			var r := QuakeEarthFx._at(pts, s * (pts.size() - 1)).length()
			if r < run.skill.reach():
				continue
			var solid := 0.0
			for d in range(-4, 5):  # 그림의 들쭉날쭉한 결은 고른다
				var x := clampi(int(QuakeEarthFx.grain(clampf(s + d * 0.01, 0.0, 1.0), 1.0) * ink.get_width()), 0, ink.get_width() - 1)
				for y in ink.get_height():
					solid += float(ink.get_pixel(x, y).a > 0.5) / ink.get_height() / 9.0
			var hit := run.hit_width(r, float(p["far"]), float(p["slim"]))
			var seen := float(p["w"]) * float(p["slim"]) * QuakeEarthFx.girth(s, 1.0, fx._lift(r / fx.reach, 1.0)) * solid / hit
			out.y = maxf(out.y, seen)
			if hit > run.skill.rift_width + 8.0:
				out.x = minf(out.x, seen)
	return out


## 원 바로 밖은 금이 굵은 만큼 넓게 맞고, 먼 끝은 예전 폭 그대로다.
func test_the_hit_narrows_with_the_crack() -> void:
	var q := _q()
	var run := EarthSplitRun.new(q, ctx, Vector2.ZERO)
	var w := run.ways[1]
	var last := INF
	for r in range(int(q.reach()), 341, 5):
		assert_float(run.hit_width(r)).is_less_equal(last + 0.001)
		last = run.hit_width(r)
	assert_float(run.hit_width(q.reach())).is_greater(q.rift_width + 10.0)
	var foe := _foe(Vector2.ZERO, SOLDIER)
	for row: Array in [[q.reach() + 4.0, run.hit_width(q.reach() + 4.0)], [335.0, q.rift_width]]:
		var side: float = row[1] * 0.5 + SkillContext.edge_of(foe)
		foe.global_position = w * row[0] + w.orthogonal() * (side - 1.0)
		assert_bool(run._on(run.ways).has(foe)).is_true()
		foe.global_position = w * row[0] + w.orthogonal() * (side + 1.5)
		assert_bool(run._on(run.ways).has(foe)).is_false()


func test_grain_keeps_ends() -> void:
	for wide: float in [0.0, 0.5, 1.0]:
		assert_float(QuakeEarthFx.grain(0.0, wide)).is_equal_approx(0.0, 0.001)
		assert_float(QuakeEarthFx.grain(1.0, wide)).is_equal_approx(1.0, 0.001)
	assert_float(QuakeEarthFx.grain(0.6, 0.0)).is_equal_approx(0.6, 0.001)  # 완성은 예전 그대로


## 띄울 때 발밑 흙먼지 (33): 완성과 두 변형은 영웅 둘레를 비우고, 0장은 예전 그대로.
func test_the_lift_dust_leaves_the_hero_and_the_cracks_clear() -> void:
	SkillGrowthData.mode = 0
	var full := CARDS.duplicate()
	full.erase(&"earth_split")
	var rock := full.duplicate()
	rock[&"quake_rock"] = 1
	for row: Array in [[CARDS, true], [full, true], [rock, true], [{}, false]]:
		var q := _build(GW, row[0]).hero.kit.tap as QuakeSkill
		var left := []
		for x: float in [60.0, 160.0]:
			var e := _foe(Vector2(x, 0), SOLDIER)
			q._move(e, Vector2.ZERO)
			for c in get_children():
				if c is AirSlamFx:
					for m: Array in c._marks:
						if float(m[1]) <= 0.0:
							left.append(m[4] if m.size() > 4 else 1.0)
					c.free()
		assert_array(left).override_failure_message(str(row[0])).is_equal([0.0, QuakeSkill.DUST_FAR] if row[1] else [1.0, 1.0])


## 이어 솟은 땅의 금은 갉아 지우지 않고 다물어진다. 0장(솟지 않는 것)은 예전 그대로 마른다.
func test_a_heaved_crack_shuts_instead_of_wearing_away() -> void:
	var fx: QuakeEarthFx = auto_free(QuakeEarthFx.new())
	fx.data = _q().earth
	fx._hold = fx.data.hold
	StrokeReveal.attach(fx, Vector2.RIGHT, 0.35)
	var mat := fx.material as ShaderMaterial
	fx._process(fx.life() - 0.01)
	assert_float(fx.shut()).is_equal(0.0)
	assert_float(mat.get_shader_parameter("erode")).is_greater(0.5)
	fx._t = 0.0
	fx.heave(0.1, 0.4)
	fx._process(fx.data.draw + fx._hold)
	assert_float(fx.shut()).is_equal_approx(0.0, 0.01)
	fx._process(fx.data.dry * 0.9)
	assert_float(fx.shut()).is_equal_approx(0.9, 0.02)
	assert_float(mat.get_shader_parameter("erode")).is_equal(0.0)
	assert_float(mat.get_shader_parameter("tail_dry")).is_equal(0.0)
	assert_float(mat.get_shader_parameter("reveal")).is_equal(1.0)


## 자란 금은 꺾인 마디에서 접히지 않는다 (38: 접힌 자리가 세로로 잘려 계단처럼 보였다): 양 가장자리가 길을 거슬러 가는 마디가 거의 없다. 가장 굵게 벌어지는 순간에 센다.
func test_the_grown_crack_does_not_fold_at_the_joints() -> void:
	var q := SkillGrowthData.get_default().scaled_def(_build(GW, CARDS).hero.kit.tap) as QuakeSkill
	var folds := 0
	var all := 0
	for n in 12:
		VfxRng.seed_for_test(n * 11)
		ctx.fx = auto_free(FxLayer.new())
		add_child(ctx.fx)
		var fx := QuakeEarthFx.spawn(ctx, q.earth, Vector2.ZERO, q.reach() + q.ring_edge_px, 4, q.wide_k())
		var run := EarthSplitRun.new(q, ctx, Vector2.ZERO, Vector2.ZERO, fx)
		_watch(run, fx)
		fx._t = fx._kick_at  # 가장 굵게 벌컥 벌어지는 순간
		for p: Dictionary in fx._paths:
			if not p.has("from"):
				continue
			var pts: PackedVector2Array = p["pts"]
			var s := BrushStrip.new()
			fx._strip(s, pts, float(p["w"]) * float(p["slim"]), pts.size() - 1, pts.size() - 1, 1.0, Color.WHITE, p.has("thin_root"))
			for i in range(2, pts.size()):
				for side in 2:
					all += 1
					folds += int((s.points[i * 2 + side] - s.points[i * 2 - 2 + side]).dot(pts[i] - pts[i - 1]) < 0.0)
		fx.free()
	print("[split-fold] ", folds, " / ", all)
	assert_int(all).is_greater(50)
	assert_float(float(folds) / all).is_less(0.01)  # 고치기 전 24/576
