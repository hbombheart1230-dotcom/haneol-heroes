class_name GroundSlabs
extends Node2D
## 솟는 땅 조각 (12-26 메인: 똑같은 갈색 돌 수십 개가 적과 체력 줄을 덮던 것을 대신한다): 갈라진 틈 가에서 큰 판 몇 장이 LIFE초 동안 확 들렸다 도로 떨어진다. 바깥 변은 땅에 붙은 채 틈 쪽 변만 들린다 (떠오르는 덩이는 떼어 붙인 그림으로 보였다).
## 작은 부스러기 대신 조각마다 흙먼지 한 번이 바깥으로 쓸린다. 땅 그림(QuakeEarthFx)의 자식이라 모두 적·영웅 몸 아래. 그리기 둘 (먼지 한 묶음, 조각 한 묶음).

const LIFE := 0.25   ## 솟았다 떨어지는 시간 (초)
const DUST := 0.42   ## 흙먼지가 쓸리는 시간
const MOST := 6      ## 한 번 쓰는 동안 나오는 조각 수의 끝
const FLAT := 0.56   ## 땅에 누운 판: 세로를 이만큼
const TILT := 1.25   ## 틈 쪽 변이 들리는 높이 (반지름의 몫)
const THICK := 0.24  ## 판 두께 (반지름의 몫)
const ROCK := preload("res://assets/props/manchuria/rock_sharp.png")  ## 결만 떠 온다 (속이 꽉 찬 자리)
const GRAIN := Vector2(96, 72)
const DUST_ART := preload("res://assets/vfx/enemy/element/earth_dust.png")
const HOLE := Color(0.09, 0.055, 0.035, 0.9)
const RIM := Color(0.2, 0.13, 0.08)     ## 결에 곱하는 색: 먹 테
const WALL := Color(0.5, 0.35, 0.21)   ## 깨진 옆면
const FACE := Color(1.32, 0.98, 0.52)   ## 땅빛 윗면 (땅보다 조금 어둡다)
const PUFF := Color(1.0, 0.93, 0.8, 0.75)

var made := 0
var _list: Array[Dictionary] = []  # {at, out, r, t, pts}


## at(이 노드 안 자리)에서 반지름 r(px)짜리 조각 하나. out = 바깥쪽 (들리는 쪽·먼지가 쓸리는 쪽). MOST를 넘으면 안 나온다.
func pop(at: Vector2, out: Vector2, r: float) -> void:
	if made >= MOST:
		return
	made += 1
	var pts := PackedVector2Array()  # 저마다 다른 모난 판
	var n := VfxRng.range_i(5, 7)
	var turn := VfxRng.f() * TAU
	for i in n:
		pts.append(Vector2.from_angle(turn + TAU * (i + VfxRng.range_f(-0.26, 0.26)) / n) * VfxRng.range_f(0.62, 1.2))
	_list.append({"at": at, "out": out.normalized(), "r": r, "t": 0.0, "pts": pts})
	queue_redraw()


func live() -> int:
	return _list.filter(func(s: Dictionary) -> bool: return float(s["t"]) < LIFE).size()


## 들린 몫 (0 = 땅, 1 = 꼭대기): 확 솟고 무겁게 떨어진다.
static func lift(t: float) -> float:
	var k := clampf(t / LIFE, 0.0, 1.0)
	return 4.0 * k * (1.0 - k) if k > 0.5 else sin(PI * k)


func _process(delta: float) -> void:
	if _list.is_empty():
		return
	for s in _list:
		s["t"] = float(s["t"]) + delta
	_list = _list.filter(func(s: Dictionary) -> bool: return float(s["t"]) < DUST)
	queue_redraw()


func _draw() -> void:
	_draw_dust()
	var b := {"p": PackedVector2Array(), "c": PackedColorArray(), "u": PackedVector2Array(), "i": PackedInt32Array()}
	for s in _list:
		if float(s["t"]) < LIFE:
			_slab(b, s)
	if not b.i.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), b.i, b.p, b.c, b.u, PackedInt32Array(), PackedFloat32Array(), ROCK.get_rid())


func _draw_dust() -> void:
	var p := PackedVector2Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var idx := PackedInt32Array()
	for s in _list:
		var k := clampf(float(s["t"]) / DUST, 0.0, 1.0)
		var out: Vector2 = s["out"]
		var go := 1.0 - (1.0 - k) * (1.0 - k)
		var side := out.orthogonal() * float(s["r"]) * (0.7 + 0.35 * go)
		var from: Vector2 = s["at"] + out * float(s["r"]) * (go * 0.9 - 0.4)
		var to := from + out * float(s["r"]) * (1.6 + 2.0 * go)
		var col := Color(PUFF, PUFF.a * (1.0 - k) * minf(k * 8.0, 1.0))
		var n := p.size()
		p.append_array([from - side, to - side, to + side, from + side])
		u.append_array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
		c.append_array([col, col, col, col])
		idx.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
	if not idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, p, c, u, PackedInt32Array(), PackedFloat32Array(), DUST_ART.get_rid())


## 조각 하나: 들린 판 밑의 어둠 → 먹 테 → 깨진 옆면 → 윗면. 가운데(틈) 쪽만 들려 바깥으로 젖혀진다.
func _slab(b: Dictionary, s: Dictionary) -> void:
	var up := lift(float(s["t"]))
	var r: float = s["r"]
	var at: Vector2 = s["at"]
	var top := PackedVector2Array()
	var low := PackedVector2Array()
	var hole := PackedVector2Array()
	var rim := PackedVector2Array()
	for q: Vector2 in s["pts"]:
		var lie := at + Vector2(q.x, q.y * FLAT) * r
		var high := up * r * TILT * clampf(0.5 - 0.5 * q.dot(s["out"]), 0.0, 1.0)
		hole.append(lie)
		top.append(lie - Vector2(0, high))
		low.append(lie - Vector2(0, maxf(high - r * THICK, 0.0)))
	hole.append_array(low)
	rim.append_array(top)
	rim.append_array(low)
	var mid := at - Vector2(0, up * r * TILT * 0.4)
	for i in rim.size():
		rim[i] += (rim[i] - mid).normalized() * 1.8
	_fan(b, Geometry2D.convex_hull(hole), HOLE, at)
	_fan(b, Geometry2D.convex_hull(rim), RIM, at)
	for i in top.size():
		var j := (i + 1) % top.size()
		_fan(b, PackedVector2Array([top[i], top[j], low[j], low[i]]), WALL, at)
	_fan(b, top, FACE, at)


func _fan(b: Dictionary, pts: PackedVector2Array, col: Color, at: Vector2) -> void:
	var n: int = b.p.size()
	for q in pts:
		b.p.append(q)
		b.c.append(col)
		b.u.append((GRAIN + ((q - at) * 0.32).clampf(-22.0, 22.0)) / ROCK.get_size())
	for i in range(1, pts.size() - 1):
		b.i.append_array([n, n + i, n + i + 1])
