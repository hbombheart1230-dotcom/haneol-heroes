class_name SteelTrapMesh
extends RefCounted
## 이만주 쇠덫의 몸 (12-24 사용자 "이만주 덫도 후져" — 납작한 줄 왕관 대신): 두께 있는 쇠를 셈으로 만든다. 두 턱(반쪽 쇠테 + 톱니) · 가운데 밟는 판 ·
## 십자 받침 · 양쪽 판 용수철(다물리면 솟는다). 게임 화면처럼 비스듬히 내려다본 꼴로 눌러, 면마다 빛을 받고 붓 먹선(굵기가 들쭉날쭉)을
## 두른 세모 묶음이 된다. 쇠는 어두운 먹빛에 녹 자국, 갈린 톱니 끝만 밝다 (메인 12-24 '너무 깨끗하고 푸른 만화 같다').
## 자리 x 오른쪽 · y 화면 앞 · z 위, 테 반지름 = 1. 벌어진 정도를 STEPS로 나눠 한 번 만든 묶음을 모든 덫이 함께 쓴다 (다시 셈하지 않음).

const STEPS := 14
const FLAT := 0.12  ## 벌어진 각 (라디안)
const SHUT := 1.15  ## 다물린 각 — 똑바로 서지 않고 사이에 다리가 든다
const EYE := Vector3(0.0, 0.83, 0.56)
const LIGHT := Vector3(-0.502, 0.15, 0.852)
const EDGE := Vector3(0.02, 0.045, 0.02)  ## 먹선 굵기: 가장 가는 데 · 들쭉날쭉 · 아래쪽에 더
const INK := Color(0.04, 0.035, 0.04)
const RUST: Array[Color] = [Color(0.41, 0.22, 0.12), Color(0.28, 0.165, 0.11)]
const SNOW := Color(0.84, 0.865, 0.88)
const RAMP: Array[Color] = [Color(0.05, 0.05, 0.055), Color(0.15, 0.15, 0.157), Color(0.34, 0.335, 0.33), Color(0.7, 0.685, 0.65)]
const RAMP_AT := [0.0, 0.35, 0.7, 1.0]

enum Part { BACK, FRONT }

static var _made := {}


## 순수: 벌어진 몫(1 = 활짝, 0 = 다물림)의 칸.
static func step_of(open: float) -> int:
	return roundi(clampf(1.0 - open, 0.0, 1.0) * STEPS)


## {pts, cols} 세모 묶음. BACK = 받침 + 뒤턱, FRONT = 앞턱. snowy = 땅에 숨은 것 (턱 위에 눈).
static func part(which: int, open: float, snowy: bool = false) -> Dictionary:
	var at := step_of(open)
	var key := at * 4 + which * 2 + int(snowy)
	if not _made.has(key):
		_made[key] = _build(which, lerpf(FLAT, SHUT, float(at) / STEPS), 0.45 if snowy else 0.0)
	return _made[key]


static func draw(on: CanvasItem, which: int, open: float, r: float, snowy: bool = false) -> void:
	var m := part(which, open, snowy)
	var id := on.get_canvas_item()
	RenderingServer.canvas_item_add_set_transform(id, Transform2D(0.0, Vector2(r, r), 0.0, Vector2.ZERO))
	RenderingServer.canvas_item_add_triangle_array(id, m["idx"], m["pts"], m["cols"])
	RenderingServer.canvas_item_add_set_transform(id, Transform2D.IDENTITY)


static func flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.y * EYE.z - p.z * EYE.y)


static func _build(which: int, th: float, snowy: float) -> Dictionary:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	if which == Part.BACK:
		_emit(_base((th - FLAT) / (SHUT - FLAT)), pts, cols)
		_emit(_jaw(-1.0, th, snowy), pts, cols)
	else:
		_emit(_jaw(1.0, th, snowy), pts, cols)
	return {"pts": pts, "cols": cols, "idx": PackedInt32Array(range(pts.size()))}


## 먼 면부터: 먹 테를 먼저 다 깔고 그 위에 면.
static func _emit(faces: Array, pts: PackedVector2Array, cols: PackedColorArray) -> void:
	var seen := faces.filter(func(f: Dictionary) -> bool: return (f["n"] as Vector3).dot(EYE) > 0.0)
	seen.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["far"] < b["far"])
	for ink: bool in [true, false]:
		for f: Dictionary in seen:
			var q := PackedVector2Array()
			var mid := Vector2.ZERO
			for p: Vector3 in f["q"]:
				q.append(flat(p))
				mid += flat(p) / f["q"].size()
			if ink:
				for i in q.size():
					var way := q[i] - mid
					q[i] += way.normalized() * (EDGE.x + EDGE.y * _noise(int(f["k"]) * 7 + i, 5) + (EDGE.z if way.y > 0.0 else 0.0))
				for i in range(1, q.size() - 1):
					pts.append_array([q[0], q[i], q[i + 1]])
					cols.append_array([INK, INK, INK])
				continue
			var rim := PackedColorArray()  # 귀퉁이마다 다른 빛과 녹 (붓으로 얼룩지게 칠한 쇠)
			for i in q.size():
				rim.append(_paint(f, i, (q[i] - mid).y))
			var c := _paint(f, -1, 0.0)
			for i in q.size():
				var j := (i + 1) % q.size()
				pts.append_array([mid, q[i], q[j]])
				cols.append_array([c, rim[i], rim[j]])


## 면 f의 귀퉁이 i 빛깔 (-1 = 가운데). 아래로 갈수록 어둡고, 톱니 끝(셋째 점)은 갈려서 밝다.
static func _paint(f: Dictionary, i: int, low: float) -> Color:
	if f["snow"]:
		return SNOW.darkened(clampf(low * 0.6, 0.0, 0.2))
	var k := int(f["k"]) * 5 + i
	var c := ramp(float(f["s"]) - low * 0.9 + (0.16 * (_noise(k, 7) - 0.5) if i >= 0 else 0.0))
	if f["q"].size() == 3 and i == 2:
		return c.lerp(RAMP[3], 0.75)
	return c.lerp(RUST[k & 1], 0.6) if i >= 0 and _noise(k, 3) < 0.4 else c


static func _face(out: Array, q: Array, inside: Vector3, k: int, snowy: float, more: float) -> void:
	var c := Vector3.ZERO
	for p: Vector3 in q:
		c += p / q.size()
	var o: Vector3 = q[0]
	var n: Vector3 = ((q[1] as Vector3) - o).cross((q[2] as Vector3) - o).normalized()
	if n.dot(c - inside) < 0.0:
		n = -n
	out.append({"q": q, "n": n, "far": c.dot(EYE), "k": k, "s": 0.1 + 0.7 * pow(maxf(n.dot(LIGHT), 0.0), 1.3) + more * 0.6,
		"snow": n.z > 0.7 and _noise(k, 2) < snowy})


## 네모 마디 하나 (양 끝 네 점씩).
static func _block(out: Array, a: Array, b: Array, k: int, snowy: float = 0.0) -> void:
	var mid := Vector3.ZERO
	for i in 4:
		mid += (a[i] + b[i]) / 8.0
	for i in 4:
		_face(out, [a[i], a[(i + 1) % 4], b[(i + 1) % 4], b[i]], mid, k, snowy, 0.0)
	_face(out, a, mid, k, snowy, 0.0)
	_face(out, b, mid, k, snowy, 0.0)


## 턱의 점: 누운 자리(x, 바깥 s, 높이 z)를 경첩 둘레로 세운다.
static func _hinge(x: float, s: float, z: float, side: float, th: float) -> Vector3:
	return Vector3(x, side * (s * cos(th) - z * sin(th)), s * sin(th) + z * cos(th) + 0.07)


static func _jaw(side: float, th: float, snowy: float) -> Array:
	const N := 12
	const TEETH := 7
	var out := []
	var cut := func(i: int) -> Array:
		var a := PI * i / N
		var sec := []
		for v: Vector2 in [Vector2(-0.075, -0.06), Vector2(0.075, -0.06), Vector2(0.075, 0.06), Vector2(-0.075, 0.06)]:
			sec.append(_hinge(cos(a) * (1.0 + v.x), sin(a) * (1.0 + v.x), v.y, side, th))
		return sec
	for i in N:
		_block(out, cut.call(i), cut.call(i + 1), i + (40 if side > 0.0 else 0), snowy)
	for i in TEETH:  # 두 턱의 이가 엇갈려 맞물린다
		var a := PI * (i + 0.5 + 0.22 * side) / TEETH
		var way := Vector2(cos(a), sin(a))
		var along := way.orthogonal()
		var root := []
		var mid := Vector3.ZERO
		for v: Vector2 in [Vector2(-0.12, -0.055), Vector2(0.12, -0.055), Vector2(0.12, 0.055), Vector2(-0.12, 0.055)]:
			var q := way * (1.0 + v.y) + along * v.x
			root.append(_hinge(q.x, q.y, 0.06, side, th))
			mid += root[-1] / 5.0
		var tip := _hinge(way.x * 0.97, way.y * 0.97, 0.48 + 0.1 * way.y, side, th)
		mid += tip / 5.0
		for j in 4:
			_face(out, [root[j], root[(j + 1) % 4], tip], mid, i * 3 + j, 0.0, 0.16)
	return out


static func _bar(out: Array, a: Vector3, b: Vector3, w: float, t: float, k: int) -> void:
	var s := Vector3(0, 0, 1).cross((b - a).normalized()).normalized()
	var u := (b - a).normalized().cross(s)
	var end := func(p: Vector3) -> Array:
		return [p - s * w - u * t, p + s * w - u * t, p + s * w + u * t, p - s * w + u * t]
	_block(out, end.call(a), end.call(b), k)


static func _base(shut: float) -> Array:
	var out := []
	_bar(out, Vector3(-1.75, 0, 0.03), Vector3(1.75, 0, 0.03), 0.1, 0.03, 3)
	_bar(out, Vector3(0, -0.8, 0.03), Vector3(0, 0.8, 0.03), 0.08, 0.03, 4)
	for s: float in [-1.0, 1.0]:
		_bar(out, Vector3(s * 1.8, 0, 0.08), Vector3(s * 1.06, 0, 0.14 + 0.34 * shut), 0.13, 0.035, 6 + int(s))
		_bar(out, Vector3(s * 1.02, -0.13, 0.05), Vector3(s * 1.02, 0.13, 0.05), 0.05, 0.12, 9 + int(s))
	var pan := []
	for i in 8:
		pan.append(Vector3(0.3 * cos(TAU * i / 8.0), 0.3 * sin(TAU * i / 8.0), 0.12 - 0.05 * shut))
	_face(out, pan, Vector3.ZERO, 9, 0.0, 0.1)
	return out


static func ramp(t: float) -> Color:
	t = clampf(t, 0.0, 1.0)
	for i in 3:
		if t <= float(RAMP_AT[i + 1]):
			return RAMP[i].lerp(RAMP[i + 1], (t - float(RAMP_AT[i])) / (float(RAMP_AT[i + 1]) - float(RAMP_AT[i])))
	return RAMP[3]


static func _noise(k: int, salt: int) -> float:
	return fposmod(sin(k * 12.9898 + salt * 78.233) * 43758.5453, 1.0)
