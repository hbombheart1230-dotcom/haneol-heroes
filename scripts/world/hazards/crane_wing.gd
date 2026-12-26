class_name CraneWing
extends Node2D
## 학익진 날개 그리기 (33): 두 날개의 팔과 깃을 삼각형 묶음 하나로 (그리기 1). 적·영웅 몸 아래 바닥 층, 배는 그 위 (AllyShow의 몸 층).
## 판정과 무관 — AllyShow의 시간 u와 화면을 읽기만 한다 (느슨한 타입: 순환 참조를 만들지 않게).

const FEATHER_SEGS := 9
const ARM_SEGS := 16
const SHADER := preload("res://shaders/ink_stroke.gdshader")

var show: Node2D
var d: CraneWingData
var _pts := PackedVector2Array()
var _uvs := PackedVector2Array()
var _idx := PackedInt32Array()
var _alpha := PackedFloat32Array()
var _built := INF  ## 묶음을 만든 때 (활짝 편 동안은 다시 만들지 않는다)
var _warm := 3
var _drawn := false


func _init(owner_show: Node2D, data: CraneWingData) -> void:
	show = owner_show
	d = data
	name = "CraneWing"
	z_as_relative = false
	z_index = 0
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("noise_tex", InkNoise.texture())
	m.set_shader_parameter("jitter", 0.0)  # 그어짐은 깃이 자라며 보인다: 셰이더는 끝에 갈라지는 몫만
	m.set_shader_parameter("front_ink", 0.0)
	material = m


func _physics_process(_delta: float) -> void:
	if show == null:
		return
	var on: bool = show.active()
	if on or _drawn or _warm > 0:
		queue_redraw()


func _draw() -> void:
	if _warm > 0:  # 판 시작 몇 틀: 안 보이는 한 점으로 재질을 미리 만든다 (처음 부를 때 멈칫하지 않게)
		_warm -= 1
		draw_texture_rect(d.tex, Rect2(global_transform.affine_inverse() * get_viewport_rect().get_center(), Vector2.ONE), false, Color(1, 1, 1, 0.004))
	_drawn = show.active()
	if not _drawn:
		_built = INF
		return
	var u: float = show.u
	var fade := CraneWingPlan.gone(d, u)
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
	for i in col.size():
		col[i] = Color(d.tint, d.tint.a * (1.0 - fade * fade) * _alpha[i])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _idx, _pts, col, _uvs, PackedInt32Array(), PackedFloat32Array(), d.tex.get_rid())
	draw_set_transform(Vector2.ZERO)
	show.stamps += 1


## 마지막으로 만든 묶음이 지금도 맞는가: 다 펴진 뒤부터 오므라들기 전, 다 오므라든 뒤.
func _still(u: float) -> bool:
	if _built == INF or _built > u:
		return false
	var warn: float = show.ev.data.warn_time
	var open := -warn + maxf(d.open_time, d.feather_delay + d.feather_step * d.feathers + d.feather_time)
	return (_built >= open and u <= d.close.x) or _built >= d.close.y


func _build(u: float, size: Vector2) -> void:
	_pts.clear()
	_uvs.clear()
	_idx.clear()
	_alpha.clear()
	var warn: float = show.ev.data.warn_time
	var a := CraneWingPlan.arm(d, u, warn)
	var g := CraneWingPlan.pose(d, u, warn).x
	for side: float in [-1.0, 1.0]:
		for i in range(d.feathers - 1, -1, -1):  # 끝 깃부터: 아래 깃이 위 깃의 뿌리를 덮는다
			var gi := CraneWingPlan.grown(d, i, u, warn)
			if gi > 0.02:
				var k := float(i) / maxi(d.feathers - 1, 1)
				_strip(CraneWingPlan.feather(d, i, side, u, warn, size, FEATHER_SEGS), lerpf(d.width.x, d.width.y, k) * size.x * (0.4 + 0.6 * gi), side, d.feather_uv, 0.0, d.root_fade)
		var way := PackedVector2Array()
		for j in ARM_SEGS + 1:
			var p := CraneWingPlan.arm_at(a, float(j) / ARM_SEGS * minf(g * 1.1, 1.0)) * size
			way.append(Vector2(p.x * side, p.y))
		_strip(way, d.arm_width * size.x, side, d.arm_uv, d.arm_taper)


## 길을 따라가는 붓 띠: 그림 위쪽(흰 물마루)이 늘 화면 가운데 쪽. taper = 끝에서 이 몫만큼 가늘어지고, root = 뿌리에서 이 몫만큼 옅게 시작한다.
func _strip(way: PackedVector2Array, w: float, side: float, uv: Vector2, taper: float = 0.0, root: float = 0.0) -> void:
	var n := way.size() - 1
	var at := _pts.size()
	for k in n + 1:
		var t := (way[mini(k + 1, n)] - way[maxi(k - 1, 0)]).normalized()
		var nn := Vector2(-t.y, t.x) * side * w * 0.5 * (1.0 if taper <= 0.0 else minf(1.0, (1.0 - float(k) / n) / taper))
		var x := lerpf(uv.x, uv.y, float(k) / n)
		_pts.append(way[k] - nn)
		_pts.append(way[k] + nn)
		var alpha := 1.0 if root <= 0.0 else smoothstep(0.0, 1.0, float(k) / n / root)
		_alpha.append_array([alpha, alpha])
		_uvs.append(Vector2(x, 0.0))
		_uvs.append(Vector2(x, 1.0))
		if k < n:
			var o := at + k * 2
			_idx.append_array([o, o + 1, o + 2, o + 1, o + 3, o + 2])
