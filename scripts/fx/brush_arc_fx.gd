class_name BrushArcFx
extends Node2D
## 부채를 따라 붓획 하나가 그어진다 (사임당 틀 해룡참, 12-18): 꼬리 자리는 그대로, 붓끝이 draw초 동안 부채 끝까지 가며
## 획 그림이 칠해지고(그림 가로 = 지나온 길), 머묾 뒤 ink_stroke 셰이더로 마른다. 판정 시각과 같은 붓끝 (InkDragonFx.pass_time과 같은 쪽).

const SEGS := 24

var data: BrushStrokeData
var dir := Vector2.RIGHT
var reach := 200.0
var half := 0.7
var side := 1.0
var draw_t := 0.15
var size_k := 1.0
## 곧은 획 (사임당식 전체판 12-18: 파도격 물길·울돌목 물줄기·칼바람 끝 해일): 자리 center → center + dir × reach.
var line := false
## 굵기 배율 (잔 칼 등 가는 획).
var width_k := 1.0
## 0 이상이면 _hold() 대신 (소용돌이처럼 남는 동안).
var hold := -1.0
var _t := 0.0


static func spawn(ctx: SkillContext, d: BrushStrokeData, center: Vector2, p_dir: Vector2, p_reach: float, deg: float,
		draw_time: float, level: int = 0, p_hold: float = -1.0) -> BrushArcFx:
	if d == null or d.body_tex == null or ctx == null or ctx.player == null or not ctx.player.is_inside_tree():
		return null
	var fx := BrushArcFx.new()
	fx.data = d
	fx.dir = p_dir.normalized()
	fx.reach = p_reach
	fx.half = deg_to_rad(deg) * 0.5
	fx.side = InkDragonFx.sweep_side(fx.dir, fx.half)
	fx.draw_t = maxf(draw_time, 0.01)
	fx.size_k = GrowthStep.k(d.size_by_stage, level)
	fx.hold = p_hold
	fx.z_index = 5
	ctx.add_to_world(fx, center)
	StrokeReveal.attach(fx, Vector2.RIGHT, 0.5)  # 마름: 꼬리 먼저
	return fx


## 곧은 획 a → b (draw초에 그어짐).
static func spawn_line(ctx: SkillContext, d: BrushStrokeData, a: Vector2, b: Vector2, draw_time: float, level: int = 0,
		p_hold: float = -1.0, p_width_k: float = 1.0) -> BrushArcFx:
	var fx := spawn(ctx, d, a, b - a, a.distance_to(b), 0.0, draw_time, level, p_hold)
	if fx:
		fx.line = true
		fx.side = 1.0
		fx.width_k = p_width_k
	return fx


func life() -> float:
	return draw_t + _hold() + data.dry


func _hold() -> float:
	return hold if hold >= 0.0 else data.hold


## 시간 굵기 배율 (사임당 방식 시제품): 그어지기 시작 swell.x → 판정 순간 1 → 머묾·마름 동안 swell.y로 (칼이 빠지며 가늘어짐).
func volume() -> float:
	var pk := draw_t * data.peak_at
	if _t <= pk:
		return lerpf(data.swell.x, 1.0, smoothstep(0.0, maxf(pk, 0.001), _t))
	return lerpf(1.0, data.swell.y, clampf((_t - pk) / maxf(life() - pk, 0.001), 0.0, 1.0))


## 판정 순간에 가까운 정도 (0~1).
func peak_closeness() -> float:
	var pk := draw_t * data.peak_at
	return 1.0 - clampf(absf(_t - pk) / maxf(draw_t, 0.001), 0.0, 1.0)


## 길이를 따른 굵기 (q: 길 위 0 붓 대는 곳 → 1 칼이 빠지는 끝): 붓 대기에서 차오르고 끝으로 가늘어짐. 끔이면 1.
func profile(q: float) -> float:
	if data.taper_in <= 0.0 and data.taper_out <= 0.0:
		return 1.0
	var a := smoothstep(0.0, maxf(data.taper_in, 0.001), q) if data.taper_in > 0.0 else 1.0
	var b := lerpf(data.tail_min, 1.0, smoothstep(0.0, maxf(data.taper_out, 0.001), 1.0 - q)) if data.taper_out > 0.0 else 1.0
	return maxf(a * b, 0.05)


## 붓끝이 간 비율 (0~1).
func tip() -> float:
	var k := clampf(_t / draw_t, 0.0, 1.0)
	return StrokeReveal.progress(_t, draw_t) if data.taper_out > 0.0 else k  # 칼질 획: 사임당 칠함 곡선 (빨리 긋고 끝에서 느려짐)


## 길 위 p(0~1)의 자리 (center 기준).
func point(p: float) -> Vector2:
	if line:
		return dir * reach * p  # 곧은 획은 판정 길 그대로 (흔들림 없음, Codex 12-18)
	var r := reach * data.radius_k + data.wobble_px * sin(p * TAU * 1.2)
	return Vector2.from_angle(dir.angle() + side * lerpf(-half, half, p)) * r


func _process(delta: float) -> void:
	_t += delta
	var m := material as ShaderMaterial
	if m:
		m.set_shader_parameter("reveal", 1.0)
		m.set_shader_parameter("erode", clampf((_t - draw_t - _hold()) / maxf(data.dry, 0.001), 0.0, 1.0))
	if _t >= life():
		queue_free()
	queue_redraw()


func _draw() -> void:
	var h := tip()
	if h <= 0.001:
		return
	var col := data.tint
	var vol := volume()
	col.a *= lerpf(1.0 - data.ink_peak, 1.0, peak_closeness())
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for i in SEGS + 1:
		var q := h * i / SEGS
		var at := point(q)
		var tan := (point(q + 0.01) - point(q - 0.01)).normalized()
		var n := Vector2(-tan.y, tan.x) * side
		var w := data.width_px * size_k * width_k * vol * profile(q)
		pts.append(at - n * w * 0.5)
		pts.append(at + n * w * 0.5)
		uvs.append(Vector2(q, 0.0))
		uvs.append(Vector2(q, 1.0))
		cols.append(col)
		cols.append(col)
		if i > 0:
			var k := i * 2
			idx.append_array([k - 2, k - 1, k, k - 1, k + 1, k])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs, PackedInt32Array(),
		PackedFloat32Array(), data.body_tex.get_rid())
	if data.head_tex and _t <= draw_t + _hold() * 0.5:  # 머리는 그어지는 동안만 (끝나면 획만 남아 마름)
		var at := point(h)
		var tan := (point(h + 0.01) - point(h - 0.01)).normalized()
		draw_set_transform(at, tan.angle(), Vector2(1.0, side))
		var s := data.head_size * size_k
		draw_texture_rect(data.head_tex, Rect2(Vector2(-s.x * data.head_neck, -s.y * 0.5), s), false, col)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
