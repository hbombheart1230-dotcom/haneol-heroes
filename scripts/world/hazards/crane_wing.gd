class_name CraneWing
extends Node2D
## 학익진의 물 (33): 날개마다 이어진 붓 획 하나 (이 노드, 바닥 층 — 배·적·영웅 몸 아래, 그리기 1)와
## 포탄이 떨어진 자리의 물기둥 (Pillars 노드, 배 위 · 적·영웅 몸 아래, 한 그림이라 묶임). 판정과 무관 — AllyShow의 시간 u와 화면을 읽기만 한다
## (느슨한 타입: 순환 참조를 만들지 않게).

const SEGS := 28
const SHADER := preload("res://shaders/ink_stroke.gdshader")

var show: Node2D
var d: CraneWingData
## 물기둥 [자리, 닿는 때, 크기] (CraneWingPainter.begin이 채운다).
var pillars: Array = []
var _pil := Node2D.new()
var _pts := PackedVector2Array()
var _uvs := PackedVector2Array()
var _idx := PackedInt32Array()
var _built := INF  ## 획을 만든 때 (벌어진 채 서 있는 동안은 다시 만들지 않는다)
var _warm := 3
var _drawn := false
var _before := INF


func _init(owner_show: Node2D, data: CraneWingData) -> void:
	show = owner_show
	d = data
	name = "CraneWing"
	z_as_relative = false
	z_index = 0
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("noise_tex", InkNoise.texture())
	m.set_shader_parameter("jitter", 0.0)  # 그어짐은 배를 따라 길어지며 보인다: 셰이더는 끝에 갈라지는 몫만
	m.set_shader_parameter("front_ink", 0.0)
	material = m
	_pil.name = "Pillars"
	_pil.z_as_relative = false
	_pil.z_index = 0
	_pil.draw.connect(_draw_pillars)


## 물기둥은 배 위·몸 아래: 배 층(AllyShow의 Hull)이 다 붙은 뒤에 같은 z로 뒤따라 붙인다.
func _ready() -> void:
	show.add_child.call_deferred(_pil)


## 붙기 전에 장면이 먼저 사라지면 물기둥 노드를 직접 치운다 (홀로 남지 않게).
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_pil) and _pil.get_parent() == null:
		_pil.free()


func _physics_process(_delta: float) -> void:
	if show == null:
		return
	var u: float = show.u
	if _before < 0.0 and u >= 0.0 and u != INF:  # 일제 포: 화면이 짧게 눌린다
		GameTime.stop_world(get_tree(), d.hold, 0.05, 0.0, false, 0.0, &"ally_wing")
	_before = u
	if show.active() or _drawn or _warm > 0:
		queue_redraw()
		_pil.queue_redraw()


func _draw() -> void:
	if _warm > 0:  # 판 시작 몇 틀: 안 보이는 한 점으로 재질을 미리 만든다 (처음 부를 때 멈칫하지 않게)
		_warm -= 1
		var at := Rect2(global_transform.affine_inverse() * get_viewport_rect().get_center(), Vector2.ONE)
		draw_texture_rect(d.tex, at, false, Color(1, 1, 1, 0.004))
	_drawn = show.active()
	if not _drawn:
		_built = INF
		return
	var u: float = show.u
	var fade := smoothstep(d.water_leave.x, d.water_leave.y, u)
	if fade >= 1.0:
		return
	(material as ShaderMaterial).set_shader_parameter("erode", fade)
	var view: Rect2 = show.view_now()
	if not _still(u):
		_build(u, view.size)
		_built = u
	if _idx.is_empty():
		return
	draw_set_transform(view.get_center())
	var col := PackedColorArray()
	col.resize(_pts.size())
	col.fill(Color(d.tint, d.tint.a * (1.0 - fade * fade)))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _idx, _pts, col, _uvs, PackedInt32Array(), PackedFloat32Array(), d.tex.get_rid())
	draw_set_transform(Vector2.ZERO)
	show.stamps += 1


## 마지막으로 만든 획이 지금도 맞는가: 다 벌어진 뒤부터 오므라들기 전, 다 오므라든 뒤.
func _still(u: float) -> bool:
	if _built == INF or _built > u:
		return false
	var warn: float = show.ev.data.warn_time
	return (_built >= d.sail_time - warn and u <= d.close.x) or _built >= d.close.y


## 날개마다 줄을 따라가는 붓 띠 하나: 그림의 꼬리 = 화면 아래, 흰 물마루 머리 = 끝 배, 물마루는 늘 화면 가운데 쪽.
func _build(u: float, size: Vector2) -> void:
	_pts.clear()
	_uvs.clear()
	_idx.clear()
	var head := CraneWingPlan.water_head(d, u, show.ev.data.warn_time)
	if head < 0.02:
		return
	var a := CraneWingPlan.arm(d, u)
	for side: float in [-1.0, 1.0]:
		var way := PackedVector2Array()
		for k in SEGS + 1:
			var p := CraneWingPlan.arm_at(a, head * k / SEGS) * size
			way.append(Vector2(p.x * side, p.y))
		var at := _pts.size()
		for k in SEGS + 1:
			var t := (way[mini(k + 1, SEGS)] - way[maxi(k - 1, 0)]).normalized()
			var nn := Vector2(-t.y, t.x) * side * d.width * size.x * 0.5
			_pts.append_array([way[k] - nn, way[k] + nn])
			_uvs.append_array([Vector2(float(k) / SEGS, 0.0), Vector2(float(k) / SEGS, 1.0)])
			if k < SEGS:
				var o := at + k * 2
				_idx.append_array([o, o + 1, o + 2, o + 1, o + 3, o + 2])


func _draw_pillars() -> void:
	if _warm > 0 and d.pillar_tex:
		_pil.draw_texture_rect(d.pillar_tex, Rect2(_pil.global_transform.affine_inverse() * get_viewport_rect().get_center(), Vector2.ONE), false, Color(1, 1, 1, 0.004))
	if not show.active() or d.pillar_tex == null:
		return
	var cell := d.pillar_tex.get_size() / Vector2(3, 2)
	for p: Array in pillars:
		var f := CraneWingPlan.pillar_cell(d, show.u - p[1])
		if f < 0:
			continue
		var s: float = p[2]
		_pil.draw_texture_rect_region(d.pillar_tex, Rect2(p[0] - Vector2(s * 0.5, s * 0.92), Vector2(s, s)), Rect2(Vector2(f % 3, f / 3) * cell, cell))
		show.stamps += 1
