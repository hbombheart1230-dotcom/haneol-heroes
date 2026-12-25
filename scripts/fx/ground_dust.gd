class_name GroundDust
extends Node2D
## 갈라진 땅이 벌컥 벌어질 때 금 가에서 바깥으로 한 번 쓸리는 흙먼지 (12-26 메인: 똑같은 갈색 돌 수십 개가 적과 체력 줄을 덮던 것을 대신한다).
## 땅 조각은 따로 그리지 않는다: 칠한 판은 떡 덩이로, 앞변만 그린 판은 나룻배로 보였다. 솟는 힘은 금 자체가 낸다 (QuakeEarthFx.kick · heave).
## 땅 그림의 자식이라 적·영웅 몸 아래. 그리기 하나.

const TIME := 0.42
const MOST := 6      ## 한 번 쓰는 동안 나오는 수의 끝
const ART := preload("res://assets/vfx/enemy/element/earth_dust.png")
const PUFF := Color(1.0, 0.93, 0.8, 0.75)

var made := 0
var _list: Array[Dictionary] = []  # {at, out, r, t}


## at(이 노드 안 자리)에서 out(바깥쪽)으로 너비 r(px)짜리 한 번. MOST를 넘으면 안 나온다.
func pop(at: Vector2, out: Vector2, r: float) -> void:
	if made >= MOST:
		return
	made += 1
	_list.append({"at": at, "out": out.normalized(), "r": r, "t": 0.0})
	queue_redraw()


func live() -> int:
	return _list.size()


func _process(delta: float) -> void:
	if _list.is_empty():
		return
	for s in _list:
		s["t"] = float(s["t"]) + delta
	_list = _list.filter(func(s: Dictionary) -> bool: return float(s["t"]) < TIME)
	queue_redraw()


func _draw() -> void:
	var p := PackedVector2Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var idx := PackedInt32Array()
	for s in _list:
		var k := clampf(float(s["t"]) / TIME, 0.0, 1.0)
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
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, p, c, u, PackedInt32Array(), PackedFloat32Array(), ART.get_rid())
