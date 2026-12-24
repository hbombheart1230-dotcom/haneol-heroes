class_name TrapFrost
extends Node2D
## '사냥 덫'이 문 순간 (이만주 30, 메인: 무는 순간이 약함): 다물린 앞턱의 두 경첩에서 얼음이 톱니를 따라 꼭대기로 달려 만나고, 지난 자리마다
## 결정이 들쭉날쭉 돋고, 만난 얼음이 두 다리를 감싸 얼린다 (LEGS). 턱의 자리는 SteelTrapMesh와 같은 셈. 몸 위(앞턱과 같은 층), 그리기 한 번. 겉모습만.

const RUN := 0.09  # 경첩 → 꼭대기
const GROW := 0.05
const SHUTTING := 0.035  # 턱이 거의 다물린 뒤부터
const TEETH := 9  # 턱에 돋는 결정 (홀수: 꼭대기에 하나)
const RISE := Vector2(0.2, 0.46)  # 결정 키 (턱 반지름의 몫): 경첩 쪽 ~ 꼭대기
const HUG := 0.5  # 다리(가운데) 쪽으로 기우는 몫
## 다리를 감싼 얼음: x 뿌리 자리 · y 뿌리 높이 · z 키 (턱 반지름의 몫), 뒤에서 앞 차례. 안쪽으로 기대어 선다.
const LEGS: Array[Vector3] = [Vector3(-0.3, 0.02, 0.62), Vector3(0.32, 0.03, 0.7), Vector3(-0.1, 0.06, 0.5), Vector3(0.14, 0.08, 0.42),
	Vector3(-0.42, 0.12, 0.36), Vector3(0.45, 0.13, 0.32), Vector3(-0.22, 0.17, 0.3), Vector3(0.24, 0.18, 0.26), Vector3(0.0, 0.19, 0.34)]
const FOOT := 0.2  # 발목까지 내린 밑동 (턱 반지름의 몫)
const LEG_AT := 0.05  # 다리가 얼기 시작하는 때 (초)
const DARK := Color(0.051, 0.165, 0.22)
const BODY := Color(0.33, 0.73, 0.88)
const LIGHT := Color(0.93, 0.98, 1.0)

var r := 70.0
var legs := false  # 정말 물었나: 빈 덫·빠져나간 영웅이면 턱에만 낀다 (맞은 것처럼 보이지 않게, 독립 검토 12-25)
var _t := -SHUTTING
var _rand := PackedFloat32Array()
var _brush := BrushRibbons.new()


static func bite(parent: Node2D, jaw_r: float) -> TrapFrost:
	if parent == null:
		return null
	var f := TrapFrost.new()
	f.r = jaw_r
	f.z_as_relative = false
	f.z_index = SteelTrap.OVER_Z + 1
	for i in TEETH * 2 + LEGS.size():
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
	if _t <= RUN + GROW * 2.0 + delta:  # 다 자라면 다시 그리지 않는다
		queue_redraw()


func _draw() -> void:
	_brush.clear()
	if _t < 0.0:
		return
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
		var u := clampf((i + 0.7 * (_rand[i] - 0.5)) / (TEETH - 1), 0.02, 0.98)
		var big := 0.45 + 1.1 * _rand[TEETH + i] * _rand[TEETH + i]  # 큰 것 몇, 잔 것 많이
		var root := on_jaw(u, r)
		var k := grown(u, _t)
		var tall := r * lerpf(RISE.x, RISE.y, 1.0 - absf(u - 0.5) * 2.0) * big * k
		_crystal(root, Vector2(-root.x * HUG * _rand[i] * k, -tall), r * 0.2 * big * minf(k, 1.0))
	for i in (LEGS.size() if legs else 0):
		var g: Vector3 = LEGS[i] * r
		var k := clampf((_t - LEG_AT - 0.006 * i) / GROW, 0.0, 1.0)
		var tall := g.z * (0.85 + 0.35 * _rand[TEETH * 2 + i]) * k * (1.0 + 0.22 * sin(k * PI))
		_crystal(Vector2(g.x, g.y + r * FOOT), Vector2(-g.x * 0.45 * k, -tall - r * FOOT * 0.6 * k), r * 0.27 * k)
	_brush.flush(self)


## 결정 하나: 뿌리에서 way만큼 뻗는 뾰족한 덩이 (먹 테 · 몸 · 빛 받는 면은 한쪽으로 치우침).
func _crystal(root: Vector2, way: Vector2, w: float) -> void:
	if way.length() < 2.0:
		return
	var tip := root + way
	var lit := Vector2(-w * 0.16, 0.0)
	for lay: Array in [[1.0, DARK, 0.0], [0.72, BODY, 0.0], [0.34, LIGHT, 1.0]]:
		var off := lit * float(lay[2])
		_brush.ribbon(PackedVector2Array([root + off, root.lerp(tip, 0.45) + off, tip]), PackedFloat32Array([w * float(lay[0]) * 0.85, w * float(lay[0]), 0.0]), _same(lay[1], 3))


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
