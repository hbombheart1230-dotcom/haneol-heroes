extends GdUnitTestSuite
## 땅에 붙은 달리기 (35 사용자 12-28 "이동할때 떠보이는거 다 바꿔"): 나간 거리로 칸을 넘기고, 닿은 발은 땅에서 6px 넘게 밀리지 않는다.

const EVENT := preload("res://data/stages/setpieces/four_garrisons_pajeo.tres")
const SIZE := Vector2(660, 1174)


func _d() -> AmbushSceneData:
	return EVENT.show.scene as AmbushSceneData


## 화면에 그려지는 닿은 발끝 자리.
func _toe(g: RunGait, at: Vector2) -> Vector2:
	return at + Vector2(g.side * g.d.toes[g.cell % 4] * g.scale, 0.0) + g.lean


## 한 걸음 동안 닿은 발이 가장 많이 움직인 거리.
func _worst(g: RunGait, path: PackedVector2Array) -> float:
	var worst := 0.0
	var first := Vector2.INF
	var leg := -1
	for k in path.size():
		g.run(path[k], k / 60.0)
		if g.cell % 4 == RunGait.Step.FLIGHT:
			leg = -1
			continue
		if leg != g.cell / 4:
			leg = g.cell / 4
			first = _toe(g, path[k])
		worst = maxf(worst, _toe(g, path[k]).distance_to(first))
	return worst


func test_planted_foot_does_not_slide() -> void:
	for side: float in [1.0, -1.0]:
		for v: float in [300.0, 620.0, 820.0, 1100.0]:
			for slope: float in [0.0, 0.2, 0.34]:
				var path := PackedVector2Array()
				for k in 90:
					path.append(Vector2(side * v, v * slope) * k / 60.0)
				assert_float(_worst(RunGait.new(_d().gait, side, 0.94), path)).override_failure_message("빠르기 %d 기울기 %.2f" % [v, slope]).is_less_equal(6.0)


## 한 바퀴에 여덟 자세가 차례로 다 나오고, 나간 거리는 두 걸음 폭이다.
func test_cells_follow_the_distance_not_the_time() -> void:
	var g := RunGait.new(_d().gait, 1.0, 1.0)
	var seen: Array[int] = []
	var x := 0.0
	g.run(Vector2.ZERO, 0.0)
	while x < g.step_length() * 2.0 - 1.0:
		x += 1.0
		g.run(Vector2(x, 0), 0.0)
		if seen.is_empty() or seen[-1] != g.cell:
			seen.append(g.cell)
	assert_array(seen.slice(0, 8)).contains_exactly([2, 3, 4, 5, 6, 7, 0, 1])
	var still := g.cell
	for k in 30:
		g.run(Vector2(x, 0), k / 60.0)
	assert_int(g.cell).is_equal(still)


## 뜬 동안에만 그림자가 작아지고, 발이 닿을 때마다 흙먼지가 하나씩.
func test_shadow_and_dust_follow_the_feet() -> void:
	var g := RunGait.new(_d().gait, 1.0, 1.0)
	var born := {}
	var was := Vector2.ZERO
	for k in 60:
		var at := Vector2(k * 13.0, 0)
		g.run(at, k / 60.0)
		assert_float(g.foot.distance_to(was)).override_failure_message("그림자가 튐 %d" % k).is_less(45.0)
		was = g.foot
		if g.cell % 4 != RunGait.Step.FLIGHT:
			assert_float(g.air).is_equal(0.0)
			assert_float(g.up).is_equal(0.0)
		for p in g.puffs:
			born[p.z] = true
	assert_int(born.size()).is_between(6, 8)  # 출발 하나 + 780px에 걸음 여섯 남짓


## 옆모습은 위아래로 미끄러지지 않는다: 크게 비켜야 하면 비스듬한 길로.
func test_side_view_never_slides_up_or_down() -> void:
	var g := RunGait.new(_d().gait, 1.0, 1.0)
	var at := g.path(Vector2.ZERO)
	g.stand(at)
	for k in 20:
		var next := g.path(at + Vector2(12.0, 200.0))
		assert_float((next.y - at.y) / 12.0).is_less_equal(g.d.slope + 0.001)
		at = next
		g.run(at, k / 60.0)
	assert_float(g.path(at + Vector2(0.0, 200.0)).y).is_equal(at.y)


## 군사 모두 제 길에서: 달려나오고 나가는 동안 발이 안 밀리고, 다리가 못 따라갈 만큼 빠르지 않다.
func test_every_man_keeps_his_feet_on_the_ground() -> void:
	var d := _d()
	var foes: Array[Vector2] = [Vector2(90, 300), Vector2(250, 420), Vector2(300, 800), Vector2(410, 350), Vector2(600, 640)]
	for m in AmbushPlan.make(d, EVENT.sweep, foes, SIZE, [Vector2(330, 560)] as Array[Vector2]):
		for part: Vector2 in [Vector2(m.go_u + d.crouch, AmbushPlan.stop_u(d, m)), Vector2(m.hit_u + d.rest, d.after)]:
			var path := PackedVector2Array()
			var u := part.x
			while u < part.y:
				path.append(AmbushPlan.foot(d, m, u, 1.0))
				u += 1.0 / 60.0
			for k in range(1, path.size()):
				var go := path[k] - path[k - 1]
				assert_float(absf(go.x) * 60.0).is_less(1250.0)
				assert_float(absf(go.y)).is_less_equal(absf(go.x) * d.gait.slope + 0.01)
			assert_float(_worst(RunGait.new(d.gait, m.side if part.y < m.hit_u else -m.side, 1.0), path)).is_less_equal(6.0)


## 벨 때는 서 있다: 칼을 들며 한 발 미끄러지는 거리는 짧고, 거두는 동안은 제자리.
func test_men_stop_to_cut() -> void:
	var d := _d()
	var foes: Array[Vector2] = [Vector2(250, 420)]
	var m: AmbushPlan.Man = AmbushPlan.make(d, EVENT.sweep, foes, SIZE).filter(func(n: AmbushPlan.Man) -> bool: return n.target)[0]
	var x := func(u: float) -> float: return AmbushPlan.foot(d, m, m.hit_u + u, 1.0).x
	assert_float(absf(x.call(-0.001) - x.call(-d.wind))).is_less_equal(d.skid)
	assert_float(x.call(0.001)).is_equal_approx(x.call(d.rest - 0.001), 0.5)
	assert_int(AmbushPlan.cut_cell(d, m, m.hit_u - d.wind + 0.001)).is_equal(0)
	assert_int(AmbushPlan.cut_cell(d, m, m.hit_u + d.rest + 0.001)).is_equal(-1)
	var used := {}  # 달리기 여덟 칸과 벰 네 칸이 겹치지 않고 한 줄을 채운다
	for k in d.cut_frames:
		used[d.cut_first + k] = true
	var g := RunGait.new(d.gait, 1.0, 1.0)
	for k in 8:
		g.cell = k
		used[g.column()] = true
	assert_int(used.size()).is_equal(d.crowd.cells.x)
	assert_int(d.cut_scale.size()).is_equal(d.crowd.cells.y)


class Host:
	extends Node
	var player: Node2D


class Ev:
	var host := Host.new()
	var data: BattleEventData = EVENT


class Show:
	extends Node2D
	var data: AllyShowData = EVENT.show
	var ev := Ev.new()
	var u := 0.0
	var at := Vector2.ZERO

	func view_now() -> Rect2:
		return Rect2(at, SIZE)


## 진짜 그리기 코드로 한 판: 적장은 foe_v로, 영웅은 hero_v로 움직인다. 돌려줌 = [큰 타 때 적장과 군사 높이 차, 한 걸음 동안 닿은 발이 가장 밀린 거리].
func _play(foe_v: Vector2, hero_at: Vector2, hero_v: Vector2) -> Array[float]:
	var show := auto_free(Show.new()) as Show
	var hero := auto_free(Node2D.new()) as Node2D
	var foe := auto_free(Node2D.new()) as Node2D
	for n: Node2D in [show, hero, foe]:
		add_child(n)
	show.add_child(show.ev.host)
	show.ev.host.player = hero
	hero.position = hero_at
	foe.position = Vector2(330, 500)
	var p: Variant = load("res://scripts/world/hazards/ambush_painter.gd").new(show)
	p.begin()
	var d := _d()
	p._men = AmbushPlan.make(d, EVENT.sweep, [Vector2(90, 300), Vector2(250, 900)] as Array[Vector2], SIZE, [foe.position] as Array[Vector2])
	p._who[foe.position] = foe
	for i in p._men.size():
		p._gaits.append(RunGait.new(d.gait, p._men[i].side, 1.0))
		p._cut.append(-1)
	var out: Array[float] = [0.0, 0.0]
	var planted := {}
	var start := EVENT.sweep.strokes[0].from_u - 0.4
	for f in 160:
		show.u = start + f / 60.0
		foe.position += foe_v / 60.0
		hero.position += hero_v / 60.0
		p._men_paint(show.u, start + 0.4, Vector2.ZERO, SIZE)
		for i in p._men.size():
			var m: AmbushPlan.Man = p._men[i]
			var g: RunGait = p._gaits[i]
			if m.hit_u == 0.0 and absf(show.u) < 0.009:
				out[0] = maxf(out[0], absf(p._at[i].y - foe.position.y))
			if show.u < m.go_u + d.crouch or p._cut[i] >= 0 or g.cell % 4 == RunGait.Step.FLIGHT:
				planted.erase(i)
				continue
			var key := g.cell / 4
			if not planted.has(i) or planted[i][0] != key:
				planted[i] = [key, _toe(g, p._at[i])]
			assert_float(g.lean.length()).is_less_equal(d.gait.reach + 0.01)
			out[1] = maxf(out[1], _toe(g, p._at[i]).distance_to(planted[i][1]))
	print("[far] 적장 %s 영웅 %s: 높이 차 %.1f 발 밀림 %.1f" % [foe_v, hero_v, out[0], out[1]])
	return out


## 그려지는 자리로: 적장이 걸어도 같은 높이에서 베고, 비켜 달려도 닿은 발은 안 밀린다.
func test_drawn_men_meet_a_walking_leader_and_keep_their_feet() -> void:
	for v: Vector2 in [Vector2.ZERO, Vector2(0, 100), Vector2(0, -100), Vector2(60, 60)]:
		var got := _play(v, Vector2(330, 1000), Vector2.ZERO)
		assert_float(got[0]).override_failure_message("적장 %s: 높이 차 %.0f" % [v, got[0]]).is_less(70.0)
		assert_float(got[1]).override_failure_message("적장 %s: 발 밀림 %.1f" % [v, got[1]]).is_less_equal(6.0)


## 영웅이 위아래로 달려도 닿은 발은 땅에 있다.
func test_feet_stay_planted_while_the_hero_runs() -> void:
	for v: Vector2 in [Vector2(0, 340), Vector2(0, -340), Vector2(200, 200)]:
		assert_float(_play(Vector2.ZERO, Vector2(330, 600), v)[1]).override_failure_message("영웅 %s" % v).is_less_equal(6.0)
