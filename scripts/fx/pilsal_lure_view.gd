class_name PilsalLureView
extends Node2D
## 죽림공 대숲·겨눔 획 그림 (12-22, PilsalLureAnswer): 굵은 대숲 → 낫이 박히면 꺾여 갈라진 대숲 (Codex image_gen 제 그림 둘).
## 대장에게서 영웅까지 붉은 겨눔 획 (적 예고색). 대숲이 막으면 획이 대숲에서 끊기고 그 끝을 한지빛 획이 가로막는다 — 숨은 것이 바로 읽히게.

const AIM := Color(0.78, 0.13, 0.1)

var a: PilsalLureAnswer
var data: PilsalAnswerData
var spots := PackedVector2Array()
var _t := 0.0
var _bite := -1
var _bite_t := 0.0
var _end := -1.0
var _top: Node2D


static func make(ans: PilsalLureAnswer) -> PilsalLureView:
	var host := ans.boss.get_parent()
	if host == null or GameTime.clock.is_valid():
		return null
	var v := PilsalLureView.new()
	v.a = ans
	v.data = ans.data
	v.spots = ans.spots
	host.add_child(v)
	host.move_child(v, 0)
	v.global_position = Vector2.ZERO
	return v


func _ready() -> void:
	_top = Node2D.new()
	_top.z_as_relative = false
	_top.z_index = 17
	_top.draw.connect(_draw_top)
	add_child(_top)


func bite(i: int) -> void:
	_bite = i


func finish(won: bool) -> void:
	_end = 0.6 if won else 0.3


func _process(delta: float) -> void:
	_t += delta
	if _bite >= 0:
		_bite_t += delta
	if _end >= 0.0:
		_end -= delta
		if _end < 0.0:
			queue_free()
			return
	queue_redraw()
	_top.queue_redraw()


func _fade() -> float:
	return minf(_t / 0.2, 1.0) if _end < 0.0 else clampf(_end / 0.3, 0.0, 1.0)


func _hero() -> Player:
	return MetaRef.valid(a.boss.target) as Player if a and is_instance_valid(a.boss) else null


## 바닥: 그늘 · 숨을 자리 고리 · 영웅보다 뒤에 있는 대숲.
func _draw() -> void:
	var f := _fade()
	var m := AnswerMark.DEFAULT
	var p := _hero()
	for i in spots.size():
		InkPaint.wash(self, spots[i], data.lure_art_px * 0.7, Color(0.03, 0.05, 0.03, 0.7 * f))
		if _bite < 0 and a.caught < 0 and is_instance_valid(a.boss):
			var way := (spots[i] - a.home).normalized()
			var hide := spots[i] + way * data.lure_behind * 0.5
			var on := a.hid == i
			_shade(spots[i], way, on, f)
			InkPaint.stamp(self, InkPaint.BRUSH_RING, hide, _t * 0.4, Vector2.ONE * (data.lure_px * 1.72 + 18.0), Color(0.02, 0.03, 0.02, f))
			InkPaint.stamp(self, InkPaint.BRUSH_RING, hide, _t * 0.4, Vector2.ONE * data.lure_px * 1.72, Color(m.color, (1.0 if on else 0.75 + 0.15 * sin(_t * TAU * 2.0)) * f))
		if p == null or p.global_position.y >= spots[i].y:
			_bamboo(self, i, f)


## 대숲이 막아 주는 곳 (판정 그대로: 뒤로 lure_behind, 옆으로 lure_px): 먹 그늘 + 양옆 한지빛 붓 획 — 어느 쪽이 숨을 곳인지 멀리서도.
func _shade(at: Vector2, way: Vector2, on: bool, f: float) -> void:
	var out := way.orthogonal() * data.lure_px
	draw_set_transform(at, way.angle(), Vector2.ONE)
	InkPaint.wash_rect(self, Rect2(20.0, -data.lure_px, data.lure_behind - 20.0, data.lure_px * 2.0), Color(0.02, 0.04, 0.03, (0.75 if on else 0.55) * f))
	draw_set_transform(Vector2.ZERO)
	for s: float in [1.0, -1.0]:
		InkPaint.along(self, InkPaint.STROKE, at + out * s + way * 20.0, at + out * s + way * data.lure_behind, 16.0, Color(AnswerMark.DEFAULT.color, (0.95 if on else 0.65) * f))


## 몸 위: 겨눔 획 · 영웅을 가려 주는 앞쪽 대숲 (옅게) · 박힌 대숲 (대장 몸 위, 물린 것이 보이게).
func _draw_top() -> void:
	var f := _fade()
	var m := AnswerMark.DEFAULT
	var p := _hero()
	for i in spots.size():
		if i == _bite:
			_bamboo(_top, i, f)
		elif p and p.global_position.y < spots[i].y:
			_bamboo(_top, i, f * (0.6 if p.global_position.distance_to(spots[i]) < data.lure_art_px * 0.8 else 1.0))
	if p and _bite < 0 and a.caught < 0 and is_instance_valid(a.boss):
		var from := a.home + Vector2(0, -20)
		var to := p.global_position
		var hid := a.hid >= 0
		if hid:
			to = spots[a.hid] - (spots[a.hid] - from).normalized() * data.lure_px * 0.9
		InkPaint.along(_top, InkPaint.STROKE, from, to, 30.0, Color(AIM, 0.75 * f), 0.15)
		if hid:  # 대숲이 막음: 획이 대숲 앞에서 끊기고 그 끝을 가로막는 한지빛 붓 획
			var bar := (to - from).normalized().orthogonal() * data.lure_px
			InkPaint.along(_top, InkPaint.STROKE, to - bar * 1.1, to + bar * 1.1, 40.0, Color(0.02, 0.03, 0.02, 0.9 * f))
			InkPaint.along(_top, InkPaint.STROKE, to - bar, to + bar, 26.0, Color(m.color, f))


func _bamboo(c: CanvasItem, i: int, f: float) -> void:
	if i == _bite and c == self:
		return
	var bit := i == _bite
	var tex := data.lure_snag if bit else data.lure_stand_art
	if tex == null:
		return
	var w := data.lure_art_px * (1.2 if bit else 1.0)
	var h := w * tex.get_height() / tex.get_width()
	var side := -1.0 if bit and a.home.x > spots[i].x else 1.0  # 그림은 왼쪽에서 물린 것
	var shake := sin(_bite_t * TAU * 9.0) * 0.07 * maxf(1.0 - _bite_t / 0.6, 0.15) if bit else sin(_t * 1.7 + i) * 0.012
	c.draw_set_transform(spots[i] + Vector2(0, 18), shake, Vector2(side, 1.0))
	c.draw_texture_rect(tex, Rect2(-w * 0.5, -h, w, h), false, Color(1, 1, 1, f))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
