class_name PilsalBeaconView
extends Node2D
## 오시와케 봉화 그림 (12-23): 있는 화톳불 그림 하나로 꺼진 봉화(불꽃 윗부분을 뺀 그릇)와 켜진 봉화(그림 전체). 발밑에 숨쉬는 붓 고리와 위 화살 하나,
## 화면 밖이면 가장자리 화살 (AnswerMark와 같은 한지빛). 낚은 불화살이 봉화로 날아가 불이 붙고, 신라 군사의 화살 획이 오시와케에게 쏟아진다.

const SIZE := Vector2(134, 180)
const UNLIT_FROM := 0.42  # 그림 위에서 이만큼은 불꽃
const PAPER := Color(0.96, 0.92, 0.82, 0.95)
const INK := Color(0.0, 0.0, 0.02, 0.5)
const EDGE_PX := 110.0
const LINGER := 1.6
const RAIN := 9

var boss: Enemy
var answer: PilsalBeaconAnswer
var _t := 0.0
var _lit := -1.0
var _ending := -1.0
var _top: Node2D  # 화살 층: 대장 몸보다 위 (화면 가장자리 화살이 대장에 덮이던 것, 메인 12-23)


static func make(e: Enemy, a: PilsalBeaconAnswer) -> PilsalBeaconView:
	if GameTime.clock.is_valid() or e.get_parent() == null or a.rule.beacon_art == null:
		return null
	var v := PilsalBeaconView.new()
	v.boss = e
	v.answer = a
	v.z_as_relative = false
	v.z_index = 6
	v._top = Node2D.new()
	v._top.z_as_relative = false
	v._top.z_index = AnswerMark.DEFAULT.top_z
	v._top.draw.connect(v._draw_top)
	v.add_child(v._top)
	e.get_parent().add_child(v)
	return v


## 불이 붙었다: 봉화가 타오르고 화살 획이 대장에게 쏟아진다 (난수 없음, 번호로 엇갈림).
func light() -> void:
	_lit = _t
	if not is_instance_valid(boss):
		return
	for i in RAIN:
		var u := float(i) / (RAIN - 1)
		var to := boss.global_position + Vector2(lerpf(-90.0, 90.0, u), 26.0 * (1.0 if i % 2 == 0 else -1.0))
		Feedback.vfx_stroke(to + Vector2(-150.0, -420.0 - 40.0 * (i % 3)), to, 12.0, 0.35 + 0.04 * (i % 3), Color(1.0, 0.72, 0.3, 0.95))
	if Feedback.instance:
		Feedback.instance.play(&"gugak_buk", 0.0, 0.8)
		Feedback.instance.play(&"e_bow", 0.0, 0.7)
		Feedback.instance.add_trauma(0.45)


func release() -> void:
	_ending = 0.0


func _process(delta: float) -> void:
	_t += delta
	if _ending >= 0.0:
		_ending += delta
	if _ending > (LINGER if _lit >= 0.0 else 0.35) or (_ending < 0.0 and not is_instance_valid(boss)):
		queue_free()
		return
	queue_redraw()
	_top.queue_redraw()


func _draw() -> void:
	var at := answer.spot
	var a := 1.0
	if _ending >= 0.0:
		a = clampf(1.0 - _ending / (LINGER if _lit >= 0.0 else 0.35), 0.0, 1.0)
	var tex := answer.rule.beacon_art
	var ts := tex.get_size()
	if _lit < 0.0:
		var pulse := 0.85 + 0.15 * sin(_t * TAU * 1.4)
		InkPaint.stamp(self, InkPaint.BRUSH_RING, at, _t * 0.5, Vector2(150, 96) * pulse, Color(INK, INK.a * a))
		InkPaint.stamp(self, InkPaint.BRUSH_RING, at, _t * 0.5, Vector2(136, 86) * pulse, Color(PAPER, PAPER.a * a))
		var cut := ts.y * UNLIT_FROM
		var h := SIZE.y * (1.0 - UNLIT_FROM)
		draw_texture_rect_region(tex, Rect2(at.x - SIZE.x * 0.5, at.y + 24.0 - h, SIZE.x, h), Rect2(0, cut, ts.x, ts.y - cut), Color(0.72, 0.7, 0.7, a))
	else:
		var grow := 1.0 + 0.25 * clampf(1.0 - (_t - _lit) / 0.35, 0.0, 1.0)
		var s := SIZE * grow
		draw_texture_rect(tex, Rect2(at.x - s.x * 0.5, at.y + 24.0 - s.y, s.x, s.y), false, Color(1.15, 1.1, 1.0, a))
	if answer.caught() and _lit < 0.0 and answer.rule.shot and answer.rule.shot.shot_look:  # 끌려가는 불화살
		var u := clampf((EnemyAttack.now_sec() - answer.caught_at) / maxf(answer.lit_at - answer.caught_at, 0.01), 0.0, 1.0)
		var look := answer.rule.shot.shot_look
		draw_set_transform(answer.from.lerp(at, u), (at - answer.from).angle(), Vector2.ONE * answer.rule.shot_scale)
		draw_texture_rect(look.art, look.art_rect, false, Color.WHITE)
		draw_set_transform(Vector2.ZERO)


func _draw_top() -> void:
	if _lit < 0.0 and _ending < 0.0:
		_point(answer.spot)


## 봉화 위 화살, 화면 밖이면 가장자리 화살 (_top에 그림).
func _point(at: Vector2) -> void:
	var vp := get_viewport()
	var view := (vp.get_canvas_transform().affine_inverse() * vp.get_visible_rect()).grow(-56.0)
	if view.has_area() and not view.has_point(at):
		var edge := BossFlagGuide.edge_point(view, view.get_center(), at)
		var ang := (at - view.get_center()).angle()
		InkPaint.stamp(_top, InkPaint.DOT, edge, 0.0, Vector2.ONE * EDGE_PX * 1.25, Color(INK, 0.75))
		InkPaint.stamp(_top, InkPaint.ARROW_HEAD, edge, ang, Vector2(EDGE_PX, EDGE_PX * 0.8), PAPER)
		return
	var up := at + Vector2(0, -118.0 - 8.0 * sin(_t * TAU * 1.4))
	InkPaint.stamp(_top, InkPaint.ARROW_HEAD, up, PI * 0.5, Vector2(80, 64) * 1.25, INK)
	InkPaint.stamp(_top, InkPaint.ARROW_HEAD, up, PI * 0.5, Vector2(80, 64), PAPER)
