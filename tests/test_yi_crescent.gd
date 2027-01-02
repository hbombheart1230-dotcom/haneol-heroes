extends GdUnitTestSuite
## 순신 칼바람 초승달 검기 (12-25 사용자 "초승달 모양으로 하고 그려지는 속도를 높혀줘", YiCrescentFx): 그림만.
## 획마다 0.07초 안에 그어져 판정 순간에 다 그어지고, 자리는 맞는 거리 안·영웅 앞, 한 번에 둘셋만.

const YI := preload("res://data/heroes/yi_sun_sin.tres")
const FRAME := 1.0 / 60.0

var world: Node2D
var player: Player
var ctx: SkillContext


func before_test() -> void:
	world = auto_free(Node2D.new())
	add_child(world)
	player = Player.new()
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	world.add_child(player)
	player.set_physics_process(false)
	ctx = SkillContext.new()
	ctx.player = player
	ctx.world = world
	var fx := FxLayer.new()
	world.add_child(fx)
	ctx.fx = fx


## 환영검기를 뺀 예전 박자 (휘두름 하나에 초승달 하나).
func _plain() -> BladeStormSkill:
	var s := _storm(false)
	s.look = s.look.duplicate() as BladeStormLook
	s.look.burst = null
	return s


func _storm(flat := true) -> BladeStormSkill:
	var s := (YI.kit.charge as BladeStormSkill).duplicate() as BladeStormSkill
	if flat:  # 줄·막타 시험은 평평한 채움(BladeCutFx) 판으로 (33 새 붓획은 아래 따로)
		s.look = s.look.duplicate() as BladeStormLook
		s.look.crescent = s.look.crescent.duplicate() as YiCrescentData
		s.look.crescent.tex_stroke = false
	return s


func _cuts() -> Array:
	return ctx.fx.get_children().filter(func(n: Node) -> bool: return n is BladeCutFx and not n.has_meta(&"head"))  # 앞머리 겹그림은 따로 센다


func test_yi_uses_the_crescent_and_warms_it() -> void:
	var l := _storm().look.crescent
	assert_object(l).is_not_null()
	assert_object(FxWarmup.flow_shader(l.cut)).is_same(BladeCutFx.SHADER)
	assert_array(FxWarmup.collect([YI])["flow"]).contains([BladeCutFx.SHADER])


## 긋기 0.05~0.07초, 처음이 빠르고 끝에서 눌러앉음. 마르기 0.14초 안. 막타도 짧게.
func test_strokes_are_fast_and_ease_out() -> void:
	var l := _storm().look.crescent
	assert_float(l.cut.draw).is_between(0.09, 0.12)  # 33: 그어지는 것이 보이게 (예전 0.055는 통째로 뜨는 것과 같았다)
	assert_float(l.last.draw).is_less_equal(0.12)
	assert_float(l.dry.y).is_less_equal(0.14)
	var half := BladeCutFx.at_time(l.cut, l.cut.draw * 0.5).x
	assert_float(half - l.cut.start_k).is_greater((1.0 - half) * 1.5)
	assert_float(BladeCutFx.at_time(l.cut, l.cut.draw).x).is_equal_approx(1.0, 0.001)


## 자리: 불룩한 끝이 겨눈 쪽, 획 어디도 맞는 거리의 105%를 안 넘고 뒤로 안 나간다. 가장 먼 획은 90% 너머. 이웃 칼은 서로 다르다.
func test_places_stay_inside_the_reach_and_in_front() -> void:
	var s := _storm()
	var l := s.look.crescent
	for lv in [0, SkillRows.pack(4, 4, 4)]:
		s.vfx_level = lv
		_check_places(s, l, Vector2.RIGHT)
		_check_places(s, l, Vector2.UP)


## 외줄기 (좁고 긴 부채): 획이 맞는 줄을 벗어나지 않는다. 완성의 옆 칼도 맞는 거리의 105% 안.
func test_line_and_side_strokes_stay_on_their_lane() -> void:
	var s := _storm()
	for k in 12:
		var p := YiCrescentFx.place(s, Vector2.ZERO, Vector2.RIGHT, k, true)
		for q: Vector2 in [p[0], p[1]]:
			assert_float(q.length()).is_less_equal(s.radius * 1.05)
			assert_float(absf(q.angle())).is_less(deg_to_rad(45.0))
	s.cone_deg = 40.0
	s.radius = 594.0
	for k in 18:
		var p := YiCrescentFx.place(s, Vector2.ZERO, Vector2.RIGHT, k)
		for q: Vector2 in [p[0], p[1]]:
			assert_bool(s.in_cone(Vector2.ZERO, Vector2.RIGHT, q)).override_failure_message("k=%d %s" % [k, q]).is_true()


func _check_places(s: BladeStormSkill, l: YiCrescentData, dir: Vector2) -> void:
	var far := 0.0
	var before: Array = []
	for k in 27:
		var p := YiCrescentFx.place(s, Vector2.ZERO, dir, k)
		assert_float(((p[1] as Vector2) - (p[0] as Vector2)).dot(dir)).override_failure_message("획은 앞으로 뻗음 k=%d" % k).is_greater(s.radius * 0.25)
		var fx := BladeCutFx.play(world, l.cut, p[0], p[1], p[2], p[3])
		for i in 21:
			var at := fx.to_global(fx.at(i / 20.0, 0.0))
			far = maxf(far, at.length())
			assert_float(at.length()).override_failure_message("k=%d" % k).is_less_equal(s.radius * 1.05 * l.reach_over)
			assert_float(at.dot(dir)).override_failure_message("k=%d" % k).is_greater(-s.radius * 0.1)
		fx.free()
		if not before.is_empty():
			assert_float((p[0] as Vector2).distance_to(before[0])).is_greater(20.0)
		before = p
	assert_float(far).is_greater(s.radius * 0.9)


## 칼바람 (12-27): 줄은 5 + 많이 장 수. 칼 번호가 아니라 정한 박자(총 시간의 몫)에 하나씩 닿고, 또렷한 줄은 한 번에 셋, 앞 줄은 걷혀 나간다.
func test_rows_come_one_by_one_on_the_beat_and_few_stay_clear() -> void:
	var s := _storm()
	var l := s.look.crescent
	var total := 1.1
	var at := s.cut_times(18, total)
	var r := YiCrescentFx.rows(s, 18)
	assert_int(r).is_equal(5)
	for k in 17:
		BladeStormFx.cut(ctx, s, Vector2.ZERO, Vector2.RIGHT, k, 18, at[k], at[k + 1] - at[k], false, at[17] - at[k])
	var t := 0.0
	var seen := {}
	while t < total:
		for n in player.get_children():
			if n is TickDelay:
				(n as TickDelay).tick(FRAME)
		t += FRAME
		for c in _cuts():
			if not seen.has(c.get_instance_id()):
				seen[c.get_instance_id()] = true
				var j := seen.size() - 1
				if j >= r:
					continue  # 줄이 다 놓인 뒤 칼마다 다시 긋는 획 (12-28)
				var due := maxf(YiCrescentFx.row_time(l, j, r, total, s), l.cut.draw)  # 첫 줄은 긋는 시간보다 일찍 닿을 수 없다
				assert_float(t + l.cut.draw).override_failure_message("row %d" % j).is_less_equal(due + FRAME + 0.001)
				assert_float(t + l.cut.draw).is_greater(due - FRAME - 0.001)
			var b := c as BladeCutFx
			b.set_process(false)
			b._t += FRAME
	assert_int(seen.size()).is_greater_equal(r)  # 줄 r개 (그 뒤 칼마다 다시 긋는 획은 없앴다, 12-28)


## 막타: 맞는 끝까지, 앞 부채만 (고리 아님). 넓게 패는 획도 길어지게, 완성은 작은 획이 먼저.
func test_last_stroke_sweeps_the_fan_once() -> void:
	var s := _storm()
	assert_float(YiCrescentFx.last_deg(s)).is_between(70.0, 185.0)
	s.cone_deg = 240.0
	assert_float(YiCrescentFx.last_deg(s)).is_less_equal(185.0)
	YiCrescentFx.last(ctx, s, Vector2.ZERO, Vector2.RIGHT, 0.0)
	var fx := _cuts()[0] as BladeCutFx
	assert_float(fx.at(0.7, 0.0).length()).is_equal_approx(s.radius * s.look.crescent.last_over, 0.5)
	fx.free()
	YiCrescentFx.grand_last(ctx, s, Vector2.ZERO, Vector2.RIGHT, 0.5)
	for i in 20:  # 0.33초 (막타 획 긋기가 0.12초라 0.38초엔 이미 시작): 작은 획만 나와 있다
		for n in player.get_children():
			if n is TickDelay:
				(n as TickDelay).tick(FRAME)
	assert_int(_cuts().size()).is_equal(1)
	assert_float((_cuts()[0] as BladeCutFx)._w).is_less(s.radius * 0.8)
	for i in 5:
		for n in player.get_children():
			if n is TickDelay:
				(n as TickDelay).tick(FRAME)
	assert_int(_cuts().size()).is_equal(2)
	var small := YiCrescentFx.place(s, Vector2.ZERO, Vector2.RIGHT, 0)
	s.radius *= 1.2
	var big := YiCrescentFx.place(s, Vector2.ZERO, Vector2.RIGHT, 0)  # 닿는 끝이 넓어지면 획도 그만큼 앞으로 길어진다
	assert_float((big[1] as Vector2).length()).is_equal_approx((small[1] as Vector2).length() * 1.2, 1.0)


## 그만두면 (구역 넘기) 남은 획은 안 나온다.
func test_stopped_context_draws_no_more() -> void:
	var s := _storm()
	BladeStormFx.cut(ctx, s, Vector2.ZERO, Vector2.RIGHT, 5, 18, 0.3)
	ctx.stopped = true
	for i in 30:
		for n in player.get_children():
			if n is TickDelay:
				(n as TickDelay).tick(FRAME)
	assert_int(_cuts().size()).is_equal(0)


## 33 (사용자 "칼바람 검기가 순신을 가린다"): 앞머리 겹그림도, 긋는 첫 순간 적 위로 올리기도 없다 — 획은 늘 기술 층(순신 아래).
func test_no_stroke_is_lifted_over_the_hero() -> void:
	var s := _storm()
	var l := s.look.crescent
	assert_float(l.head_span).is_equal(0.0)
	assert_float(l.lift_s).is_equal(0.0)
	YiCrescentFx.cut(ctx, s, Vector2.ZERO, Vector2.UP, 0, 0.0, 0.1)
	var heads := ctx.fx.get_children().filter(func(n: Node) -> bool: return n is BladeCutFx and n.has_meta(&"head"))
	assert_int(heads.size()).is_equal(0)
	for n in ctx.fx.get_children():
		n.free()


## 33 새 붓획: 줄·막타는 영웅 둘레 원호 (불룩한 쪽 앞, 양 끝 부채 끝), 막타는 앞으로 날아가 길이 끝에서 반지름이 같다.
func test_brush_strokes_are_arcs_and_the_last_flies_to_the_end() -> void:
	var s := _storm(false)
	assert_bool(s.look.crescent.tex_stroke).is_true()
	var n: YiBowStroke = auto_free(YiBowStroke.new())
	n.dir = Vector2.UP
	n.side = 1.0
	n.arc_r = 400.0
	n.arc_half = deg_to_rad(40.0)
	assert_float(n.point(0.5).length()).is_equal_approx(400.0, 0.01)
	assert_float(n.point(0.5).normalized().dot(Vector2.UP)).is_equal_approx(1.0, 0.001)  # 가운데가 앞
	assert_float(n.point(0.0).length()).is_equal_approx(400.0, 0.01)  # 양 끝도 같은 반지름 = 부채 호
	assert_float(absf(n.point(0.0).angle_to(n.point(1.0)))).is_equal_approx(deg_to_rad(80.0), 0.001)
	n.fly_r0 = 120.0
	n.fly_t0 = 0.18
	n.fly_t = 0.2
	n._t = 0.0
	assert_float(n.point(0.5).length()).is_equal_approx(120.0, 0.01)
	n._t = 0.38
	assert_float(n.point(0.5).length()).is_equal_approx(400.0, 0.01)



## 막타 뒤 흰 줄 (12-28): 떠날 때도 끝에서도 부채 폭에 비례하고, 앞날이 지나는 때는 먼 적일수록 늦으며 길이 끝은 날아가는 시간과 같다.
func test_white_line_reaches_far_enemies_later() -> void:
	var s := _storm(false)
	var g := YiFinalWave.shape(s, Vector2.RIGHT)
	assert_float(g[1]).is_equal_approx(2.0 * s.radius * sin(deg_to_rad(s.cone_deg) * 0.5), 0.01)
	var last := -1.0
	for d in [0.5, 0.7, 0.9, 1.0]:
		var t := YiFinalWave.arrive(s, g, Vector2(s.radius * d, 0.0), Vector2.RIGHT, 0.0, true)
		assert_float(t).is_greater(last)
		last = t
	assert_float(last).is_equal_approx(s.look.crescent.fly_time, 0.005)
	assert_float(YiFinalWave.arrive(s, g, Vector2(-100.0, 0.0), Vector2.RIGHT, 0.0, false)).is_equal(-1.0)  # 뒤로는 안 간다


## 막타가 옆 졸병에게는 제 몫만 (잔 칼이 안 닿던 자리), 정면 졸병과 대장은 온몫 (12-28).
func test_finale_side_share_only_for_side_troops() -> void:
	var s := _storm(false)
	var e: Enemy = auto_free(preload("res://scenes/enemy.tscn").instantiate())
	e.data = preload("res://data/enemies/heavy.tres").duplicate()
	e.data.is_boss = false
	world.add_child(e)
	e.set_physics_process(false)
	e.global_position = Vector2(100.0, 0.0)
	assert_float(YiFinalWave.side_k(s, e, Vector2.ZERO, Vector2.RIGHT)).is_equal(1.0)
	if StrongestFoe.rank(e) < 2:
		assert_float(YiFinalWave.side_k(s, e, Vector2.ZERO, Vector2.UP)).is_between(0.3, 0.6)
	e.data.is_boss = true
	assert_float(YiFinalWave.side_k(s, e, Vector2.ZERO, Vector2.UP)).is_equal(1.0)


## 막타 때 (사용자 12-28 "칼이랑 맞추고 좀 늦춰야"): 쓴 뒤 1.0초, 다 채움도 그보다 0.45초 넘게 늦지 않다. 휘두름은 막타 앞까지 고르게.
func test_finale_lands_on_the_last_big_swing() -> void:
	var s := _plain()
	for many in [0, 1, 2, 3, 4]:
		s.extra_cuts = 3 * many
		var span := s.cut_total(1.0)
		var hit := YiFinalWave.hit_total(s, span)
		assert_float(hit).is_equal_approx(span - 0.1, 0.001)
		var n := YiCrescentFx.swings(s, hit)
		assert_int(n).is_equal(4 + many)
		var step := YiCrescentFx.step(s, hit)
		assert_float(float(n - 1) * step + YiCrescentFx.SWING_END).is_equal_approx(YiCrescentFx.pull_at(s, hit), 0.001)  # 마지막 잔 칼이 끝나자마자 뺀다
	s.extra_cuts = 0
	assert_float(YiFinalWave.hit_total(s, s.cut_total(1.0))).is_equal_approx(1.0, 0.001)


## 칼끝 표 (12-28): 새 붓획 초승달은 휘두름마다 하나, 칼이 앞을 지나는 때에 다 그어지고, 방향은 동작·겨눈 쪽의 표대로. 막타 앞 당김의 칼도 막타가 떠나는 때에 앞을 지난다.
func test_rows_follow_swings_and_blade_crossings() -> void:
	var s := _plain()
	var l := s.look.crescent
	l.tex_stroke = true
	var total := YiFinalWave.hit_total(s, 1.1)
	var step := YiCrescentFx.step(s, total)
	var r := YiCrescentFx.rows(s, 18, total)
	assert_int(r).is_equal(YiCrescentFx.swings(s, total))
	assert_int(r).is_greater_equal(2)
	for j in r:
		var start := float(j) * step
		var cross := YiCrescentFx.row_time(l, j, r, total, s) - start
		assert_float(cross).override_failure_message("swing %d" % j).is_between(0.07, 0.11)  # 표의 0도 지나는 때 0.07~0.11초
		assert_float(cross).is_between(l.beat_end[j % 3] - 0.02, l.beat_end[j % 3] + 0.02)
	assert_bool(YiCrescentFx.ltr(l, 0, Vector2.RIGHT)).is_false()  # 1타는 늘 오→왼
	assert_bool(YiCrescentFx.ltr(l, 1, Vector2.RIGHT)).is_false()  # 2타 오른쪽은 오→왼, 나머지는 왼→오
	assert_bool(YiCrescentFx.ltr(l, 1, Vector2.LEFT)).is_true()
	assert_bool(YiCrescentFx.ltr(l, 2, Vector2.LEFT)).is_false()  # 3타 왼쪽만 오→왼
	assert_bool(YiCrescentFx.ltr(l, 2, Vector2.UP)).is_true()
	assert_float(YiCrescentFx.pull_at(s, total)).is_greater_equal(float(r - 1) * step + 0.09)  # 당김은 마지막 휘두름이 지난 뒤


## 많이 0~4장(모으기 가득): 초승달 4·5·6·7·8개 = 한 장에 휘두름 하나씩, 칼 수와 칼마다 피해는 그대로 (12-28).
func test_many_cards_add_one_stroke_each() -> void:
	var s := _plain()
	assert_float(s.extra_cut_time).is_equal_approx(0.035, 0.0001)
	var small := -1
	for k in 5:
		s.extra_cuts = 3 * k
		var total := s.cut_total(1.0)
		assert_float(total).is_equal_approx(1.10 + 0.105 * k, 0.001)
		assert_int(YiCrescentFx.rows(s, s.cut_count(1.0), YiFinalWave.hit_total(s, total))).override_failure_message("many %d" % k).is_equal(4 + k)


## 모은 칸 (사용자 12-29 "기모으는 차이가 없는데?"): 한 칸 2획, 두 칸 3획, 다 모음 4획. 굵기·머무는 시간도 칸마다 다르고 많이 패는 그 위에 얹힌다.
func test_each_charge_step_shows_more_strokes() -> void:
	var s := _plain()
	var l := s.look.crescent
	for many in [0, 1, 4]:
		s.extra_cuts = 3 * many
		for step in 3:
			var total := YiFinalWave.hit_total(s, s.cut_total((step + 1) / 3.0))
			assert_int(YiCrescentFx.charge_step(s, total)).override_failure_message("많이 %d 칸 %d" % [many, step]).is_equal(step)
			assert_int(YiCrescentFx.swings(s, total)).is_equal(2 + step + many)
			assert_float(YiCrescentFx.step(s, total)).is_greater_equal(0.08)
		for c in [0.65, 0.97]:  # 칸이 다 차기 직전 = 아직 앞 칸 (겨눔 획과 같은 때)
			assert_int(YiCrescentFx.charge_step(s, YiFinalWave.hit_total(s, s.cut_total(c)))).is_equal(0 if c < 0.7 else 1)
	for i in 2:
		assert_float(l.charge_thick[i]).is_less(l.charge_thick[i + 1])
		assert_float(l.charge_stay[i]).is_less(l.charge_stay[i + 1])


## 머무는 시간 (사용자 12-29 "칼바람 물결을 좀 더 길게 잡아줘"): 다 그어진 뒤 0.15초 넘게 또렷하고, 한 번에 또렷한 줄은 셋까지.
func test_rows_stay_long_enough_to_see() -> void:
	var s := _storm(false)
	var l := s.look.crescent
	assert_float(l.row_stay.x * l.charge_stay[0]).is_greater_equal(0.15)
	var total := YiFinalWave.hit_total(s, s.cut_total(1.0))
	var gap := YiCrescentFx.step(s, total)
	assert_float(gap).is_less(l.row_stay.x + l.row_stay.y)  # 새 줄이 놓일 때 앞 줄이 아직 보인다
	assert_int(floori(l.row_stay.x / gap) + 1).is_less_equal(3)
