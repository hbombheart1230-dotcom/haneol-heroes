class_name IceSpikes
extends Node2D
## 땅에서 솟는 얼음 송곳 한 무더기 (이만주 도약이 내려찍은 자리 · 덫이 다물린 자리, 12-23): 가운데서 바깥으로 비껴 확 솟았다가 가라앉는다.
## 바위 화환·얼음 줄 그림 대신. 붓 획 삼각형 한 묶음 = 그리기 한 번.

const DRY := preload("res://shaders/ice_spike_dry.gdshader")
const GROW := 0.07
const HOLD := 0.24
const SINK := 0.3
const DARK := Color(0.06, 0.27, 0.38)
const BODY := Color(0.33, 0.73, 0.88)
const LIGHT := Color(0.9, 0.97, 1.0)

var r := 100.0
var ink := DARK
var body := BODY
var light := LIGHT
var lean := Vector2.ZERO  # 쏠리는 쪽 (도약이 온 방향)
var _t := 0.0
var _brush := BrushRibbons.new()
var _rough: Array[Dictionary] = []  # 들쭉날쭉한 송곳 {root, tip(다 자란 끝), w, seed, tone} — 비면 고른 부채꼴


static func burst(parent: Node, at: Vector2, radius: float, way: Vector2 = Vector2.ZERO, over: bool = false) -> IceSpikes:
	if parent == null or GameTime.clock.is_valid():
		return null
	var s := IceSpikes.new()
	s.r = radius
	s.lean = way
	parent.add_child(s)
	if not over:
		parent.move_child(s, 0)
	s.global_position = at
	return s


## 다른 원소의 색으로 (죽림공 풀칼).
func paint(p: FlowPaletteData) -> void:
	ink = p.ink
	body = p.body
	light = p.core


## 자로 그린 부채꼴 대신 (이만주 내려찍기 33): 긴 것 셋, 나머지는 짧게, 각과 자리도 흩어지고 옆면과 끝은 마른 붓결.
func roughen() -> void:
	_rough = shapes(r)
	var m := ShaderMaterial.new()
	m.shader = DRY
	m.set_shader_parameter("noise_tex", InkNoise.texture())
	material = m


const COUNT := 12
const LONG := [1.4, 1.12, 0.91]  ## 긴 송곳 셋의 키 (반지름 몇 배, 100·80·65%): 왼쪽·가운데 뒤·오른쪽에 하나씩
const MID := 3  ## 짧은 것 가운데 조금 긴 것


## 들쭉날쭉한 송곳들 (난수는 VfxRng): 뒤에서 앞 차례. 가운데 뒤의 것은 영웅 머리 위로 나오게 가장 짧은 것이 되지 않는다.
static func shapes(radius: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var tall := [[0, 1, 2], [2, 1, 0], [1, 0, 2], [2, 0, 1]][VfxRng.range_i(0, 3)] as Array
	var few := COUNT - LONG.size()
	for i in COUNT:
		var n := i - LONG.size()
		var long := n < 0
		var a := PI * (1.0 + 0.5 * i) + VfxRng.range_f(-0.28, 0.28) if long else TAU * (n * 2 % few + 0.5 + VfxRng.range_f(-0.38, 0.38)) / few
		var out_way := Vector2(cos(a), sin(a) * 0.55)
		var root := out_way * radius * (VfxRng.range_f(0.34, 0.5) if long else VfxRng.range_f(0.4, 0.8))
		var way := Vector2(out_way.x * 0.6 + VfxRng.range_f(-0.16, 0.16), -1.0 + out_way.y * 0.4)
		var high := 0.0
		var wide := 0.0
		if long:
			high = float(LONG[tall[i]]) * VfxRng.range_f(0.96, 1.04)
			wide = VfxRng.range_f(0.12, 0.16)
			if i == 1:
				way.x += 0.22 if VfxRng.f() < 0.5 else -0.22  # 가운데 뒤: 영웅 뒤에 곧게 숨지 않게 비스듬히
		else:
			high = VfxRng.range_f(0.28, 0.5) * (1.4 if n < MID else 1.0)
			wide = VfxRng.range_f(0.07, 0.12) * (1.2 if n < MID else 1.0)
		out.append({"root": root, "tip": root + way.normalized() * radius * high, "w": radius * wide, "seed": VfxRng.f(), "tone": VfxRng.f()})
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x["root"].y < y["root"].y)
	return out


func _draw_rough(tall: float, fade: float) -> void:
	const WIDE := [0.85, 1.0, 0.74, 0.42, 0.0]
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for s in _rough:
		var root := s["root"] as Vector2
		var way := ((s["tip"] as Vector2) - root) * tall
		var side := way.orthogonal().normalized() * float(s["w"])
		var bend := side * (float(s["tone"]) - 0.5) * 0.9
		var from := pts.size()
		for j in WIDE.size():
			var u := j / (WIDE.size() - 1.0)
			var at := root + way * u + bend * u * u
			for k: float in [-1.0, 1.0]:
				pts.append(at - side * WIDE[j] * k)
				uvs.append(Vector2(k * WIDE[j], u))  # 끝이 뾰족한 세모에서도 두 옆면이 제 옆면이게 폭을 곱해 넘기고 셰이더에서 나눈다
				cols.append(Color(s["seed"], s["tone"], WIDE[j], fade))
			if j > 0:
				var o := from + j * 2
				idx.append_array([o - 2, o - 1, o, o - 1, o + 1, o])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs)


func _process(delta: float) -> void:
	_t += delta
	if _t >= GROW + HOLD + SINK:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	_brush.clear()
	var up := minf(_t / GROW, 1.0) * (1.0 + 0.18 * sin(clampf((_t - GROW) / 0.12, 0.0, 1.0) * PI))
	var down := clampf((_t - GROW - HOLD) / SINK, 0.0, 1.0)
	var tall := up * (1.0 - down * down)
	var fade := 1.0 - down * 0.6
	if not _rough.is_empty():
		_draw_rough(tall, fade)
		return
	for ring in 2:
		var n := 9 - ring * 4
		for i in n:
			var a := TAU * (i + 0.5 * ring) / n + 0.25 * sin(i * 3.1 + ring)
			var out := Vector2(cos(a), sin(a) * 0.55)
			var root := out * r * (0.72 - 0.38 * ring) * (0.9 + 0.15 * sin(i * 5.3))
			var front := 0.75 + 0.35 * maxf(out.dot(lean), -0.4)
			var tip := root + (out * 0.55 + lean * 0.35 + Vector2(0.0, -1.0)) * r * (0.72 + 0.24 * ring) * front * tall
			var w := r * 0.24 * (1.0 - 0.15 * ring)
			for lay: Array in [[1.0, ink], [0.62, body], [0.22, light]]:
				_brush.ribbon(PackedVector2Array([root, root.lerp(tip, 0.4), tip]), PackedFloat32Array([w * float(lay[0]) * 0.75, w * float(lay[0]), 0.0]),
					PackedColorArray([Color(lay[1], fade), Color(lay[1], fade), Color(lay[1], fade)]))
	_brush.flush(self)
