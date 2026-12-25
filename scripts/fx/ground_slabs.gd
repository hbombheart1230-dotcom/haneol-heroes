class_name GroundSlabs
extends Node2D
## 들리는 땅 (12-26 메인: 똑같은 갈색 돌 수십 개가 적과 체력 줄을 덮던 것을 대신한다): 갈라진 틈 가의 땅이 큰 판 몇 장으로 LIFE초 동안 그 자리에서 들렸다 도로 앉는다.
## 판은 제 색을 칠하지 않는다 (칠한 판은 바닥에 얹은 떡 덩이로 보였다): 바닥이 그대로 보이고, 들린 앞변 밑의 어둠 · 깨진 옆면 · 턱의 빛만 그린다 (번지는 땅과 같은 말).
## 작은 부스러기 대신 판마다 흙먼지 한 번이 바깥으로 쓸린다. 땅 그림(QuakeEarthFx)의 자식이라 모두 적·영웅 몸 아래. 그리기 둘 (먼지 한 묶음, 판 한 묶음).

const LIFE := 0.25   ## 솟았다 떨어지는 시간 (초)
const DUST := 0.42   ## 흙먼지가 쓸리는 시간
const MOST := 6      ## 한 번 쓰는 동안 나오는 조각 수의 끝
const FLAT := 0.56   ## 땅에 누운 판: 세로를 이만큼
const TALL := 0.72   ## 앞변이 들리는 높이 (반지름의 몫)
const DUST_ART := preload("res://assets/vfx/enemy/element/earth_dust.png")
const PIT := Color(0.075, 0.045, 0.028)   ## 틈과 들린 판 밑
const SOIL := Color(0.36, 0.215, 0.12)    ## 깨진 옆면의 위쪽
const LIP := Color(0.86, 0.68, 0.42)      ## 턱이 받는 빛
const SHINE := Color(1.0, 0.86, 0.56, 0.2)  ## 들린 윗면이 받는 빛 (바닥 위에 엷게)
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
	var b := {"p": PackedVector2Array(), "c": PackedColorArray(), "i": PackedInt32Array()}
	for s in _list:
		if float(s["t"]) < LIFE:
			_slab(b, s)
	if not b.i.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), b.i, b.p, b.c)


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


## 판 하나: 뒷변은 땅에 붙고 앞변(아래)이 들린다. 둘레의 틈 → 엷은 빛 → 앞변 밑의 옆면 → 턱.
func _slab(b: Dictionary, s: Dictionary) -> void:
	var up := lift(float(s["t"]))
	var r: float = s["r"]
	var lie := PackedVector2Array()
	var top := PackedVector2Array()
	for q: Vector2 in s["pts"]:
		var at: Vector2 = s["at"] + Vector2(q.x, q.y * FLAT) * r
		lie.append(at)
		top.append(at - Vector2(0, up * r * TALL * clampf(0.5 + 0.5 * q.y, 0.0, 1.0)))
	var gap := Color(PIT, 0.85 * minf(up * 3.0, 1.0))
	var shine := Color(SHINE, SHINE.a * up)
	var n := lie.size()
	for i in n:  # 둘레의 틈
		var j := (i + 1) % n
		var o := (lie[j] - lie[i]).orthogonal().normalized() * 2.4
		_quad(b, lie[i] - o, lie[j] - o, lie[j] + o, lie[i] + o, gap, gap)
	for i in range(1, n - 1):
		_quad(b, top[0], top[i], top[i + 1], top[0], shine, shine)
	for i in n:
		var j := (i + 1) % n
		if lie[i].x <= lie[j].x:  # 점은 시계 방향 (화면): 왼쪽으로 가는 변만 앞(아래)을 본다
			continue
		_quad(b, top[i], top[j], lie[j], lie[i], SOIL, PIT)
		var edge := Vector2(0, 2.6 * minf(up * 2.0, 1.0))
		_quad(b, top[i] - edge, top[j] - edge, top[j], top[i], LIP, LIP)


## 네모 하나 (앞 둘은 near 색, 뒤 둘은 far 색).
func _quad(b: Dictionary, p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, near: Color, far: Color) -> void:
	var n: int = b.p.size()
	b.p.append_array([p0, p1, p2, p3])
	b.c.append_array([near, near, far, far])
	b.i.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
