class_name PilsalLureView
extends Node2D
## 죽림공 대숲·겨눔 획 그림 (12-22, PilsalLureAnswer): 굵은 대숲 → 낫이 박히면 꺾여 갈라진 대숲 (Codex image_gen 제 그림 둘).
## 대장에게서 영웅까지 붉은 겨눔 획 (적 예고색). 대숲이 막으면 획이 대숲에서 끊기고 그 끝을 한지빛 획이 가로막는다 — 숨은 것이 바로 읽히게.

const AIM := Color(0.78, 0.13, 0.1)
const GOLD := Color(0.98, 0.80, 0.34)  # 여기 서라 (오시와케 물러날 자리와 같은 말)

var _ink := InkBatch.new()  # 밑동 그림 조각
var a: PilsalLureAnswer
var data: PilsalAnswerData
var spots := PackedVector2Array()
var _t := 0.0
var _bite := -1
var _bite_t := 0.0
var _end := -1.0
var _fall_t := -1.0  # 벤 뒤 지난 초
const SNAP_Y := 0.6  # 베는 높이 (선 대숲 그림 위에서부터의 몫)
const SLOPE := 0.43  # 베는 획의 기울기 (PilsalBambooFall._slash와 같음)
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


## 벴다: 비스듬한 획 하나가 대숲을 가로지르고, 벤 자리 위 줄기들이 넘어간다.
func fell() -> void:
	_fall_t = 0.0
	PilsalBambooFall.play(a.boss, spots[_bite] + Vector2(0, 18 - _size().y * (1.0 - SNAP_Y)), data.lure_art_px, data.lure_fall_time, data.payoff_push)


func _size() -> Vector2:
	var tex := data.lure_stand_art
	var w := data.lure_art_px
	return Vector2(w, w * tex.get_height() / tex.get_width()) if tex else Vector2(w, w)


func _process(delta: float) -> void:
	_t += delta
	if _bite >= 0:
		_bite_t += delta
	if _fall_t >= 0.0:
		_fall_t += delta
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


## 바닥: 쓸어 놓은 그늘 · 숨을 자리 화살촉 · 영웅보다 뒤에 있는 대숲 · 벤 뒤 밑동.
func _draw() -> void:
	var f := _fade()
	var p := _hero()
	for i in spots.size():
		if _bite < 0 and a.caught < 0 and is_instance_valid(a.boss):
			var way := (spots[i] - a.home).normalized()
			_shade(spots[i], way, a.hid == i, f)
			if a.hid != i:  # 숨을 땅: 어두운 그늘 가운데 한지빛으로 밝은 자리 (12-24: 작은 화살촉만으로는 어디인지 안 보였다)
				_ground(spots[i] + way * data.lure_behind * 0.5, f)
		if i == _bite and _fall_t >= 0.0:
			_stump(i, f)
		elif p == null or p.global_position.y >= spots[i].y:
			_bamboo(self, i, f)


## 대숲이 막아 주는 곳 (판정 그대로: 뒤로 lure_behind, 옆으로 lure_px): 붓으로 쓸어 놓은 그늘 — 획마다 길이·시작이 달라 가장자리가 풀린다. 숨으면 짙어진다.
func _shade(at: Vector2, way: Vector2, on: bool, f: float) -> void:
	var out := way.orthogonal()
	var n := 9
	for k in n:
		var u := lerpf(-1.0, 1.0, float(k) / (n - 1))
		var edge := absf(u)
		var from := at + out * u * data.lure_px + way * (6.0 + 22.0 * fmod(k * 0.62, 1.0))
		var to := from + way * data.lure_behind * (1.0 - 0.32 * edge * edge - 0.12 * fmod(k * 0.38, 1.0)) - out * u * 10.0
		InkPaint.along(self, InkPaint.STROKE, from, to, data.lure_px * (0.5 - 0.16 * edge), Color(0.03, 0.05, 0.04, ((0.62 if on else 0.42) - 0.16 * edge) * f), 0.06)


## 숨을 땅: 금빛 마른 붓 획 셋을 가로로 쓸어 놓는다 (동그라미 아님), 천천히 숨 쉰다.
func _ground(at: Vector2, f: float) -> void:
	var a0 := (0.62 + 0.16 * sin(_t * TAU * 1.3)) * f
	for k in 3:
		var half := Vector2(74.0 - 14.0 * absf(k - 1.0) - 6.0 * k, -5.0 + 3.0 * k)
		var mid := at + Vector2(8.0 * (k - 1), 22.0 * (k - 1))
		InkPaint.along(self, InkPaint.STROKE, mid - half, mid + half, 34.0, Color(GOLD, a0), 0.08)


## 숨을 자리: 금빛 큰 붓 화살촉이 아래로 까딱인다 (대숲 그림 위 층, 고리 대신, 숨으면 사라짐).
func _point(at: Vector2, f: float) -> void:
	var y := -52.0 + 14.0 * sin(_t * TAU * 1.3)
	InkPaint.stamp(_top, InkPaint.ARROW_HEAD, at + Vector2(0, y + 4.0), PI * 0.5, Vector2(108, 100), Color(0.02, 0.03, 0.02, 0.85 * f))
	InkPaint.stamp(_top, InkPaint.ARROW_HEAD, at + Vector2(0, y), PI * 0.5, Vector2(86, 78), Color(GOLD, f))


## 몸 위: 겨눔 획 · 영웅을 가려 주는 앞쪽 대숲 (옅게) · 박힌 대숲 (대장 몸 위, 물린 것이 보이게).
func _draw_top() -> void:
	var f := _fade()
	var m := AnswerMark.DEFAULT
	var p := _hero()
	for i in spots.size():
		if i == _bite and _fall_t >= 0.0:
			pass  # 밑동은 바닥 층 (_stump)
		elif i == _bite:
			_bamboo(_top, i, f)
			if data.lure_cut_time > 0.0:
				_cut_here(i, f)
		elif p and p.global_position.y < spots[i].y:
			_bamboo(_top, i, f * (0.6 if p.global_position.distance_to(spots[i]) < data.lure_art_px * 0.8 else 1.0))
	if _bite < 0 and a.caught < 0 and is_instance_valid(a.boss):
		for i in spots.size():
			if a.hid != i:
				_point(spots[i] + (spots[i] - a.home).normalized() * data.lure_behind * 0.5, f)
	if p and _bite < 0 and a.caught < 0 and is_instance_valid(a.boss):
		var from := a.home + Vector2(0, -20)
		var to := p.global_position
		var hid := a.hid >= 0
		if hid:
			to = spots[a.hid] - (spots[a.hid] - from).normalized() * data.lure_px * 0.9
		InkPaint.along(_top, InkPaint.STROKE, from, to, 30.0, Color(AIM, 0.75 * f), 0.15)
		var k := a.turning()
		if k > 0.0:  # 돌아설 쪽으로 발밑 붉은 획이 그어진다 (lure_shift_warn초, 다 그어지면 돈다)
			var foot := Vector2(0, 14)
			InkPaint.along(_top, InkPaint.STROKE, a.home + foot, (a.home + foot).lerp(a.shift_to + foot, ease(k, 0.6)), 46.0, Color(0.02, 0.03, 0.02, 0.7 * f), 0.1)
			InkPaint.along(_top, InkPaint.STROKE, a.home + foot, (a.home + foot).lerp(a.shift_to + foot, ease(k, 0.6)), 32.0, Color(AIM, 0.95 * f), 0.1)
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


## 벤 뒤: 선 대숲 그림의 밑동만, 획이 지나간 비스듬한 선으로 잘려 남는다 (윗동은 PilsalBambooFall의 줄기들이 이어받는다).
func _stump(i: int, f: float) -> void:
	var tex := data.lure_stand_art
	if tex == null:
		return
	var s := _size()
	var cut := -s.y * (1.0 - SNAP_Y)
	var lean := s.x * 0.5 * SLOPE
	var at := spots[i] + Vector2(0, 18)
	var pts := PackedVector2Array([Vector2(-s.x * 0.5, cut + lean), Vector2(s.x * 0.5, cut - lean), Vector2(s.x * 0.5, 0), Vector2(-s.x * 0.5, 0)])
	var uvs := PackedVector2Array()
	for k in pts.size():
		uvs.append(Vector2(pts[k].x / s.x + 0.5, 1.0 + pts[k].y / s.y))
		pts[k] += at
	var c := Color(1, 1, 1, f)
	_ink.tex_quad(pts, PackedColorArray([c, c, c, c]), uvs)  # 대숲 그림을 비스듬히 오려 붙임
	_ink.flush(self, tex)


func _bamboo(c: CanvasItem, i: int, f: float) -> void:
	if i == _bite and c == self:
		return
	var bit := i == _bite and data.lure_cut_time <= 0.0  # 베는 답은 벨 때까지 선 그림 그대로 (기울면 토막 뭉치로 보임, 12-23)
	var tex := data.lure_snag if bit else data.lure_stand_art
	if tex == null:
		return
	var w := data.lure_art_px * (1.2 if bit else 1.0)
	var h := w * tex.get_height() / tex.get_width()
	var side := -1.0 if bit and a.home.x > spots[i].x else 1.0  # 그림은 왼쪽에서 물린 것
	var shake := sin(_bite_t * TAU * 9.0) * 0.07 * maxf(1.0 - _bite_t / 0.6, 0.15) if bit else sin(_t * 1.7 + i) * 0.012 + (sin(_bite_t * TAU * 11.0) * 0.02 * maxf(1.0 - _bite_t / 0.5, 0.0) if i == _bite else 0.0)
	PropShadow.blot(c, spots[i] + Vector2(0, 10), w * 0.44, f)  # 발밑 그림자 (12-24: 대숲이 바닥에서 떠 보였다)
	c.draw_set_transform(spots[i] + Vector2(0, 18), shake, Vector2(side, 1.0))
	c.draw_texture_rect(tex, Rect2(-w * 0.5, -h, w, h), false, Color(StageLook.light_now(), f))  # 전장 빛으로 살짝 물들임
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
