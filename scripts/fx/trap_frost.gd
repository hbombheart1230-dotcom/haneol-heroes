class_name TrapFrost
extends Node2D
## '사냥 덫'이 문 순간 (이만주 30, 메인: 무는 순간이 약함): 다물린 앞턱의 두 경첩에서 얼음이 톱니를 따라 꼭대기로 달려 만나고, 지난 자리마다
## 결정이 다리 쪽으로 기울어 자란다. 턱의 자리는 SteelTrapMesh와 같은 셈. 몸 위(앞턱과 같은 층), 그리기 한 번. 겉모습만.

const RUN := 0.09  # 경첩 → 꼭대기
const GROW := 0.05
const TEETH := 15  # 홀수: 꼭대기에 하나
const RISE := Vector2(0.34, 0.78)  # 결정 키 (턱 반지름의 몫): 경첩 쪽 ~ 꼭대기
const HUG := 0.5  # 다리(가운데) 쪽으로 기우는 몫
const DARK := Color(0.051, 0.165, 0.22)
const BODY := Color(0.33, 0.73, 0.88)
const LIGHT := Color(0.93, 0.98, 1.0)

var r := 70.0
var _t := 0.0
var _rand := PackedFloat32Array()
var _brush := BrushRibbons.new()


static func bite(parent: Node2D, jaw_r: float) -> TrapFrost:
	if parent == null:
		return null
	var f := TrapFrost.new()
	f.r = jaw_r
	f.z_as_relative = false
	f.z_index = SteelTrap.OVER_Z + 1
	for i in TEETH * 2:
		f._rand.append(VfxRng.f())
	parent.add_child(f)
	return f


## 다물린 앞턱 위의 자리 (순수). u = 0·1 경첩, 0.5 꼭대기.
static func on_jaw(u: float, jaw_r: float) -> Vector2:
	var a := PI * u
	return SteelTrapMesh.flat(SteelTrapMesh._hinge(-cos(a), sin(a), 0.06, 1.0, SteelTrapMesh.SHUT)) * jaw_r


## 이 자리의 결정이 자란 몫 (순수): 경첩에서 먼저, 꼭대기가 마지막.
static func grown(u: float, t: float) -> float:
	var born := RUN * (1.0 - absf(u - 0.5) * 2.0)
	var k := clampf((t - born) / GROW, 0.0, 1.0)
	return k * (1.0 + 0.22 * sin(k * PI))


func _process(delta: float) -> void:
	_t += delta
	if _t <= RUN + GROW + delta:  # 다 자라면 다시 그리지 않는다
		queue_redraw()


func _draw() -> void:
	_brush.clear()
	var crust := PackedVector2Array()
	var wide := PackedFloat32Array()
	for side: float in [0.0, 1.0]:  # 쇠에 붙은 서리: 두 경첩에서 꼭대기로
		crust.clear()
		wide.clear()
		var reach := clampf(_t / RUN, 0.05, 1.0) * 0.5
		for i in 9:
			var u := absf(side - reach * i / 8.0)
			crust.append(on_jaw(u, r))
			wide.append(r * 0.13 * (0.7 + 0.5 * _rand[i]) * (1.0 if i < 8 or reach >= 0.5 else 0.3))
		for lay: Array in [[1.35, DARK], [1.0, BODY], [0.4, LIGHT]]:
			_brush.ribbon(crust, _scaled(wide, lay[0]), _same(lay[1], crust.size()))
	for i in TEETH:
		var u := float(i) / (TEETH - 1)
		var k := grown(u, _t)
		if k <= 0.0:
			continue
		var root := on_jaw(u, r)
		var tall := r * lerpf(RISE.x, RISE.y, 1.0 - absf(u - 0.5) * 2.0) * (0.7 + 0.5 * _rand[i]) * k
		var tip := root + Vector2(-root.x * HUG * (0.6 + 0.6 * _rand[TEETH + i]) * k, -tall)
		var w := r * 0.15 * (0.75 + 0.5 * _rand[TEETH + i])
		for lay: Array in [[1.0, DARK], [0.66, BODY], [0.26, LIGHT]]:
			_brush.ribbon(PackedVector2Array([root, root.lerp(tip, 0.35), tip]), PackedFloat32Array([w * float(lay[0]) * 0.8, w * float(lay[0]), 0.0]), _same(lay[1], 3))
	_brush.flush(self)


static func _scaled(a: PackedFloat32Array, k: float) -> PackedFloat32Array:
	var out := a.duplicate()
	for i in out.size():
		out[i] *= k
	return out


static func _same(c: Color, n: int) -> PackedColorArray:
	var out := PackedColorArray()
	out.resize(n)
	out.fill(c)
	return out
