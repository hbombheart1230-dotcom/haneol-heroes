class_name StarRayFx
extends Node2D
## 성좌진 별 터짐 코드 소품 (방법 2, StarRayData): 붓 빛살 + 별 부스러기. 층 하나가 모든 별을 맡아
## 빛살은 붓 그림 한 장(stroke_art), 부스러기는 별 그림 한 장(fleck_tex)으로 모아 그린다 (그리기 2회, 별 수와 무관).
## 12-20 사용자: 늘 켬 (스위치 '성좌진 코드 빛살' 새로로 접음, 한 장 별 그림은 안 씀).

const DATA := preload("res://data/vfx/flipbook/star_rays.tres")
const EXTRAS := preload("res://data/vfx/impact_extras.tres")

static var _layer: StarRayFx

var data: StarRayData = DATA
var _rays: Array[PackedFloat32Array] = []  # [x, y, 각, 길이, 폭 몫, 나이]
var _sparks: Array[PackedFloat32Array] = []  # [x, y, vx, vy, 크기, 수명, 나이, 위상]
var _b := InkBatch.new()
var _bs := InkBatch.new()
var _pts := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var _uvs := PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
var _cols := PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])


## 별 터짐 그림: 코드 빛살·부스러기 (판정과 무관, 그림만).
static func burst(pos: Vector2, edge: float) -> void:
	var l := layer()
	if l:
		l.add(pos, edge)


## 성좌진 별 하나 맞음: ctx.impact 그대로 (별가루만, 그림 별 없음) + 코드 빛살.
static func impact(ctx: SkillContext, pos: Vector2, dir: Vector2) -> void:
	ctx.impact(pos, dir)
	var l := layer()
	if l:
		l.add(pos, DATA.impact_radius)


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


func add(pos: Vector2, r: float) -> void:
	var d := data
	var base := VfxRng.f() * TAU
	for i in d.rays:
		var a := base + TAU * i / d.rays + deg_to_rad(VfxRng.range_f(-d.angle_jitter_deg, d.angle_jitter_deg))
		var minor := lerpf(d.minor_k, 1.0, VfxRng.f())  # 길이·굵기 고르지 않게 (Codex 12-17 '바큇살처럼 고름')
		var main := i % 2 == 0 and i < d.primary * 2  # 주 빛살 (하나 걸러 고르게 돌아가며): 넓고 짧고 밝게, 나머지는 곁 조각
		var length := r * (VfxRng.range_f(d.primary_len_k.x, d.primary_len_k.y) if main else VfxRng.range_f(d.len_k.x, d.len_k.y) * minor)
		_rays.append(PackedFloat32Array([pos.x, pos.y, a, length, d.primary_width_k if main else minor * d.minor_width_k, 0.0]))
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
	var life := data.grow + data.hold + data.break_time
	for i in range(_rays.size() - 1, -1, -1):
		_rays[i][5] += delta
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
	if stroke:
		for pass_i in 2:  # 먹 그림자 → 빛살
			for r in _rays:
				_ray(r, pass_i == 0)
		_b.flush(self, stroke)
	if EXTRAS.fleck_tex:
		for s in _sparks:
			var k := s[6] / s[5]
			var tw := 0.6 + 0.4 * sin(s[7] + s[6] * data.twinkle_hz * TAU)
			var sz := s[4] * tw * (1.0 - 0.5 * k) * (minf(s[6] / 0.08, 1.0) if data.brush else 1.0)  # 사임당식: 부스러기도 튀며 자람 (뿅 뜨지 않게)
			_bs.stamp(Transform2D(s[7], Vector2(s[0], s[1])), Rect2(-sz * 0.5, -sz * 0.5, sz, sz), Color(data.spark_color, data.spark_color.a * (1.0 - k * k)))
		_bs.flush(self, EXTRAS.fleck_tex)


## 빛살 하나 (두 조각: 안쪽 가늘게 → 가운데 굵게 → 끝 뾰족): 뻗기(바깥 끝이 빠르게, 끝 살짝 넘침) → 끊기(안쪽 끝이 바깥으로 따라가며 날아감).
func _ray(r: PackedFloat32Array, ink: bool) -> void:
	var d := data
	var t := r[5]
	var g := clampf(t / maxf(d.grow * (d.ink_lead if ink and d.brush else 1.0), 0.001), 0.0, 1.0)
	var out_k := StrokeReveal.ease_out(g) if d.brush else 1.0 - pow(1.0 - g, 3.0) + 0.08 * sin(PI * g)  # 사임당식: 칠함 곡선 (먹이 앞서)
	var b := clampf((t - d.grow - d.hold) / maxf(d.break_time, 0.001), 0.0, 1.0)
	var swell := lerpf(1.0, d.brush_grow, StrokeReveal.ease_out(clampf(t / (d.grow + d.hold + d.break_time), 0.0, 1.0))) if d.brush else 1.0
	var e := 1.0 - pow(1.0 - b, 2.0)
	var o := Vector2(r[0], r[1])
	var dir := Vector2.from_angle(r[2])
	var outer := r[3] * (out_k * swell + d.drift_k * e)
	var inner := r[3] * (0.12 + 0.95 * e)  # 가운데는 처음부터 비움 (밑의 적이 보이게)
	outer = maxf(outer, inner + 1.0)
	var w := d.width_px * r[4] * (1.0 - 0.6 * e) * (d.ink_width_k if ink else 1.0) * 0.5  # 굵기는 그대로 (부풀면 금 덩어리로 보임), 커짐은 길이로
	var lit := d.primary_light * (g * g if d.brush else 1.0)  # 사임당식: 빛은 다 그어질 때 (먹 → 색 → 빛)
	var col := d.ink_color if ink else (d.ray_color.lightened(lit) if r[4] > 1.5 else d.ray_color)
	col.a *= 1.0 - b * b
	for i in 4:
		_cols[i] = col
	var side := dir.orthogonal()
	var p0 := o + dir * inner
	var pm := o + dir * lerpf(inner, outer, 0.35)
	var p1 := o + dir * outer
	_seg(p0, pm, side, w * 0.3, w, 0.0, 0.5)
	_seg(pm, p1, side, w, w * 0.08, 0.5, 1.0)


func _seg(a: Vector2, c: Vector2, side: Vector2, wa: float, wc: float, u0: float, u1: float) -> void:
	_pts[0] = a - side * wa
	_pts[1] = c - side * wc
	_pts[2] = c + side * wc
	_pts[3] = a + side * wa
	_uvs[0] = Vector2(u0, 0)
	_uvs[1] = Vector2(u1, 0)
	_uvs[2] = Vector2(u1, 1)
	_uvs[3] = Vector2(u0, 1)
	_b.tex_quad(_pts, _cols, _uvs)
