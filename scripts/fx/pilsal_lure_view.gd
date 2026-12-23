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
var _fall_t := -1.0  # 벤 뒤 지난 초
var _landed := 0  # 닿은 대 수
var _down := Vector2.ZERO  # 대나무가 덮치는 자리 (대장 몸)
const LEAF := preload("res://assets/vfx/enemy/jungnim/leaves/leaf_burst.png")
## 선 대숲 그림에서 굵은 대 하나씩 (텍스처 px) · 대장 위에 눕는 자리·각 · 하나씩 떨어지는 틈 (초).
const CULMS: Array[Rect2] = [Rect2(62, 122, 94, 318), Rect2(262, 122, 94, 318), Rect2(163, 134, 86, 318)]
const LIE: Array[Vector2] = [Vector2(-14, 18), Vector2(20, -52), Vector2(0, -14)]
const TURN: Array[float] = [1.32, 1.86, 1.5]
const GAP := 0.11
const SNAP_Y := 0.6  # 꺾인 그림에서 갈라진 자리 (위에서부터의 몫)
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
	_end = (1.8 if _fall_t >= 0.0 else 0.6) if won else 0.3  # 쓰러진 대나무는 기꺾 동안 대장 위에 남는다


## 벴다: 갈라진 자리 위가 떨어져 나와 대장을 덮친다.
func fell() -> void:
	_fall_t = 0.0
	_down = a.boss.global_position
	PilsalKegBlast.play_art(get_parent(), spots[_bite] + Vector2(0, -_size().y * 0.4), LEAF, data.lure_art_px * 1.1, 0.4, 0.25)


func _size() -> Vector2:
	var tex := data.lure_snag
	var w := data.lure_art_px * 1.2
	return Vector2(w, w * tex.get_height() / tex.get_width()) if tex else Vector2(w, w)


func _process(delta: float) -> void:
	_t += delta
	if _bite >= 0:
		_bite_t += delta
	if _fall_t >= 0.0:
		_fall_t += delta
		if _landed < CULMS.size() and _fall_t >= _culm_end(_landed):
			_landed += 1
			var last := _landed == CULMS.size()
			PilsalKegBlast.play_art(get_parent(), a.boss.global_position if is_instance_valid(a.boss) else _down, LEAF, data.lure_art_px * (2.0 if last else 1.1), 0.6 if last else 0.35, 0.0 if last else 0.3)
			if Feedback.instance and not last:
				Feedback.instance.play(&"e_heavy", 0.0, 1.1 + 0.15 * _landed)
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
		if i == _bite and _fall_t >= 0.0:
			_falling(i, f)
		elif i == _bite:
			_bamboo(_top, i, f)
			if data.lure_cut_time > 0.0:
				_cut_here(i, f)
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


## 벨 자리: 갈라진 곳을 가로지르는 한지빛 붓 획이 숨 쉰다 (고리 아님 — 베라는 뜻이라 획).
func _cut_here(i: int, f: float) -> void:
	var at := spots[i] + Vector2(0, 18 - _size().y * (1.0 - SNAP_Y))
	var k := 0.5 + 0.5 * sin(_bite_t * TAU * 2.5)
	var half := Vector2(data.lure_art_px * (0.5 + 0.08 * k), -data.lure_art_px * 0.2)
	InkPaint.along(_top, InkPaint.STROKE, at - half, at + half, 30.0, Color(0.02, 0.03, 0.02, 0.8 * f))
	InkPaint.along(_top, InkPaint.STROKE, at - half, at + half, 17.0, Color(AnswerMark.DEFAULT.color, (0.7 + 0.3 * k) * f))


## 벤 뒤: 밑동은 서 있고, 굵은 대 셋이 튀어 올랐다가 하나씩 대장을 가로로 내리덮는다. 덮은 뒤엔 대장 몸을 따라간다 (밀려나도 위에 얹힌 채).
func _falling(i: int, f: float) -> void:
	var tex := data.lure_snag
	if tex:
		var s := _size()
		var tw := float(tex.get_width())
		var th := float(tex.get_height())
		_top.draw_set_transform(spots[i] + Vector2(0, 18), 0.0, Vector2(-1.0 if a.home.x > spots[i].x else 1.0, 1.0))
		_top.draw_texture_rect_region(tex, Rect2(-s.x * 0.5, -s.y * (1.0 - SNAP_Y), s.x, s.y * (1.0 - SNAP_Y)), Rect2(0, th * SNAP_Y, tw, th * (1.0 - SNAP_Y)), Color(1, 1, 1, f))
	var boss_at := a.boss.global_position if a and is_instance_valid(a.boss) else _down
	var from := spots[i] + Vector2(0, 18 - _size().y * (1.0 - SNAP_Y))
	for n in CULMS.size():
		var src: Rect2 = CULMS[n]
		var px := src.size * (data.lure_art_px * 1.55 / 425.0)
		var k := _culm_k(n)
		var go := k * k
		var start := from + Vector2((n - 1) * 46.0, -px.y * 0.5)
		var at := start.lerp(boss_at + LIE[n], go) - Vector2(0, sin(minf(k * 1.25, 1.0) * PI) * 110.0)
		var over := clampf((_fall_t - _culm_end(n)) / 0.16, 0.0, 1.0)
		at.y -= sin(over * PI) * 16.0  # 떨어져 한 번 튐
		var turn := lerpf((n - 1) * 0.12, TURN[n] * (1.0 if boss_at.x >= spots[i].x else -1.0), go)
		_top.draw_set_transform(at + Vector2(9, 12), turn, Vector2.ONE)
		_top.draw_texture_rect_region(data.lure_stand_art, Rect2(-px * 0.5, px), src, Color(0, 0, 0, 0.45 * f))  # 먹 그림자
		_top.draw_set_transform(at, turn, Vector2.ONE)
		_top.draw_texture_rect_region(data.lure_stand_art, Rect2(-px * 0.5, px), src, Color(1, 1, 1, f))
	_top.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## n번째 대가 떨어진 몫 (0~1)과 닿는 때(초): 끝에서부터 GAP씩 앞당겨, 마지막 것이 lure_fall_time에 닿는다.
func _culm_end(n: int) -> float:
	return data.lure_fall_time - GAP * (CULMS.size() - 1 - n)


func _culm_k(n: int) -> float:
	var lead := data.lure_fall_time - GAP * (CULMS.size() - 1)
	return clampf((_fall_t - (_culm_end(n) - lead)) / lead, 0.0, 1.0)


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
