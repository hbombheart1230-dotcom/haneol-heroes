class_name BladeCutFx
extends Node2D
## 벤 자국 (29, BladeCutData): 날카로운 것으로 베는 공격의 공용 한 획. 주인공은 바깥 가장자리의 밝은 날 선 하나뿐이다 (낙뢰·사임당 한 획의 법).
## 세 꼴: 가로·비스듬한 띠 = 휜 날, 곧은 띠(내려베기) = 몸 → 끝, 부채꼴 = 판정 끝을 따라 도는 날. 거는 곳 = BossElementSet.own_cut · cuts (쓰는 법: 노트 fx_blade_cut_howto.md).
## 그물은 한 번 만들고 셰이더가 나이로 움직인다. 그리기 한 번, 몸 아래. 난수는 VfxRng. 판정·시간은 그대로.

const SHADER := preload("res://shaders/blade_cut.gdshader")
const SEGS := 36
const OUT_PX := 4.0  # 날 바깥 먹 한 올이 들어갈 자리

var data: BladeCutData
var source: BladeCutData  # 등급으로 굵히기 전 자료 (어느 벌을 그었나)
var _len := 100.0
var _w := 60.0
var _t := 0.0
## 부채꼴이면 반각 (라디안), 아니면 0. 그때 _w = 판정 반지름.
var _half := 0.0
var _side := 1.0


## 치는 순간 (EnemyAttackFx.strike): 이 기술에 걸린 벤 자국이 있으면 그것만 긋고 true (다른 치는 그림은 안 나온다).
static func strike(e: Enemy, d: EnemyAttackData) -> bool:
	var s := e.data.attack_fx.element_set() if e.data and e.data.attack_fx else null
	var f := Feedback.instance
	if s == null or d == null or e.attack == null or f == null or f.fx == null:
		return false
	var c := s.cut_for(BossElementFx.move_id(d), d)
	if c == null:
		return false
	var at := e.attack.aim_origin if e.attack.aim_origin != Vector2.ZERO else e.global_position
	var aim := e.attack.aim_dir
	var tier := FxWeightData.tier_of(e, d)
	if d.kind == EnemyAttackData.Kind.CONE:
		BambooReapFx.cut(e, c, at, aim)
		return cone(f.fx, c, at, aim, d.radius, d.angle_degrees, float(d.sweep_side) if d.sweep_side != 0 else (BossElementFx.next_side(e) if c.alternate else -1.0), tier) != null
	var ax := d.long_axis(at, aim)
	c = c.chop if c.chop and not d.swept() else c
	var way := (ax[1] as Vector2) - (ax[0] as Vector2)
	var end := (ax[1] as Vector2) + way * c.over
	if c.stab:
		return PushStrokeFx.play(f.fx, c.stab, ax[0], end, float(ax[2]) * c.broad, tier) != null
	return play(f.fx, c, ax[0], end, float(ax[2]) * c.broad, aim, tier) != null


## 부채꼴: 날 = 판정 끝. side = 쓸고 가는 쪽 (±1).
static func cone(parent: Node, d: BladeCutData, origin: Vector2, aim: Vector2, radius: float, deg: float, side: float, tier: int = 0) -> BladeCutFx:
	if parent == null or d == null or d.palette == null or radius <= 1.0:
		return null
	var w := FxWeightData.data()
	var gap := d.line_gap if d.lines > 1 else w.GAP_AGAIN
	var src := d
	d = w.thick(d, tier, ["depth", "edge_px"])
	for i in range(1, d.lines + w.again(tier)):  # 나란한 줄 (발톱, 4단계의 한 줄 더): 안쪽일수록 조금 짧다
		_arc(parent, d, origin, aim, radius * (1.0 - gap * i), deg * (1.0 - 0.08 * i), side)
	var out := _arc(parent, d, origin, aim, radius, deg, side)
	out.source = src
	return out


static func _arc(parent: Node, d: BladeCutData, origin: Vector2, aim: Vector2, radius: float, deg: float, side: float) -> BladeCutFx:
	var fx := BladeCutFx.new()
	fx._half = deg_to_rad(deg) * 0.5
	fx._side = side
	fx._len = radius * fx._half * 2.0
	fx._w = radius
	fx._dress(d, parent, origin, aim.angle())
	return fx


## from → to = 칼이 가는 길 (띠의 가운데 줄), width = 띠 폭, aim = 겨눈 쪽 (날 = 그쪽 가장자리).
static func play(parent: Node, d: BladeCutData, from: Vector2, to: Vector2, width: float, aim: Vector2, tier: int = 0) -> BladeCutFx:
	if parent == null or d == null or d.palette == null or from.distance_to(to) <= 1.0:
		return null
	var w := FxWeightData.data()
	var src := d
	d = w.thick(d, tier, ["depth", "edge_px"])
	if w.again(tier) > 0:  # 4단계: 날 뒤에 가는 획 한 줄 더
		var back := (to - from).orthogonal().normalized()
		back *= -signf(back.dot(aim)) if absf(back.dot(aim)) > 0.01 else 1.0
		play(parent, d, from + back * width * w.SIDE_AGAIN, to + back * width * w.SIDE_AGAIN, width * w.THICK_AGAIN, aim)
	var fx := BladeCutFx.new()
	fx.source = src
	fx._len = from.distance_to(to)
	fx._w = width
	fx._dress(d, parent, from, (to - from).angle())
	if (to - from).orthogonal().dot(aim) > 0.01 * fx._len:  # 그물의 +y = 날 쪽 (orthogonal은 −y 쪽)
		fx.scale.y = -1.0
	return fx


func _dress(d: BladeCutData, parent: Node, at_pos: Vector2, turn: float) -> void:
	data = d
	var m := d.palette.material(SHADER)
	m.set_shader_parameter("len", _len)
	m.set_shader_parameter("band_w", _w)
	m.set_shader_parameter("draw_t", d.draw)
	for k: String in ["rough", "press", "depth", "edge_px", "cover", "inner_fade", "bristle", "bristle_n", "tail_split", "hump_pow", "span", "blunt", "crack", "crack_reach", "drift", "drift_time", "leaf_life", "leaf_px", "leaf_fly", "leaf_fat"]:
		m.set_shader_parameter(k, d.get(k))
	if d.brush and d.brush_k > 0.0:
		m.set_shader_parameter("brush_tex", d.brush)
		m.set_shader_parameter("brush_k", d.brush_k)
		if d.crest:
			m.set_shader_parameter("crest_tex", d.crest)
			m.set_shader_parameter("crest_w", d.crest_w)
	material = m
	z_as_relative = false
	z_index = Feedback.instance.feel.skill_art_z if Feedback.instance else 0
	parent.add_child(self)
	global_position = at_pos
	rotation = turn
	_step()


## 길 s, 날에서 안쪽으로 px인 자리 (순수, 시험용).
func at(s: float, px: float) -> Vector2:
	if _half > 0.0:
		var rim := _w * (1.0 - data.spiral * pow(1.0 - minf(s / 0.62, 1.0), 1.6))  # 안에서 시작해 6할 자리부터 판정 끝
		var arc := Vector2.from_angle(_side * lerpf(-_half, _half, s)) * (rim - px)
		if data.straight <= 0.0:
			return arc
		var line := Vector2(_w * cos(_half) - px, _side * _w * sin(_half) * (2.0 * s - 1.0))  # 양 끝을 잇는 곧은 줄
		return arc.lerp(line, data.straight)
	return Vector2(s * _len, edge(data, s, _w) - px)


## 그 순간의 값 (순수, 시험용): x = 끝이 간 몫, y = 마른 몫.
static func at_time(d: BladeCutData, t: float) -> Vector2:
	var k := clampf(t / maxf(d.draw, 0.001), 0.0, 1.0)
	return Vector2(lerpf(d.start_k, 1.0, 1.0 - (1.0 - k) * (1.0 - k)), clampf((t - d.draw - d.hold) / maxf(d.dry, 0.001), 0.0, 1.0))


## 날의 자리 (순수, 시험용): 길 s에서 띠 가운데 줄로부터 날까지 (px, + = 날 쪽). 가운데가 띠 끝에 닿고 양 끝은 안으로 휜다.
static func edge(d: BladeCutData, s: float, width: float) -> float:
	var u := 2.0 * s - 1.0
	return width * (0.5 - d.bow * u * u)


## 획 깊이 (px, 셰이더와 같은 식): 끝 쪽이 두껍고 양 끝은 뾰족하다.
static func thickness(d: BladeCutData, s: float, width: float) -> float:
	return width * d.depth * pow(maxf(sin(PI * pow(s, d.hump_pow)), 0.0), lerpf(0.85, 0.3, d.blunt)) + 1.0


func _process(delta: float) -> void:
	_t += delta
	if _t >= data.life():
		queue_free()
		return
	_step()


func _step() -> void:
	var k := at_time(data, _t)
	var m := material as ShaderMaterial
	m.set_shader_parameter("head", k.x)
	m.set_shader_parameter("burn", k.y)
	m.set_shader_parameter("cracked", clampf((_t - data.draw - data.hold) / maxf(data.crack_time, 0.001), 0.0, 1.0))
	m.set_shader_parameter("settled", clampf((_t - data.draw - data.hold) / maxf(data.drift_time, 0.001), 0.0, 1.0))
	m.set_shader_parameter("age", _t)


func _draw() -> void:
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for i in SEGS + 1:
		var s := float(i) / SEGS
		var deep := thickness(data, s, _w)
		deep = maxf(deep, _w * maxf(data.crack_reach if data.crack > 0.0 else 0.0, data.drift_reach if data.drift > 0.0 else 0.0))  # 금·바람결은 획보다 안쪽으로 더 뻗는다
		for px: float in [-OUT_PX, deep]:
			pts.append(at(s, px))
			uvs.append(Vector2(s, px))
			cols.append(Color.WHITE)
		if i > 0:
			var k := i * 2
			idx.append_array([k - 2, k - 1, k, k - 1, k + 1, k])
	for i in data.leaves:  # 잘린 풀잎: 날 둘레에서 칼이 가는 쪽으로
		var s := lerpf(0.25, 0.95, (i + VfxRng.f()) / data.leaves)
		var from := at(s, 6.0)
		var along := lerp_angle((at(s + 0.02, 6.0) - at(s - 0.02, 6.0)).angle(), (at(s, 0.0) - at(s, 20.0)).angle(), data.leaf_out) / TAU  # 칼이 가는 쪽 → 날 앞쪽
		var c := Color(fposmod(along + VfxRng.range_f(-0.13, 0.2), 1.0), VfxRng.f(), VfxRng.f(), VfxRng.f())
		var n := pts.size()
		for j in 4:
			pts.append(from)
			uvs.append(Vector2(2.0 + j, s))
			cols.append(c)
		idx.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
	for i in data.flakes:  # 눈송이: 날의 뒤쪽 절반에서 일어난다. 큰 것 몇, 잔 것 많이
		var s := lerpf(0.06, 0.58, VfxRng.f())
		var from := at(s, VfxRng.range_f(0.0, 14.0))
		var c := Color(VfxRng.f(), VfxRng.f(), VfxRng.f(), VfxRng.f())
		if i < data.big_flakes:
			c.a = lerpf(0.94, 1.0, c.a)
		var n := pts.size()
		for j in 4:
			pts.append(from)
			uvs.append(Vector2(10.0 + j, s))
			cols.append(c)
		idx.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs)
