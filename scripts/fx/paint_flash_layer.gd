class_name PaintFlashLayer
extends Node2D
## 짧은 붓 그림 조각 층 (12-17): 졸개 친 순간(TroopHitFx)·아군 나타남(AllyArrivalFx)이 함께 쓴다.
## 조각은 미리 잡은 칸(CAP)을 돌려 쓰고 (넘치면 가장 오래된 것을 덮음 — 군중에서 비용 상한), 그림 한 장마다 한 번에 그린다
## (InkBatch, 쓰는 그림 수만큼 그리기 호출). 비면 그리지도 돌지도 않는다.
## 네 층: 막 위(FRONT) · 바닥(몸 아래, Feedback.decals 밑) · 위(몸 위) · 빛(더하기 섞기: 번쩍·불똥).

## FRONT = 맞은 순간의 어두운 막 위, 영웅과 같은 층 (HurtCueData.hero_z): 영웅을 맞힌 졸병 획만 (39).
enum Layer { FLOOR, TOP, ADD, FRONT }
const META := &"paint_flash_layer"
const CAP := 48
## 앞날 색을 따로 준 조각: 그림 너비의 x까지 뒤 색, y부터 앞날 색, 사이는 번짐. 초승달의 굵은 배(0.74부터)는 거의 뒤 색이고
## 맨 앞 입술만 앞날 색 — 밝은 바닥에서 앞이 통째로 묻히지 않게.
const EDGE := Vector2(0.87, 0.95)

var _layer := PackedInt32Array()
var _tex := PackedInt32Array()
var _pos := PackedVector2Array()
var _vel := PackedVector2Array()
var _size := PackedVector2Array()
var _rot := PackedFloat32Array()
var _grow := PackedFloat32Array()
var _t := PackedFloat32Array()
var _life := PackedFloat32Array()
var _color := PackedColorArray()
var _edge := PackedColorArray()
var _dry := PackedFloat32Array()
var _next := 0
var _live := 0
var _texs: Array[Texture2D] = []
var _tex_index := {}
var _batches: Array[InkBatch] = []
var _floor: Node2D
var _add: Node2D
var _front: Node2D


func _init(cap: int = CAP) -> void:
	var n := maxi(cap, 1)
	_layer.resize(n)
	_tex.resize(n)
	_pos.resize(n)
	_vel.resize(n)
	_size.resize(n)
	_rot.resize(n)
	_grow.resize(n)
	_t.resize(n)
	_life.resize(n)
	_color.resize(n)
	_edge.resize(n)
	_dry.resize(n)
	_t.fill(-1.0)
	_add = Node2D.new()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_add.material = m
	add_child(_add)
	_add.draw.connect(_draw_layer.bind(_add, Layer.ADD))
	_front = Node2D.new()
	_front.z_as_relative = false
	_front.z_index = HurtCueData.get_default().hero_z
	add_child(_front)
	_front.draw.connect(_draw_layer.bind(_front, Layer.FRONT))
	_floor = Node2D.new()
	_floor.draw.connect(_draw_layer.bind(_floor, Layer.FLOOR))


## 바닥 층은 다른 부모(Feedback.decals) 밑이라 층과 함께 지운다 (안 붙었으면 바로, 붙었으면 다음 틀에).
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_floor):
		if _floor.is_inside_tree():
			_floor.queue_free()
		else:
			_floor.free()


## 전투 화면의 층 하나 (Feedback.fx 아래 처음 쓸 때 만든다). 바닥 층은 Feedback.decals(몸 아래 기술 그림 층) 밑에.
static func shared() -> PaintFlashLayer:
	var f := Feedback.instance
	if f == null or f.fx == null or not f.fx.is_inside_tree():
		return null
	var kept := MetaRef.live(f, META)
	if kept:
		return kept as PaintFlashLayer
	var l := PaintFlashLayer.new()
	l.name = "PaintFlashLayer"
	f.fx.add_child(l)
	var under: Node = f.decals if f.decals else f.fx
	under.add_child(l._floor)
	f.set_meta(META, l)
	return l


## dry > 0 = 꼬리(-x)의 그 몫이 붓이 마르듯 가늘고 옅어진다.
## 조각 하나 (edge 알파 > 0 = 나아가는 끝(+x)만 그 색, 그림은 한 장 그대로): size = 그림 너비·높이(px), grow = 끝까지 커지는 몫, rot = 돌림(라디안), 색 알파는 수명 따라 1 - k² 로 바램.
func put(lay: Layer, tex: Texture2D, pos: Vector2, vel: Vector2, size: Vector2, rot: float, grow: float, life: float, c: Color,
		edge := Color.TRANSPARENT, dry: float = 0.0) -> void:
	if tex == null or life <= 0.0:
		return
	var ti: int = _tex_index.get(tex, -1)
	if ti < 0:
		ti = _texs.size()
		_tex_index[tex] = ti
		_texs.append(tex)
		_batches.append(InkBatch.new())
	var i := _next
	_next = (_next + 1) % _t.size()
	if _t[i] < 0.0:
		_live += 1
	_layer[i] = lay
	_tex[i] = ti
	_pos[i] = pos
	_vel[i] = vel
	_size[i] = size
	_rot[i] = rot
	_grow[i] = grow
	_t[i] = 0.0
	_life[i] = life
	_color[i] = c
	_edge[i] = edge
	_dry[i] = dry
	_redraw()


func live_count() -> int:
	return _live


func live_on(lay: Layer) -> int:
	var n := 0
	for i in _t.size():
		if _t[i] >= 0.0 and _layer[i] == lay:
			n += 1
	return n


## 그 층에 most개까지만: 넘치면 가장 먼저 놓인 것을 지운다 (새로 맞은 것이 보이게).
func keep_newest(lay: Layer, most: int) -> void:
	while live_on(lay) > most:
		var old := -1
		for k in _t.size():  # _next부터 돌면 놓인 차례
			var i := (_next + k) % _t.size()
			if _t[i] >= 0.0 and _layer[i] == lay:
				old = i
				break
		_t[old] = -1.0
		_live -= 1


func _process(delta: float) -> void:
	if _live == 0:
		return
	step(delta)
	_redraw()  # 마지막 조각이 사라진 틀에도 한 번 (지움)


func step(delta: float) -> void:
	for i in _t.size():
		if _t[i] < 0.0:
			continue
		_t[i] += delta
		if _t[i] >= _life[i]:
			_t[i] = -1.0
			_live -= 1
		else:
			_pos[i] += _vel[i] * delta


func _redraw() -> void:
	queue_redraw()
	_add.queue_redraw()
	_front.queue_redraw()
	if is_instance_valid(_floor):
		_floor.queue_redraw()


func _draw() -> void:
	_draw_layer(self, Layer.TOP)


func _draw_layer(canvas: CanvasItem, lay: Layer) -> void:
	if _live == 0:
		return
	var inv := canvas.get_global_transform().affine_inverse()
	for i in _t.size():
		if _t[i] < 0.0 or _layer[i] != lay:
			continue
		var k := _t[i] / _life[i]
		var c := _color[i]
		c.a *= 1.0 - k * k
		var s := _size[i] * (1.0 + _grow[i] * (1.0 - (1.0 - k) * (1.0 - k)))
		var xf := inv * Transform2D(_rot[i], _pos[i])
		if _dry[i] > 0.0:
			dried(_batches[_tex[i]], xf, s, c, Color(_edge[i], _edge[i].a * (1.0 - k * k)) if _edge[i].a > 0.0 else c, _dry[i])
		elif _edge[i].a > 0.0:
			two_tone(_batches[_tex[i]], xf, s, c, Color(_edge[i], _edge[i].a * (1.0 - k * k)))
		else:
			_batches[_tex[i]].stamp(xf, Rect2(-s * 0.5, s), c)
	for j in _batches.size():
		_batches[j].flush(canvas, _texs[j])


## 그림 한 장을 세로로 셋으로 나눠 (겹치지 않음) 뒤 색 → 번짐 → 앞날 색.
static func two_tone(b: InkBatch, xf: Transform2D, s: Vector2, back: Color, edge: Color) -> void:
	var xs: Array[float] = [0.0, EDGE.x, EDGE.y, 1.0]
	var cs: Array[Color] = [back, back, edge, edge]
	for j in 3:
		var l := (xs[j] - 0.5) * s.x
		var r := (xs[j + 1] - 0.5) * s.x
		var h := s.y * 0.5
		b.tex_quad(xf * PackedVector2Array([Vector2(l, -h), Vector2(r, -h), Vector2(r, h), Vector2(l, h)]),
			PackedColorArray([cs[j], cs[j + 1], cs[j + 1], cs[j]]),
			PackedVector2Array([Vector2(xs[j], 0), Vector2(xs[j + 1], 0), Vector2(xs[j + 1], 1), Vector2(xs[j], 1)]))


## 꼬리가 마른 획: 같은 그림 한 장을 세로 칸으로 나눠, 꼬리 칸일수록 납작하고 옅게.
static func dried(b: InkBatch, xf: Transform2D, s: Vector2, back: Color, edge: Color, dry: float) -> void:
	var xs: Array[float] = [0.0, dry * 0.25, dry * 0.5, dry * 0.75, dry, EDGE.x, EDGE.y, 1.0]
	for j in xs.size() - 1:
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		var uvs := PackedVector2Array()
		for q: Vector2 in [Vector2(xs[j], 0), Vector2(xs[j + 1], 0), Vector2(xs[j + 1], 1), Vector2(xs[j], 1)]:
			var k := clampf(q.x / dry, 0.0, 1.0)
			var c := edge if q.x >= EDGE.y else back
			pts.append(xf * Vector2((q.x - 0.5) * s.x, (q.y - 0.5) * s.y * lerpf(0.08, 1.0, sqrt(k))))
			cols.append(Color(c, c.a * k))
			uvs.append(q)
		b.tex_quad(pts, cols, uvs)


func _exit_tree() -> void:
	if is_instance_valid(_floor) and not _floor.is_queued_for_deletion():
		_floor.queue_free()
