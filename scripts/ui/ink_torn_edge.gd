class_name InkTornEdge
extends RefCounted
## 그림 끝에서 곧게 잘린 몸을 붓으로 쓸다 만 것처럼 끝낸다 (12-28 출시 눈 확인: 등장 그림의 곧은 잘림).
## 잘린 변(BossIntroData.cut) 쪽 띠만 잔 가닥으로 나눠, 가닥마다 다른 자리에서 먹으로 짙어지다 끊긴다. 닿지 않은 변과 가운데는 그대로.
## 그림을 고치지도 셰이더를 쓰지도 않는다: 꼭짓점 색(먹색·투명도)만 다른 같은 그림의 그물. 난수 없음 (씨앗에서 셈).

## BossIntroData.cut의 칸.
const LEFT := 1
const TOP := 2
const RIGHT := 4
const BOTTOM := 8
## 변 하나를 나누는 가닥 수.
const STRANDS := 128
## 위·아래는 좌우보다 얕게 (얼굴이 위에 가깝다).
const TOP_K := 0.6

static var _cache := {}


## 0~1 네모 그물 (UV = 자리). cut = 잘린 변, depth = 번지는 깊이 (그림 폭 비율).
static func mesh_of(cut: int, depth: float, seed_: int) -> ArrayMesh:
	var key := [cut, depth, seed_]
	if not _cache.has(key):
		_cache[key] = _build(cut, depth, seed_)
	return _cache[key]


## 번지는 띠의 칸 수: 좌우 · 위아래.
static func bands(depth: float) -> Vector2i:
	return Vector2i(clampi(roundi(STRANDS * depth), 2, STRANDS / 2), clampi(roundi(STRANDS * depth * TOP_K), 2, STRANDS / 2))


## 그물 칸 (x, y)의 [먹 밝기, 투명도]: 잘린 변마다의 값을 곱한다. 바로 끝은 투명도 0, 띠 안쪽 끝부터 둘 다 1.
static func tone(cut: int, n: Vector2i, seed_: int, x: int, y: int) -> Vector2:
	var out := Vector2.ONE
	for side: Array in [[LEFT, x, y, n.x], [TOP, y, x, n.y], [RIGHT, STRANDS - x, y, n.x], [BOTTOM, STRANDS - y, x, n.y]]:
		if cut & int(side[0]) == 0 or int(side[1]) >= int(side[3]):
			continue
		var t := float(side[1]) / float(side[3])
		var s := int(side[2])
		var sd := seed_ * 31 + int(side[0]) * 977
		var end := 0.06 + 0.52 * _wave(sd, s, 23) + 0.22 * _wave(sd + 3, s, 7) + 0.16 * _hash(sd + 5, s)  # 이 가닥이 끊기는 자리: 큰 굴곡 + 작은 굴곡 + 털
		out.y *= smoothstep(end * 0.62, end, t) if t > 0.0 else 0.0
		out.x *= lerpf(0.1, 1.0, smoothstep(end * 0.75, minf(end * 1.35 + 0.04, 1.0), t))  # 끊기기 바로 앞에서 먹으로 짙어진다
	return out


static func _wave(sd: int, s: int, span: int) -> float:
	return lerpf(_hash(sd, s / span), _hash(sd, s / span + 1), smoothstep(0.0, 1.0, float(s % span) / span))


static func _hash(a: int, b: int) -> float:
	return fposmod(sin(a * 12.9898 + b * 78.233) * 43758.5453, 1.0)


static func _build(cut: int, depth: float, seed_: int) -> ArrayMesh:
	var n := bands(depth)
	var x0 := n.x if cut & LEFT else 0
	var y0 := n.y if cut & TOP else 0
	var x1 := STRANDS - n.x if cut & RIGHT else STRANDS
	var y1 := STRANDS - n.y if cut & BOTTOM else STRANDS
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var at := {}
	var add := func(x: int, y: int) -> int:
		var k := y * (STRANDS + 1) + x
		if not at.has(k):
			at[k] = pts.size()
			var c := tone(cut, n, seed_, x, y)
			pts.append(Vector2(x, y) / STRANDS)
			cols.append(Color(c.x, c.x, c.x, c.y))
		return at[k]
	var quad := func(ax: int, ay: int, bx: int, by: int) -> void:
		var q := [add.call(ax, ay), add.call(bx, ay), add.call(bx, by), add.call(ax, by)]
		idx.append_array(PackedInt32Array([q[0], q[1], q[2], q[0], q[2], q[3]]))
	quad.call(x0, y0, x1, y1)  # 가운데는 한 장
	for y in STRANDS:
		for x in STRANDS:
			if x < x0 or x >= x1 or y < y0 or y >= y1:
				quad.call(x, y, x + 1, y + 1)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = pts
	a[Mesh.ARRAY_TEX_UV] = pts
	a[Mesh.ARRAY_COLOR] = cols
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m
