class_name PowderJarMesh
extends RefCounted
## 화약 항아리의 그물 (PowderJarFx, 30): 돌려 빚은 옹기 겉을 금 따라 조각으로 나눠 둔 것 하나 (온전할 때도, 깨질 때도 같은 그물 — 셰이더가 움직인다),
## 불의 혀, 낮은 연기 덩이. 한 번만 만들어 판을 넘어 쥔다. 점에 담는 것은 셰이더 머리말에.

## 옹기 옆모습 (반지름, 높이): 밑 → 배 → 목 → 입술 → 마개.
const SIDE: Array[Vector2] = [Vector2(0, -0.92), Vector2(0.50, -0.92), Vector2(0.72, -0.62), Vector2(0.93, -0.20), Vector2(1.0, 0.15), Vector2(0.90, 0.45),
	Vector2(0.64, 0.70), Vector2(0.45, 0.82), Vector2(0.44, 0.96), Vector2(0.68, 1.05), Vector2(0.66, 1.17), Vector2(0.44, 1.15), Vector2(0.0, 1.25)]
const PLUG := 11  ## 이 줄부터 마개
const ROUND := 18
const PARTS := 13
const WALL := 0.10  ## 옹기 두께
const TONGUES := 17
const PUFFS := 11
const STEPS := 9
const FAR := AABB(Vector3(-900, -900, -1), Vector3(1800, 1800, 2))

enum Kind { SHADOW, INK, OUT, IN, EDGE, PLUG }

static var _jar: ArrayMesh
static var _shade: ArrayMesh
static var _parts := PackedVector4Array()
static var _fire: ArrayMesh
static var _smoke: ArrayMesh
static var _quad: ArrayMesh


## 깊이를 안 재는 2D라 밑에서 입 쪽으로 그린다: 나는 동안 입이 늘 이쪽을 본다 (PowderJarFx.tumble).
static func jar() -> ArrayMesh:
	_ready_jar()
	return _jar


## 땅 그늘만 (같은 셰이더, 몸 아래에 따로).
static func shade() -> ArrayMesh:
	_ready_jar()
	return _shade


## 조각마다 가운데 (옹기 자리)와 제비.
static func parts() -> PackedVector4Array:
	_ready_jar()
	return _parts


static func _ready_jar() -> void:
	if _jar != null:
		return
	var grid: Array = []  # 줄마다 점 {p, n}
	var turn: Array[Vector2] = []  # 옆모습 점마다 면이 보는 쪽 (반지름, 높이)
	for i in SIDE.size():
		var a: Vector2 = (SIDE[i] - SIDE[i - 1]) if i > 0 else Vector2(1, 0)
		var b: Vector2 = (SIDE[i + 1] - SIDE[i]) if i < SIDE.size() - 1 else Vector2(-1, 0.1)
		turn.append((Vector2(a.y, -a.x).normalized() + Vector2(b.y, -b.x).normalized()).normalized())
	for i in SIDE.size():
		var row := []
		var bend := 0.3 if i > 1 and i < 6 else 0.0  # 배의 점만 흔들어 금이 곧지 않게
		for j in ROUND:
			var v := clampf(i + VfxRng.range_f(-bend, bend), 0.0, SIDE.size() - 1.0)
			var u := TAU * (j + VfxRng.range_f(-bend, bend)) / ROUND
			var k := mini(int(v), SIDE.size() - 2)
			var s := SIDE[k].lerp(SIDE[k + 1], v - k)
			var n := turn[k].lerp(turn[k + 1], v - k).normalized()
			row.append({"p": Vector3(cos(u) * s.x, sin(u) * s.x, s.y), "n": Vector3(cos(u) * n.x, sin(u) * n.x, n.y)})
		grid.append(row)
	var seeds: Array[Vector3] = []
	for i in PARTS:  # 배에 여섯, 밑에 넷, 어깨와 목에 셋
		var tier := 0 if i < 6 else (1 if i < 10 else 2)
		var many: int = [6, 4, 3][tier]
		var first: int = [0, 6, 10][tier]
		var high: float = [0.12, -0.72, 0.78][tier]
		var a := TAU * ((i - first) + VfxRng.range_f(-0.25, 0.25) + 0.5 * tier) / many
		var r: float = [0.98, 0.6, 0.62][tier]
		seeds.append(Vector3(cos(a) * r, sin(a) * r, high + VfxRng.range_f(-0.08, 0.08)))
	var tris := []  # {v: 점 셋, id, plug, row}
	for i in SIDE.size() - 1:
		for j in ROUND:
			var q := [Vector2i(i, j), Vector2i(i, (j + 1) % ROUND), Vector2i(i + 1, (j + 1) % ROUND), Vector2i(i + 1, j)]
			for t: Array in [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]:
				var mid := Vector3.ZERO
				for c: Vector2i in t:
					mid += grid[c.x][c.y]["p"] / 3.0
				if (t[1] as Vector2i).x == (t[2] as Vector2i).x and SIDE[t[1].x].x <= 0.0 or (t[0] as Vector2i).x == (t[1] as Vector2i).x and SIDE[t[0].x].x <= 0.0:
					continue  # 한 점으로 모인 줄의 빈 세모
				var best := 0
				for s in seeds.size():
					if mid.distance_squared_to(seeds[s]) < mid.distance_squared_to(seeds[best]):
						best = s
				tris.append({"v": t, "id": best, "plug": i >= PLUG, "z": mid.z})
	_parts.resize(16)
	var count := PackedInt32Array()
	count.resize(16)
	for t: Dictionary in tris:
		if not t["plug"]:
			for c: Vector2i in t["v"]:
				var p: Vector3 = grid[c.x][c.y]["p"]
				_parts[t["id"]] += Vector4(p.x, p.y, p.z, 0.0)
				count[t["id"]] += 1
	for i in PARTS:
		_parts[i] /= float(maxi(count[i], 1))
		_parts[i].w = fposmod(i * 0.618 + 0.13, 1.0)
	tris.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["z"] < b["z"])
	_jar = _build(tris, grid)
	var low := _Bag.new()
	for i in PARTS:
		low.quad(i * 8 + Kind.SHADOW)
	_shade = low.commit()


static func _build(tris: Array, grid: Array) -> ArrayMesh:
	var m := _Bag.new()
	for t: Dictionary in tris:
		m.tri(t, grid, Kind.INK, 0.0)
	for t: Dictionary in tris:
		if not t["plug"]:
			m.tri(t, grid, Kind.IN, WALL)
	var sides := {}  # 변 → 그 변을 쓰는 조각들
	for t: Dictionary in tris:
		for k in 3:
			var a: Vector2i = t["v"][k]
			var b: Vector2i = t["v"][(k + 1) % 3]
			var key: Array = [a, b] if a < b else [b, a]
			sides[key] = (sides.get(key, []) as Array) + ([] if t["plug"] else [t["id"]])
	for key: Array in sides:
		var who: Array = sides[key]
		if who.size() == 1 or (who.size() == 2 and who[0] != who[1]):
			for id: int in who:
				m.wall(id, grid[key[0].x][key[0].y], grid[key[1].x][key[1].y], Vector3(_parts[id].x, _parts[id].y, _parts[id].z))
	for t: Dictionary in tris:
		m.tri(t, grid, Kind.PLUG if t["plug"] else Kind.OUT, 0.0)
	return m.commit()


## 불의 혀: 뒤(위쪽)부터 앞으로.
static func fire() -> ArrayMesh:
	if _fire == null:
		var all: Array[Color] = []
		for i in TONGUES:
			all.append(Color(fposmod((i + VfxRng.range_f(-0.35, 0.35)) / TONGUES, 1.0), VfxRng.range_f(0.3, 1.0) if i % 3 else VfxRng.range_f(0.85, 1.0),
				VfxRng.range_f(0.35, 1.0), VfxRng.range_f(0.6, 1.0)))
		all.sort_custom(func(x: Color, y: Color) -> bool: return sin(x.r * TAU) < sin(y.r * TAU))
		var m := _Bag.new()
		for c in all:
			for k in STEPS:
				for u: float in [-1.0, 1.0]:
					m.point(Vector2.ZERO, Vector2(u, float(k) / (STEPS - 1)), c)
				if k > 0:
					var v := m.p.size()
					m.i.append_array([v - 4, v - 3, v - 2, v - 3, v - 1, v - 2])
		_fire = m.commit()
	return _fire


static func smoke() -> ArrayMesh:
	if _smoke == null:
		var all: Array[Color] = []
		for i in PUFFS:
			all.append(Color(fposmod(i * 0.382 + VfxRng.range_f(-0.05, 0.05), 1.0), sqrt((i + 0.5) / PUFFS), VfxRng.f(), VfxRng.f()))
		all.sort_custom(func(x: Color, y: Color) -> bool: return sin(x.r * TAU) * x.g < sin(y.r * TAU) * y.g)
		var m := _Bag.new()
		for c in all:
			var v := m.p.size()
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				m.point(Vector2.ZERO, q, c)
			m.i.append_array([v, v + 1, v + 2, v, v + 2, v + 3])
		_smoke = m.commit()
	return _smoke


## 네모 하나 (심지 불).
static func quad() -> ArrayMesh:
	if _quad == null:
		var m := _Bag.new()
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			m.point(q, q, Color.WHITE)
		m.i.append_array([0, 1, 2, 0, 2, 3])
		_quad = m.commit()
	return _quad


class _Bag:
	var p := PackedVector2Array()
	var u := PackedVector2Array()
	var c := PackedColorArray()
	var i := PackedInt32Array()
	var _seen := {}

	func point(at: Vector2, uv: Vector2, col: Color) -> void:
		p.append(at)
		u.append(uv)
		c.append(col)

	func solid(at: Vector3, n: Vector3, code: int) -> void:
		point(Vector2(at.x, at.y), Vector2(at.z, code), Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5, 1.0))

	func quad(code: int) -> void:
		var v := p.size()
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			solid(Vector3(q.x, q.y, 0), Vector3.UP, code)
		i.append_array([v, v + 1, v + 2, v, v + 2, v + 3])

	func tri(t: Dictionary, grid: Array, kind: int, deep: float) -> void:
		var code := int(t["id"]) * 8 + kind
		for at: Vector2i in t["v"]:
			var key := [at, code]
			if not _seen.has(key):
				_seen[key] = p.size()
				var g: Dictionary = grid[at.x][at.y]
				solid(g["p"] - g["n"] * deep, -g["n"] if deep > 0.0 else g["n"], code)
			i.append(_seen[key])

	## 깨진 면: 겉 변에서 속 변까지.
	func wall(id: int, a: Dictionary, b: Dictionary, mid: Vector3) -> void:
		var n := ((b["p"] as Vector3) - (a["p"] as Vector3)).cross(a["n"] as Vector3).normalized()
		if n.dot(((a["p"] as Vector3) + (b["p"] as Vector3)) * 0.5 - mid) < 0.0:
			n = -n
		var v := p.size()
		for q: Vector3 in [a["p"], b["p"], b["p"] - b["n"] * WALL, a["p"] - a["n"] * WALL]:
			solid(q, n, id * 8 + Kind.EDGE)
		i.append_array([v, v + 1, v + 2, v, v + 2, v + 3])

	func commit() -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = p
		arr[Mesh.ARRAY_TEX_UV] = u
		arr[Mesh.ARRAY_COLOR] = c
		arr[Mesh.ARRAY_INDEX] = i
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		m.custom_aabb = FAR
		return m
