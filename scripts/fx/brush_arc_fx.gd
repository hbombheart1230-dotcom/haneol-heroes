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
## 비틀린 물살 (곧은 획만, 울돌목 물줄기 12-18 '휘감아 도는 물살'): 판정 길 양옆으로 twist_px만큼 twist_turns번 감긴다.
## 몸 쪽은 env_start배로 좁게 모여 시작. depth > 0이면 감겨 뒤로 간 쪽이 가늘고 옅다 (꼰 밧줄처럼 앞뒤가 읽힘).
var twist_px := 0.0
var twist_turns := 1.0
var twist_phase := 0.0
var depth := 0.0
const ENV_START := 0.35
## 사임당식 (YiSwingStroke.brush_node): 굵기 부풂·더 머묾 (InkDragonFx와 같은 뜻).
var swell_to := 1.0
var swell_in := 0.0
var linger := 0.0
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


## 비틀린 물살 한 가닥 a → b: 판정 길을 축으로 amp px 폭, turns번 감김, phase로 가닥끼리 엇갈림.
static func spawn_twist(ctx: SkillContext, d: BrushStrokeData, a: Vector2, b: Vector2, draw_time: float, level: int,
		p_hold: float, p_width_k: float, amp: float, turns: float, phase: float, p_depth: float) -> BrushArcFx:
	var fx := spawn_line(ctx, d, a, b, draw_time, level, p_hold, p_width_k)
	if fx:
		fx.twist_px = amp
		fx.twist_turns = turns
		fx.twist_phase = phase
		fx.depth = p_depth
	return fx


## 감김 각 (p 자리).
func _twist_a(p: float) -> float:
	return p * TAU * twist_turns + twist_phase


## 감긴 가닥이 앞(1)인지 뒤(0)인지.
func front(p: float) -> float:
	return 0.5 + 0.5 * cos(_twist_a(p))


func life() -> float:
	return draw_t + _hold() + linger + data.dry


func _hold() -> float:
	return hold if hold >= 0.0 else data.hold


## 붓끝이 간 비율 (0~1).
func tip() -> float:
	return clampf(_t / draw_t, 0.0, 1.0)


## 길 위 p(0~1)의 자리 (center 기준).
func point(p: float) -> Vector2:
	if line:
		var at := dir * reach * p  # 곧은 획은 판정 길 그대로 (흔들림 없음, Codex 12-18)
		if twist_px > 0.0:
			at += dir.orthogonal() * twist_px * lerpf(ENV_START, 1.0, smoothstep(0.0, 0.35, p)) * sin(_twist_a(p))
		return at
	var r := reach * data.radius_k + data.wobble_px * sin(p * TAU * 1.2)
	return Vector2.from_angle(dir.angle() + side * lerpf(-half, half, p)) * r


func _process(delta: float) -> void:
	_t += delta
	var m := material as ShaderMaterial
	if m:
		m.set_shader_parameter("reveal", 1.0)
		m.set_shader_parameter("erode", clampf((_t - draw_t - _hold() - linger) / maxf(data.dry, 0.001), 0.0, 1.0))
	if _t >= life():
		queue_free()
	queue_redraw()


func _draw() -> void:
	var h := tip()
	if h <= 0.001:
		return
	var col := data.tint
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for i in SEGS + 1:
		var q := h * i / SEGS
		var at := point(q)
		var tan := (point(q + 0.01) - point(q - 0.01)).normalized()
		var n := Vector2(-tan.y, tan.x) * side
		var fr := front(q) if depth > 0.0 else 1.0
		var w := data.width_px * size_k * width_k * YiSwingStroke.swell(_t, swell_in, swell_to) * lerpf(1.0 - depth * 0.5, 1.0, fr)
		var c := Color(col, col.a * lerpf(1.0 - depth * 0.6, 1.0, fr))
		pts.append(at - n * w * 0.5)
		pts.append(at + n * w * 0.5)
		uvs.append(Vector2(q, 0.0))
		uvs.append(Vector2(q, 1.0))
		cols.append(c)
		cols.append(c)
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
