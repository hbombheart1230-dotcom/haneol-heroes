class_name QuakeEarthFx
extends Node2D
## 뇌진격 '지진' 한 번 (EarthCrackData): 가운데 쾅 자국 + 사방 갈라짐이 draw초 동안 밖으로 그어지고 → 머묾 → 마름(ink_stroke).
## 노드 하나 = 그림 둘 (자국 한 장 + 갈라짐 띠들, 같은 그림이라 한 묶음) → 그리기 호출 2. 적 밑 바닥 층 (SkillArtLayer).

var data: EarthCrackData
var reach := 180.0
var stage := 0
var _paths: Array = []  # [{pts: PackedVector2Array, w: float, at: float}] at = 그어지기 시작 몫 (곁가지는 늦게)
var _t := 0.0


static func spawn(ctx: SkillContext, d: EarthCrackData, center: Vector2, p_reach: float, level: int) -> QuakeEarthFx:
	if d == null or d.crack_tex == null or ctx == null or ctx.player == null or not ctx.player.is_inside_tree():
		return null
	var fx := QuakeEarthFx.new()
	fx.data = d
	fx.reach = p_reach
	fx.stage = GrowthStep.stage(level)
	fx._paths = plan(d, fx.stage, p_reach, VfxRng.i())  # 그림 전용 난수 줄 (전역 줄을 건드리면 시뮬 결정성이 깨짐, test_vfx_rng)
	var f := Feedback.instance
	fx.z_as_relative = false
	fx.z_index = f.feel.skill_art_z if f and f.feel else 0
	ctx.add_to_world(fx, center)
	StrokeReveal.attach(fx, Vector2.RIGHT, 0.35)  # 마름: 갈래 끝(가는 곳)부터
	return fx


## 갈래 길 (순수, 시험용): 단계의 갈래 수만큼 사방으로 고르지 않게, 마디마다 꺾이고 일부는 곁가지.
static func plan(d: EarthCrackData, p_stage: int, p_reach: float, seed: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var n := d.branches_by_stage[clampi(p_stage, 0, d.branches_by_stage.size() - 1)]
	var len_k := d.len_by_stage[clampi(p_stage, 0, d.len_by_stage.size() - 1)]
	var out: Array = []
	var a0 := rng.randf() * TAU
	for i in n:
		var a := a0 + TAU * (i + rng.randf_range(-d.spread_jitter, d.spread_jitter)) / n
		var start := d.slam_k * 0.5 * p_reach * d.start_k
		var length := p_reach * len_k * (1.0 + rng.randf_range(-d.len_jitter, d.len_jitter)) - start
		var pts := _jag(rng, Vector2.from_angle(a) * start, a, length, d.joints, d.bend_deg)
		out.append({"pts": pts, "w": d.width_px, "at": 0.0})
		if rng.randf() < d.fork_share and pts.size() > 3:
			var j := rng.randi_range(1, pts.size() - 3)
			var fa := a + deg_to_rad(rng.randf_range(28.0, 50.0)) * (1.0 if rng.randf() < 0.5 else -1.0)
			out.append({"pts": _jag(rng, pts[j], fa, length * d.fork_len, maxi(d.joints / 2, 2), d.bend_deg),
				"w": d.width_px * d.fork_width, "at": float(j) / (pts.size() - 1)})
	return out


static func _jag(rng: RandomNumberGenerator, from: Vector2, a: float, length: float, n: int, bend: float) -> PackedVector2Array:
	var pts := PackedVector2Array([from])
	var p := from
	for k in n:
		var aa := a + deg_to_rad(rng.randf_range(-bend, bend))
		p += Vector2.from_angle(aa) * length / n
		pts.append(p)
	return pts


func life() -> float:
	return data.draw + data.hold + data.dry


func _process(delta: float) -> void:
	_t += delta
	var m := material as ShaderMaterial
	if m:
		m.set_shader_parameter("reveal", 1.0)
		m.set_shader_parameter("erode", clampf((_t - data.draw - data.hold) / maxf(data.dry, 0.001), 0.0, 1.0))
	if _t >= life():
		queue_free()
	queue_redraw()


func _draw() -> void:
	var g := clampf(_t / data.draw, 0.0, 1.0)  # 그어진 몫 (밖으로)
	if data.slam_tex:
		var pop := lerpf(data.slam_pop, 1.0, clampf(_t / 0.06, 0.0, 1.0))
		var s := reach * data.slam_k * pop
		draw_texture_rect(data.slam_tex, Rect2(-Vector2.ONE * s * 0.5, Vector2.ONE * s), false, data.tint)
	for p in _paths:
		var k := clampf((g - float(p["at"])) / maxf(1.0 - float(p["at"]), 0.001), 0.0, 1.0)
		if k > 0.0:
			_strip(p["pts"], float(p["w"]), k)


## 꺾인 길을 따라 갈라짐 그림 띠 (UV x = 밑동 0 → 끝 1), k까지만.
func _strip(pts: PackedVector2Array, w: float, k: float) -> void:
	var segs := pts.size() - 1
	var shown := k * segs
	var vs := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for i in segs + 1:
		var f := minf(float(i), shown)
		var at := _at(pts, f)
		var tan := (_at(pts, minf(f + 0.05, segs)) - _at(pts, maxf(f - 0.05, 0.0))).normalized()
		var n := Vector2(-tan.y, tan.x) * w * 0.5
		vs.append_array([at - n, at + n])
		var u := f / segs
		uvs.append_array([Vector2(u, 0.0), Vector2(u, 1.0)])
		cols.append_array([data.tint, data.tint])
		if i > 0:
			var q := i * 2
			idx.append_array([q - 2, q - 1, q, q - 1, q + 1, q])
		if float(i) >= shown:
			break
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, vs, cols, uvs, PackedInt32Array(),
		PackedFloat32Array(), data.crack_tex.get_rid())


static func _at(pts: PackedVector2Array, f: float) -> Vector2:
	var i := clampi(int(floor(f)), 0, pts.size() - 2)
	return pts[i].lerp(pts[i + 1], f - i)
