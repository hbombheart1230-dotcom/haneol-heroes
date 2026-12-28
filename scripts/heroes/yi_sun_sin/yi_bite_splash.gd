class_name YiBiteSplash
extends Node2D
## 해룡참이 무는 순간 땅의 반응 (33, 사용자 12-28 "사임당 낙뢰식 들어가 있어?"): 무는 자리에서 물마루 한 줄이 앞으로 솟아 밀려가다 부서지고, 바닥에 젖은 붓 자국이 WET초쯤 남아 마른다.
## 그림은 용이 쓰던 파도 붓 그대로 (물마루 = 용 몸 그림의 흰 물결 가장자리, 젖은 자국 = 파도격 붓결), 그리기 최대 4 (젖은 줄 셋 + 물마루). 다 채운 해룡참과 변형만. 피해 없음. 바닥 위·사람 밑 (SkillArtLayer).

const CREST := preload("res://assets/vfx/yi/haeryong_body_ink.png")
const STROKE := preload("res://assets/vfx/yi/brush_stroke_body.png")
const SEGS := 16
const FLAT := 0.6  ## 바닥은 눕혀 보인다 (세로 몫)
const RISE := 0.07  ## 솟는 시간(초)
const RUN := 0.3  ## 밀려가는 시간(초)
const BREAK_FROM := 0.12  ## 부서지기 시작하는 때(초). 두 끝부터 끊긴다
const WET := 0.4  ## 젖은 자국이 마르는 시간(초)
const WET_FROM := 0.16
const NEAR := 22.0  ## 물마루가 솟는 자리와 밀려가 멎는 자리 (무는 자리에서 px)
const FAR := 104.0
const TALL := 46.0
const SPREAD := 0.95  ## 물마루가 앞으로 벌어지는 반각(라디안): 고리가 아니라 앞 한 줄
const SMEARS := 3

var _way: float = 0.0
var _k: float = 1.0
var _bump := PackedFloat32Array()  ## 물마루 마디마다 앞뒤로 들쭉날쭉한 몫
var _lean := PackedFloat32Array()  ## 젖은 줄마다 비낀 정도
var _t: float = 0.0


## 한 줄이라도 다 채웠거나 완성·변형인가. 무는 용은 큰 물기에서만 (HaeryongForms).
static func wanted(s: HaeryongSkill) -> bool:
	if s.bite_reach > 0.0:
		return false
	return YiDragonBraid.together(s) or (SkillRows.packed(s.vfx_level) and maxi(SkillRows.wide_of(s.vfx_level), SkillRows.many_of(s.vfx_level)) >= SkillRows.full())


## head가 무는 때 그 이빨 앞에 튀게 맞춰 둔다 (bite_t = 첫 용, 꽈배기는 마지막 용).
static func after(s: HaeryongSkill, ctx: SkillContext, center: Vector2, head: InkDragonFx, bite_t: float) -> void:
	if head == null or not wanted(s):
		return
	var br := head as YiDragonBraid
	var t := br.last_bite() if br else bite_t
	var who := head.get_instance_id()
	var gen := CastLife.zone_of(ctx)
	TickDelay.after(ctx.player, t, func() -> void:
		var now := instance_from_id(who) as InkDragonFx  # 무는 때의 이빨 (과녁을 따라 옮겨 갔을 수 있다)
		if now and not ctx.stopped and not CastLife.over(ctx, gen):
			_at_tooth(ctx, center, now))


static func _at_tooth(ctx: SkillContext, center: Vector2, head: InkDragonFx) -> void:
	var at := head.point(1.0)
	var way := (at - head.point(0.97)).normalized()
	var br := head as YiDragonBraid
	if br:
		at = Vector2.ZERO
		for i in br.n:
			at += br.strand_at(i, br.end_of(i)) / br.n
	var reach := head.data.head_min_w * (0.7 if br else 0.45)  # 목에서 이빨까지 (꽈배기는 머리가 겹겹이라 그 앞으로)
	spawn(ctx, center + at + way * reach, way, 1.0)


static func spawn(ctx: SkillContext, at: Vector2, way: Vector2, k: float) -> YiBiteSplash:
	if ctx == null or ctx.player == null or not ctx.player.is_inside_tree():
		return null
	var fx := YiBiteSplash.new()
	fx._way = way.angle()
	fx._k = k
	var r := RandomNumberGenerator.new()
	r.seed = hash(Vector2i(at))
	for i in SEGS + 1:
		fx._bump.append(r.randf_range(0.95, 1.05))
	for i in SMEARS:
		fx._lean.append(r.randf_range(-0.45, 0.45))
	ctx.add_to_world(fx, at)
	StrokeReveal.attach(fx)
	return fx


func _process(delta: float) -> void:
	_t += delta
	if _t >= WET_FROM + WET:
		queue_free()
		return
	var m := material as ShaderMaterial
	if m:
		m.set_shader_parameter("reveal", 1.0)
		m.set_shader_parameter("erode", 0.0)
		m.set_shader_parameter("dissolve", InkDragonFx.DRY_NOISE)
	queue_redraw()


## 바닥 위의 자리: 앞에서 a만큼 돌고 r만큼 나간 곳.
func ground(a: float, r: float) -> Vector2:
	var v := Vector2.from_angle(_way + a) * r * _k
	return Vector2(v.x, v.y * FLAT)


func _draw() -> void:
	_draw_wet()
	_draw_crest()


## 젖은 자국: 물마루가 훑고 간 자리에 가로로 남은 끊긴 붓결 세 줄 (안쪽 줄부터 마른다). 정점 알파를 절반만 주어 셰이더가 붓결로 끊는다.
func _draw_wet() -> void:
	for i in SMEARS:
		var born := RISE + 0.05 * i
		if _t < born:
			continue
		var q := clampf((_t - WET_FROM - 0.05 * i) / (WET - 0.05 * SMEARS), 0.0, 1.0)
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		var cols := PackedColorArray()
		var r: float = [36.0, 62.0, 90.0][i]
		for k in SEGS + 1:
			var v := float(k) / SEGS
			var end := sin(PI * v)
			var a := lerpf(-0.85, 0.85, v) + _lean[i] * 0.5
			var wide := 15.0 * sqrt(end)
			pts.append(ground(a, r - wide))
			pts.append(ground(a, r + wide))
			uvs.append(Vector2(lerpf(0.3, 0.6, v), 0.3))
			uvs.append(Vector2(lerpf(0.3, 0.6, v), 0.8))
			var c := Color(0.62, 0.75, 1.0, 0.72 * end * sqrt(1.0 - q))
			cols.append(c)
			cols.append(c)
		_strip(pts, uvs, cols, STROKE)


## 물마루: 용 몸 그림의 흰 물결 가장자리를 세워 앞으로 민다. 두 끝은 낮고, 끝부터 붓결로 부서진다.
func _draw_crest() -> void:
	if _t >= RUN + 0.08:
		return
	var run := 1.0 - pow(1.0 - clampf(_t / RUN, 0.0, 1.0), 2.5)
	var tall := TALL * _k * (sin(clampf(_t / RISE, 0.0, 1.0) * PI * 0.5) * lerpf(1.0, 0.45, smoothstep(RISE, RUN, _t)))
	var q := clampf((_t - BREAK_FROM) / (RUN + 0.08 - BREAK_FROM), 0.0, 1.0)
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var flip := cos(_way) < 0.0  # 물결이 밀려가는 쪽으로 말리게
	for k in SEGS + 1:
		var v := float(k) / SEGS
		var end := sin(PI * lerpf(0.02, 0.98, v))
		var a := lerpf(-SPREAD, SPREAD, v)
		var r := lerpf(NEAR, FAR * lerpf(0.72, 1.0, end), run) * _bump[k]
		var foot := ground(a, r)
		var top := ground(a, r + 10.0) + Vector2(0.0, -tall * pow(end, 1.2) * _bump[SEGS - k])
		pts.append(top)
		pts.append(foot + Vector2(0.0, 5.0 * _k * end))
		var u := lerpf(InkDragonFx.SKIN_LOW, 0.62, 1.0 - v if flip else v)
		uvs.append(Vector2(u, 0.0))
		uvs.append(Vector2(u, 0.72))
		var c := Color(1.0, 1.0, 1.0, InkDragonFx.dry_a(q, end))
		cols.append(c)
		cols.append(c)
	_strip(pts, uvs, cols, CREST)


func _strip(pts: PackedVector2Array, uvs: PackedVector2Array, cols: PackedColorArray, tex: Texture2D) -> void:
	var idx := PackedInt32Array()
	for k in range(2, pts.size(), 2):
		idx.append_array([k - 2, k - 1, k, k - 1, k + 1, k])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())
