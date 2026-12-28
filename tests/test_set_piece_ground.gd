extends GdUnitTestSuite
## 아군 군사와 말은 땅에 붙어 있다 (36): 영웅이 어느 쪽으로 달려 화면이 움직여도 디딘 발이 끌리지 않는다.

const SILLA := preload("res://data/stages/setpieces/silla_relief_host.tres")
const MANCHU := preload("res://data/stages/setpieces/manchuria_samjogo.tres")


## 장면 노드 흉내: 화면을 시험이 옮긴다.
class Show extends Node2D:
	var data: Resource
	var ev: Dictionary
	var u := -2.2
	var _cv: Node2D
	var stamps := 0
	var at := Rect2(0, 0, 660, 1468)

	func view_now() -> Rect2:
		return at


## 화면을 초속 run으로 옮기며 끝까지 그린다. 돌려줌 = 화면 안에서 디딘 발이 가장 많이 끌린 px.
func _worst(event: BattleEventData, wide: float, run: Vector2) -> float:
	var s: Show = auto_free(Show.new())
	s._cv = s
	s.data = event.show
	s.ev = {"data": event, "host": null}
	s.at.size.x = wide
	add_child(s)
	var p: SetPiecePainter = load(event.show.scene.painter()).new(s)
	p.begin()
	var worst := 0.0
	var steps := {}
	for k in int((2.1 + event.show.scene.after_time()) * 60.0):
		s.u = -2.1 + k / 60.0
		s.at.position += run / 60.0
		p.paint(0)
		for i in p._plants:
			if s.at.grow(60.0).has_point(p._plants[i][1]):
				worst = maxf(worst, p._plants[i][3])
				steps[Vector2i(i, p._plants[i][0])] = true
	assert_int(steps.size()).override_failure_message("디딘 발이 있어야: %d" % steps.size()).is_greater(10)  # 말은 화면과 같은 쪽으로 달리면 디딤이 적다
	return worst


func test_feet_stay_put_while_the_hero_runs() -> void:
	for event: BattleEventData in [SILLA, MANCHU]:
		for wide: float in [660.0, 1057.0]:  # S20 · 폴드 안쪽
			for run: Vector2 in [Vector2.ZERO, Vector2(342, 0), Vector2(-342, 0), Vector2(0, 342), Vector2(0, -342)]:
				var px := _worst(event, wide, run)
				assert_float(px).override_failure_message("%s 폭 %d 달림 %s: %.1fpx 끌림" % [event.call_name, wide, run, px]).is_less(6.0 if event == SILLA else 10.0)


## 디딘 동안은 발을 붙들 수 있는 만큼만 비킨다 (바퀴가 음수인 화면 밖 말도).
func test_a_planted_foot_limits_the_dodge() -> void:
	var s: Show = auto_free(Show.new())
	s.data = MANCHU.show
	s.ev = {"data": MANCHU, "host": null}
	var p := SetPiecePainter.new(s)
	for step: int in [-12, 3]:
		p.begin()
		p.hold_foot(0, step, Vector2.ZERO)
		var got := Vector2.ZERO
		for k in 20:
			got = p.dodge_ease(0, Vector2(150, 0), 12.0, step)
		assert_float(got.x).is_between(20.0, SetPiecePainter.HOLD)


func test_a_picture_over_the_hero_turns_faint() -> void:
	var room := Vector3(120, 60, 300)
	assert_float(SetPiecePainter.veil(Vector2(0, 40), Vector2.ZERO, room, 0.4)).is_equal_approx(0.4, 0.01)
	assert_float(SetPiecePainter.veil(Vector2(150, 40), Vector2.ZERO, room, 0.4)).is_equal_approx(1.0, 0.01)


## 졸병 자리를 시험이 정하는 기병.
class Riders extends "res://scripts/world/hazards/cavalry_painter.gd":
	var foes := PackedFloat32Array()

	func _grunts(_v: Rect2) -> PackedFloat32Array:
		return foes


func _riders() -> Riders:
	var s: Show = auto_free(Show.new())
	s._cv = s
	s.data = MANCHU.show
	s.ev = {"data": MANCHU, "host": null}
	add_child(s)
	var p := Riders.new(s)
	p.begin()
	return p


## 영웅이 위아래로 달려도 들어오는 말 줄은 앞쪽 졸병이 모인 높이를 지난다. 들어온 뒤에는 땅에 붙는다. 뒤에서 쫓아오면 앞세우지 않는다.
func test_the_wedge_comes_in_where_the_grunts_are() -> void:
	for run: float in [342.0, -342.0]:
		for foe: float in [1200.0, 300.0]:
			var p := _riders()
			var at: float = foe
			var slip := 0.0
			for k in 130:
				p.show.u = -2.2 + k / 60.0
				p.show.at.position.y += run / 60.0
				at += signf(p.show.at.get_center().y - at) * 150.0 / 60.0  # 졸병은 영웅에게 다가온다
				p.foes = PackedFloat32Array([at - 60.0, at, at + 60.0])
				p.paint(0)
				for i in p._plants:
					if p.show.at.grow(60.0).has_point(p._plants[i][1]):
						slip = maxf(slip, p._plants[i][3])
			var near := INF
			for y in p._lanes:
				near = minf(near, absf(y - at))
			if (foe - 734.0) * run < 0.0:
				assert_float(p._lead).is_equal(0.0)
				continue
			assert_float(near).override_failure_message("달림 %d 졸병 %d: 가장 가까운 줄 %.0fpx" % [run, foe, near]).is_less(160.0)
			assert_float(slip).is_less(10.0)


## 서 있으면 쐐기 그대로. 방향을 휙 바꿔도 줄이 튀지 않는다.
func test_the_lead_is_zero_standing_and_smooth_when_turning() -> void:
	var p := _riders()
	p.foes = PackedFloat32Array([1200.0])
	for k in 60:
		p.show.u = -2.2 + k / 60.0
		p.paint(0)
	assert_float(p._lead).is_equal(0.0)
	p = _riders()
	var last := 0.0
	for k in 70:
		p.show.u = -2.2 + k / 60.0
		p.show.at.position.y += 342.0 / 60.0 * (1.0 if (k / 20) % 2 == 0 else -1.0)
		p.foes = PackedFloat32Array([p.show.at.position.y + 1300.0])
		p.paint(0)
		assert_float(absf(p._lead - last)).is_less(30.0)
		last = p._lead


## 옅어지는 데 0.15초가 걸린다.
func test_fading_takes_its_time() -> void:
	var p := _riders()
	p.show.u = -1.0
	assert_float(p.fade(0, 1.0, 0.4)).is_equal(1.0)
	p.show.u = -0.925
	assert_float(p.fade(0, 0.4, 0.4)).is_equal_approx(0.7, 0.01)
	p.show.u = -0.84
	assert_float(p.fade(0, 0.4, 0.4)).is_equal_approx(0.4, 0.01)
