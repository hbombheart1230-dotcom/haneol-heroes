class_name StarRayFx
extends Node2D
## 성좌진 별 터짐 코드 소품 (방법 2, StarRayData): 붓 빛살 + 별 부스러기. 층 하나가 모든 별을 맡아
## 빛살은 붓 그림 한 장(stroke_art), 부스러기는 별 그림 한 장(fleck_tex)으로 모아 그린다 (그리기 2회, 별 수와 무관).
## 12-20 사용자: 늘 켬 (스위치 '성좌진 코드 빛살' 새로로 접음, 한 장 별 그림은 안 씀).

const DATA := preload("res://data/vfx/flipbook/star_rays.tres")
const EXTRAS := preload("res://data/vfx/impact_extras.tres")

static var _layer: StarRayFx

var data: StarRayData = DATA
var _rays: Array[PackedFloat32Array] = []  # [x, y, 각, 길이, 폭 몫, 나이, 빠르기]
var _sparks: Array[PackedFloat32Array] = []  # [x, y, vx, vy, 크기, 수명, 나이, 위상]
## 빛살 네모들: 먹 그림자 점·색, 빛 점·색, 그림 좌표 (둘이 같다). 그릴 때 먹 뒤에 빛을 이어 붙여 한 번에.
var _ink_p := PackedVector2Array()
var _ink_c := PackedColorArray()
var _ray_p := PackedVector2Array()
var _ray_c := PackedColorArray()
var _uv := PackedVector2Array()
var _bs := InkBatch.new()
## 빛살 하나의 그림 좌표 (두 조각: 0~0.5, 0.5~1).
static var _ray_uv := PackedVector2Array([Vector2(0, 0), Vector2(0.5, 0), Vector2(0.5, 1), Vector2(0, 1),
	Vector2(0.5, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0.5, 1)])


## 별 터짐 그림: 코드 빛살·부스러기 (판정과 무관, 그림만).
static func burst(pos: Vector2, edge: float, life: float = 0.0, rays := true) -> void:
	var l := layer()
	if l:
		l.add(pos, edge, life, rays)


## 성좌진 별 하나 맞음: ctx.impact 그대로 (별가루만, 그림 별 없음) + 코드 빛살.
static func impact(ctx: SkillContext, pos: Vector2, dir: Vector2, rays := true) -> void:
	ctx.impact(pos, dir)
	var l := layer()
	if l:
		l.add(pos, DATA.impact_radius, 0.0, rays)


static func layer() -> StarRayFx:
	if is_instance_valid(_layer) and _layer.is_inside_tree():
		return _layer
	var fb := Feedback.instance
	if fb == null or fb.decals == null or not fb.decals.is_inside_tree():
		return null
	_layer = StarRayFx.new()
	_layer.z_index = 3
	fb.decals.get_parent().add_child(_layer)
	return _layer


## life = 빛살이 사는 초 (0이면 자료 그대로). rays가 거짓이면 별 부스러기만 (완성 성좌진).
func add(pos: Vector2, r: float, life: float = 0.0, rays := true) -> void:
	var d := data
	var pace := (d.grow + d.break_time) / life if life > 0.0 else 1.0
	var base := VfxRng.f() * TAU
	for i in d.rays if rays else 0:
		var a := base + TAU * i / d.rays + deg_to_rad(VfxRng.range_f(-d.angle_jitter_deg, d.angle_jitter_deg))
		var minor := lerpf(d.minor_k, 1.0, VfxRng.f())  # 길이·굵기 고르지 않게 (Codex 12-17 '바큇살처럼 고름')
		var main := i % 2 == 0 and i < d.primary * 2  # 주 빛살 (하나 걸러 고르게 돌아가며): 넓고 짧고 밝게, 나머지는 곁 조각
		var length := r * (VfxRng.range_f(d.primary_len_k.x, d.primary_len_k.y) if main else VfxRng.range_f(d.len_k.x, d.len_k.y) * minor)
		_rays.append(PackedFloat32Array([pos.x, pos.y, a, length, d.primary_width_k if main else minor * d.minor_width_k, 0.0, pace]))
	for i in d.sparks:
		var v := Vector2.from_angle(VfxRng.f() * TAU) * VfxRng.range_f(d.spark_speed.x, d.spark_speed.y)
		_sparks.append(PackedFloat32Array([pos.x, pos.y, v.x, v.y, VfxRng.range_f(d.spark_size.x, d.spark_size.y),
			VfxRng.range_f(d.spark_life.x, d.spark_life.y), 0.0, VfxRng.f() * TAU]))
	queue_redraw()


func ray_count() -> int:
	return _rays.size()


func spark_count() -> int:
	return _sparks.size()


func _process(delta: float) -> void:
	if _rays.is_empty() and _sparks.is_empty():
		return
	step(delta)
	queue_redraw()


func step(delta: float) -> void:
	var life := data.grow + data.break_time
	for i in range(_rays.size() - 1, -1, -1):
		_rays[i][5] += delta * _rays[i][6]
		if _rays[i][5] >= life:
			_rays.remove_at(i)
	var damp := exp(-data.spark_damping * delta)
	for i in range(_sparks.size() - 1, -1, -1):
		var s := _sparks[i]
		s[6] += delta
		if s[6] >= s[5]:
			_sparks.remove_at(i)
			continue
		s[0] += s[2] * delta
		s[1] += s[3] * delta
		s[2] *= damp
		s[3] *= damp
		_sparks[i] = s


func _draw() -> void:
	var feel := Feedback.instance.feel if Feedback.instance else null
	var stroke: Texture2D = feel.stroke_art if feel else null
	if stroke and not _rays.is_empty():
		_ink_p.clear()
		_ink_c.clear()
		_ray_p.clear()
		_ray_c.clear()
		_uv.clear()
		for r in _rays:
			_ray(r)
		_ink_p.append_array(_ray_p)  # 먹 그림자 → 빛살
		_ink_c.append_array(_ray_c)
		_uv.append_array(_uv.duplicate())
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), InkBatch.quad_run(_ink_p.size() / 4), _ink_p, _ink_c, _uv,
			PackedInt32Array(), PackedFloat32Array(), stroke.get_rid())
	if EXTRAS.fleck_tex:
		for s in _sparks:
			var k := s[6] / s[5]
			var tw := 0.6 + 0.4 * sin(s[7] + s[6] * data.twinkle_hz * TAU)
			var sz := s[4] * tw * (1.0 - 0.5 * k)
			_bs.stamp(Transform2D(s[7], Vector2(s[0], s[1])), Rect2(-sz * 0.5, -sz * 0.5, sz, sz), Color(data.spark_color, data.spark_color.a * (1.0 - k * k)))
		_bs.flush(self, EXTRAS.fleck_tex)


## 빛살 하나 (두 조각: 안쪽 가늘게 → 가운데 굵게 → 끝 뾰족): 뻗기(바깥 끝이 빠르게, 끝 살짝 넘침) → 끊기(안쪽 끝이 바깥으로 따라가며 날아감).
## 먹 그림자와 빛은 굵기·색만 달라 자리는 한 번만 셈한다 (12-23).
func _ray(r: PackedFloat32Array) -> void:
	var d := data
	var t := r[5]
	var g := clampf(t / maxf(d.grow, 0.001), 0.0, 1.0)
	var out_k := 1.0 - pow(1.0 - g, 3.0) + 0.08 * sin(PI * g)
	var b := clampf((t - d.grow) / maxf(d.break_time, 0.001), 0.0, 1.0)
	var e := 1.0 - pow(1.0 - b, 2.0)
	var o := Vector2(r[0], r[1])
	var dir := Vector2.from_angle(r[2])
	var inner := r[3] * (0.12 + 0.95 * e)  # 가운데는 처음부터 비움 (밑의 적이 보이게)
	var outer := maxf(r[3] * (out_k + d.drift_k * e), inner + 1.0)
	var side := dir.orthogonal() * d.width_px * r[4] * (1.0 - 0.6 * e) * 0.5
	var fade := 1.0 - b * b
	var p0 := o + dir * inner
	var pm := o + dir * lerpf(inner, outer, 0.35)
	var p1 := o + dir * outer
	var ray := d.ray_color.lightened(d.primary_light) if r[4] > 1.5 else d.ray_color
	_segs(_ink_p, p0, pm, p1, side * d.ink_width_k)
	_fill(_ink_c, Color(d.ink_color, d.ink_color.a * fade))
	_segs(_ray_p, p0, pm, p1, side)
	_fill(_ray_c, Color(ray, ray.a * fade))
	_uv.append_array(_ray_uv)


## 두 조각의 네 점씩 (굵기 몫 0.3 → 1 → 0.08).
static func _segs(into: PackedVector2Array, p0: Vector2, pm: Vector2, p1: Vector2, side: Vector2) -> void:
	var s0 := side * 0.3
	var s1 := side * 0.08
	into.append(p0 - s0)
	into.append(pm - side)
	into.append(pm + side)
	into.append(p0 + s0)
	into.append(pm - side)
	into.append(p1 - s1)
	into.append(p1 + s1)
	into.append(pm + side)


static func _fill(into: PackedColorArray, c: Color) -> void:
	for i in 8:
		into.append(c)
