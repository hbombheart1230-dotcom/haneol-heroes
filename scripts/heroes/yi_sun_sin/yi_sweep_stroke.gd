class_name YiSweepStroke
extends Node2D
## 순신 칼바람 막타 '훑기' (12-21 사용자 '부채꼴로 한 번 훑는 건 어때? 찌르면서 베기 느낌으로 생기면서 부채꼴로 그리고, 사라질 때도 스윽 빠지고').
## 막타 한 획 그림(BladeStormLook.final_stroke_tex)을 그대로 쓰고 움직임만:
## ① 찌르기 sweep_in초: 부채 한쪽 끝 방향으로 좁게 쭉 뻗으며 생김 → ② 베기 sweep_time초: 영웅 중심으로 부채를 한 번 훑음 (막타 판정 순간 = 훑기 가운데),
## 훑은 자리엔 옅은 붓 자국 (그림 가운데 줄의 명도를 부채꼴에) → ③ 빠짐 sweep_out초: 지나온 길을 따라 꼬리(처음 쪽)부터 줄며 사라짐.
## 그림만 (판정·피해·시각은 BladeStormSkill 그대로). 그리기 호출 2 (자국 부채꼴 한 장 + 칼 한 장).

const TRAIL_STEPS := 24

var tex: Texture2D
var center := Vector2.ZERO
var dir := Vector2.RIGHT
var half := 1.0
var r0 := 24.0
var r1 := 300.0
var w := 120.0
var bright := 1.0
var t_in := 0.08
var t_sweep := 0.14
var t_out := 0.25
var t_hold := 0.0  ## 다 벤 뒤 그대로 머무는 초 (칼바람 막타, 37)
var trail_a := 0.3
var trail_from := 0.15
## 자국 바깥 반경 (칼끝 r1 × 이 배): 칼끝까지 그리면 세로 화면(330px 폭)에선 자국이 거의 화면 밖이었다 (12-21 촬영).
var trail_to := 0.7
var t := 0.0
var side := 1.0  ## -1 = 반대로 훑기 (거듭 훑기)


## 막타 판정까지 hit_in초 남았을 때 부름: 훑기 가운데가 판정 순간이 되게 그만큼 늦춰 띄운다. 반환: 띄울 노드 (시험).
static func spawn(ctx: SkillContext, l: BladeStormLook, s: BladeStormSkill, p_center: Vector2, p_dir: Vector2, hit_in: float) -> YiSweepStroke:
	if ctx == null or ctx.fx == null or l == null or l.final_stroke_tex == null:
		return null
	var n := YiSweepStroke.new()
	n.tex = l.final_stroke_tex
	n.center = p_center
	n.dir = p_dir.normalized() if p_dir.length_squared() > 0.0001 else Vector2.RIGHT
	n.half = deg_to_rad(l.sweep_deg if l.sweep_deg > 0.0 else s.cone_deg) * 0.5
	n.r1 = s.radius * l.final_stroke_len_k
	var k0 := l.final_w_by_stage[0] if l.final_w_by_stage.size() > 0 else 1.0
	n.w = l.final_stroke_w * GrowthStep.k(l.final_w_by_stage, s.vfx_level) / maxf(k0, 0.01)
	n.bright = l.final_stroke_bright
	n.t_in = l.sweep_in
	n.t_sweep = l.sweep_time
	n.t_out = l.sweep_out
	n.trail_a = l.sweep_trail_a
	var delay := hit_in - (n.t_in + n.t_sweep * 0.5)
	var fx := ctx.fx
	if delay <= 0.0 or ctx.player == null or not is_instance_valid(ctx.player):
		fx.add_child(n)
	else:
		var d := TickDelay.after(ctx.player, delay, func() -> void: _start_in(fx, n, ctx))
		if d == null:
			n.free()
			return null
		n.visible = false  # 기다리는 동안은 타이머의 자식: 판이 사라지면 함께 치워진다
		n.process_mode = Node.PROCESS_MODE_DISABLED
		d.add_child(n)
	return n


static func _start_in(fx: Variant, n: YiSweepStroke, ctx: SkillContext) -> void:
	if not is_instance_valid(fx) or not is_instance_valid(n) or ctx.stopped:
		return
	n.get_parent().remove_child(n)
	n.visible = true
	n.process_mode = Node.PROCESS_MODE_INHERIT
	(fx as Node).add_child(n)


func _process(delta: float) -> void:
	t += delta
	if t >= t_in + t_sweep + t_hold + t_out:
		queue_free()
		return
	queue_redraw()


## 지금 칼 각도(부채 가운데 기준 rad), 꼬리 각도, 칼 길이·굵기·진하기 배율.
func pose(at: float) -> Dictionary:
	var start := -half
	if at < t_in:
		var k := 1.0 - pow(1.0 - clampf(at / maxf(t_in, 0.001), 0.0, 1.0), 2.0)
		return {"ang": start, "tail": start, "len": lerpf(0.2, 1.0, k), "w": lerpf(0.4, 1.0, k), "a": 1.0}
	if at < t_in + t_sweep:
		var u := (at - t_in) / maxf(t_sweep, 0.001)
		var e := u * u * (3.0 - 2.0 * u)  # 가운데가 가장 빠름 = 판정 순간
		return {"ang": lerpf(start, half, e), "tail": start, "len": 1.0, "w": 1.0, "a": 1.0}
	var v := clampf((at - t_in - t_sweep - t_hold) / maxf(t_out, 0.001), 0.0, 1.0)
	if t_hold > 0.0:  # 칼바람 막타: 길이·굵기는 그대로, 영웅 쪽 뿌리부터 끝으로 마른다 (dry). 훑은 자국은 예전 빠르기로 걷힌다.
		var tv := clampf((at - t_in - t_sweep) / 0.25, 0.0, 1.0)
		return {"ang": half, "tail": lerpf(start, half, tv * tv * (3.0 - 2.0 * tv)), "len": 1.0, "w": lerpf(1.0, 0.7, v), "a": 1.0 - tv * tv, "dry": v}
	return {"ang": half, "tail": lerpf(start, half, v * v * (3.0 - 2.0 * v)), "len": lerpf(1.0, 0.55, v), "w": lerpf(1.0, 0.3, v),
		"a": 1.0 - v * v}


func _draw() -> void:
	if tex == null:
		return
	var p := pose(t)
	var base := dir.angle()
	_trail(base + side * float(p["tail"]), base + side * float(p["ang"]), float(p["a"]))
	var a := base + side * float(p["ang"])
	var len := (r1 - r0) * float(p["len"])
	var bw := w * float(p["w"])
	draw_set_transform(center, a, Vector2.ONE)
	if p.has("dry"):
		_blade(len, bw, float(p["dry"]))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	draw_texture_rect(tex, Rect2(r0, -bw * 0.5, len, bw), false, Color(bright, bright, bright, float(p["a"])))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


const DRY_SOFT := 0.3  ## 마르는 앞머리의 폭 (획 길이의 몫)
const HAIRS := 6  ## 결 가닥마다 조금 다른 길이로 끊긴다


## 뿌리(영웅 쪽)부터 끝으로 결대로 마르는 칼 한 장. 다른 때와 같은 그림·같은 자리, 그리기 한 번.
func _blade(len: float, bw: float, v: float) -> void:
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for i in TRAIL_STEPS + 1:
		var u := float(i) / TRAIL_STEPS
		for j in HAIRS + 1:
			var w1 := float(j) / HAIRS
			var from := v * (1.0 + DRY_SOFT + 0.15) - 0.15 * fposmod(sin(float(j) * 12.9898) * 43758.5453, 1.0) - DRY_SOFT
			pts.append(Vector2(r0 + len * u, (w1 - 0.5) * bw))
			uvs.append(Vector2(u, w1))
			cols.append(Color(bright, bright, bright, 1.0 if v <= 0.0 else smoothstep(from, from + DRY_SOFT, u)))
			if i > 0 and j > 0:
				var o := i * (HAIRS + 1) + j
				idx.append_array([o - HAIRS - 2, o - HAIRS - 1, o - 1, o - HAIRS - 1, o, o - 1])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())


## 훑은 자리 붓 자국: 꼬리 각 → 칼 각 부채꼴 (반경 r1×trail_from ~ r1×trail_to), 그림 가운데 줄(u 0.2 → 0.6) 명도를 반경 방향으로, 꼬리 쪽이 옅다.
func _trail(a0: float, a1: float, fade: float) -> void:
	if absf(a1 - a0) < 0.02 or trail_a <= 0.0:
		return
	var ri := maxf(r1 * trail_from, r0)
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in TRAIL_STEPS + 1:  # 각마다 바깥·안쪽 한 쌍 (통짜 다각형은 삼각형이 어긋나 각진 면이 보였다, 37)
		var k := float(i) / TRAIL_STEPS
		var way := Vector2.from_angle(lerpf(a0, a1, k))
		pts.append(center + way * r1 * trail_to)
		pts.append(center + way * ri)
		uvs.append(Vector2(0.6, 0.5))  # 그림 가운데 줄: 끝(0.6 너머)은 비어 있어 0.6까지만
		uvs.append(Vector2(0.2, 0.5))
		cols.append(Color(bright, bright, bright, trail_a * fade * k))
		cols.append(cols[cols.size() - 1])
		if i > 0:
			var o := i * 2
			idx.append_array([o - 2, o - 1, o, o - 1, o + 1, o])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())
