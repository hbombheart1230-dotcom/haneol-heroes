class_name IceSpikes
extends Node2D
## 땅에서 솟는 얼음 송곳 한 무더기 (이만주 도약이 내려찍은 자리 · 덫이 다물린 자리, 12-23): 가운데서 바깥으로 비껴 확 솟았다가 가라앉는다.
## 바위 화환·얼음 줄 그림 대신. 붓 획 삼각형 한 묶음 = 그리기 한 번.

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
