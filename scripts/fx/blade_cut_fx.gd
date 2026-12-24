class_name BladeCutFx
extends Node2D
## 낫이 벤 자국 (29, BladeCutData): 판정 띠 안에 휜 날 하나. 주인공은 바깥 가장자리의 밝은 날 선 하나뿐이다 (낙뢰·사임당 한 획의 법).
## 그물은 한 번 만들고 셰이더가 나이로 움직인다. 그리기 한 번, 몸 아래. 난수는 VfxRng. 판정·시간은 그대로.

const SHADER := preload("res://shaders/blade_cut.gdshader")
const SEGS := 36
const OUT_PX := 4.0  # 날 바깥 먹 한 올이 들어갈 자리

var data: BladeCutData
var _len := 100.0
var _w := 60.0
var _t := 0.0


## from → to = 칼이 가는 길 (띠의 가운데 줄), width = 띠 폭, aim = 겨눈 쪽 (날 = 그쪽 가장자리).
static func play(parent: Node, d: BladeCutData, from: Vector2, to: Vector2, width: float, aim: Vector2) -> BladeCutFx:
	if parent == null or d == null or d.palette == null or from.distance_to(to) <= 1.0:
		return null
	var fx := BladeCutFx.new()
	fx.data = d
	fx._len = from.distance_to(to)
	fx._w = width
	var m := d.palette.material(SHADER)
	m.set_shader_parameter("len", fx._len)
	m.set_shader_parameter("band_w", width)
	m.set_shader_parameter("draw_t", d.draw)
	for k: String in ["depth", "edge_px", "leaf_life", "leaf_px", "leaf_fly"]:
		m.set_shader_parameter(k, d.get(k))
	fx.material = m
	fx.z_as_relative = false
	fx.z_index = Feedback.instance.feel.skill_art_z if Feedback.instance else 0
	parent.add_child(fx)
	fx.global_position = from
	fx.rotation = (to - from).angle()
	if (to - from).orthogonal().dot(aim) > 0.0:  # 그물의 +y = 날 쪽 (orthogonal은 −y 쪽)
		fx.scale.y = -1.0
	fx._step()
	return fx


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
	return width * d.depth * pow(maxf(sin(PI * pow(s, 1.25)), 0.0), 0.85) + 1.0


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
	m.set_shader_parameter("age", _t)


func _draw() -> void:
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for i in SEGS + 1:
		var s := float(i) / SEGS
		var y := edge(data, s, _w)
		var deep := thickness(data, s, _w)
		for px: float in [-OUT_PX, deep]:
			pts.append(Vector2(s * _len, y - px))
			uvs.append(Vector2(s, px))
			cols.append(Color.WHITE)
		if i > 0:
			var k := i * 2
			idx.append_array([k - 2, k - 1, k, k - 1, k + 1, k])
	for i in data.leaves:  # 잘린 풀잎: 날 둘레에서 칼이 가는 쪽으로
		var s := lerpf(0.25, 0.95, (i + VfxRng.f()) / data.leaves)
		var at := Vector2(s * _len, edge(data, s, _w) - 6.0)
		var c := Color(fposmod(VfxRng.range_f(-0.13, 0.2), 1.0), VfxRng.f(), VfxRng.f(), VfxRng.f())
		var n := pts.size()
		for j in 4:
			pts.append(at)
			uvs.append(Vector2(2.0 + j, s))
			cols.append(c)
		idx.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs)
