class_name PaintFlashLayer
extends Node2D
## 짧은 붓 그림 조각 층 (12-17): 졸개 친 순간(TroopHitFx)·아군 나타남(AllyArrivalFx)이 함께 쓴다.
## 조각은 미리 잡은 칸(CAP)을 돌려 쓰고 (넘치면 가장 오래된 것을 덮음 — 군중에서 비용 상한), 그림 한 장마다 한 번에 그린다
## (InkBatch, 쓰는 그림 수만큼 그리기 호출). 비면 그리지도 돌지도 않는다.
## 세 층: 바닥(몸 아래, Feedback.decals 밑) · 위(몸 위) · 빛(더하기 섞기: 번쩍·불똥).

enum Layer { FLOOR, TOP, ADD }
const META := &"paint_flash_layer"
const CAP := 48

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
var _next := 0
var _live := 0
var _texs: Array[Texture2D] = []
var _tex_index := {}
var _batches: Array[InkBatch] = []
var _floor: Node2D
var _add: Node2D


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
	_t.fill(-1.0)
	_add = Node2D.new()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_add.material = m
	add_child(_add)
	_add.draw.connect(_draw_layer.bind(_add, Layer.ADD))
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


## 조각 하나: size = 그림 너비·높이(px), grow = 끝까지 커지는 몫, rot = 돌림(라디안), 색 알파는 수명 따라 1 - k² 로 바램.
func put(lay: Layer, tex: Texture2D, pos: Vector2, vel: Vector2, size: Vector2, rot: float, grow: float, life: float, c: Color) -> void:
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
	_redraw()


func live_count() -> int:
	return _live


func live_on(lay: Layer) -> int:
	var n := 0
	for i in _t.size():
		if _t[i] >= 0.0 and _layer[i] == lay:
			n += 1
	return n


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
		_batches[_tex[i]].stamp(inv * Transform2D(_rot[i], _pos[i]), Rect2(-s * 0.5, s), c)
	for j in _batches.size():
		_batches[j].flush(canvas, _texs[j])


func _exit_tree() -> void:
	if is_instance_valid(_floor) and not _floor.is_queued_for_deletion():
		_floor.queue_free()
