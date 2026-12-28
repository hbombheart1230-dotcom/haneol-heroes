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
