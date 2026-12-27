class_name RisingRockMesh
extends RefCounted
## 솟는 바위의 그물 (33): 적 발밑의 금 하나에서 높이가 다른 쐐기 조각들이 부챗살처럼 벌어져 솟고, 낮은 조각 하나가 발밑을 받친다.
## 조각 = 밑이 넓고 위가 좁은 쐐기, 옆선은 서너 번 꺾이고 꺾인 면 셋이 밝기로 갈린다 (칼날 → 널빤지로 읽히던 것을 바꿨다, 메인 12-27).
## 그물 하나라 조각이 몇이든 그리기는 하나. 순수 (시험).

const MOST := 210.0   ## 대장의 키 (이보다 커도 바위는 안 큰다)
const SMALL := 0.8    ## 졸병·중장에게도 바위의 키는 대장에게 솟는 키의 이 몫보다 작지 않다 (메인 12-26)
const WIDE := 0.62    ## 땅에서 한쪽 폭 = 키의 이 몫 (WIDE_MOST와 맞는 자리까지)
const WIDE_MOST := 124.0

## 조각마다 [밑동 가운데, 밑동 반 폭 (한쪽 폭의 몫), 높이 (키의 몫), 바깥으로 눕는 몫, 발밑보다 앞 (px)]. 뒤의 것부터 그린다.
const SHARDS := [[0.30, 0.46, 1.0, 0.34, 0.0], [-0.44, 0.42, 0.7, -0.36, 4.0], [0.66, 0.30, 0.5, 0.7, 12.0], [-0.12, 0.66, 0.36, -0.1, 28.0]]
## 쐐기의 바깥 선 (옆 -1~1, 높이 0~1), 이어서 마루와 모서리 금의 점 셋.
const SHAPE := [
	Vector2(-1.0, 0.0), Vector2(-0.8, 0.2), Vector2(-0.72, 0.46), Vector2(-0.4, 0.72), Vector2(-0.3, 0.94), Vector2(0.12, 1.0),
	Vector2(0.34, 0.8), Vector2(0.46, 0.62), Vector2(0.8, 0.4), Vector2(0.8, 0.16), Vector2(1.0, 0.0),
	Vector2(0.1, 0.6), Vector2(-0.08, 0.3), Vector2(0.14, 0.0)]
const RIM := 10  ## SHAPE의 처음 이만큼 + 1점이 바깥 선
const FACES := [[0, 1, 2, 3, 4, 11, 12, 13], [4, 5, 6, 7, 8, 11], [11, 8, 9, 10, 13, 12]]
const LIGHT := [[1.1, 0.8, 0.56], [0.6, 1.14, 0.84]]  ## 면의 밝기 (오른쪽으로 누운 조각, 왼쪽으로 누운 조각): 빛은 늘 왼쪽 위
const EDGES := [[4, 11], [11, 12], [12, 13], [11, 8]]  ## 면이 꺾이는 모서리: 먹금
const LINE := 6.0     ## 면이 꺾이는 먹금의 굵기 (px)
const RIM_LINE := 11.0  ## 바깥 먹선: 곧은 변이 도형으로 읽히던 것을 붓이 끊기며 덮는다 (메인 12-27)
const STEP := 11.0    ## 변을 이 길이마다 잘게 꺾어
const CHIP := 2.4     ## 이만큼씩 깨진 돌처럼 들쭉날쭉하게 (px)
const PALE := 2.0     ## 밝기 자리에 이 값이면 밝은 테, INKED면 먹금 (셰이더). 안쪽 자리는 획의 가로 (-1 ~ 1)
const INKED := -1.0
const SUN := Vector2(-0.5, -0.86)  ## 빛이 오는 쪽
const JITTER := 0.05  ## 점마다 흔들리는 몫


class Shard:
	var pts: PackedVector2Array  ## 다 솟았을 때의 점들 (발밑이 원점, SHAPE의 차례)
	var base: float  ## 밑동의 세로 자리
	var start := 0.0  ## 솟기 시작하는 때 (초)
	var high: float
	var right: bool  ## 오른쪽으로 눕는다
	var chips := {}  ## 두 점 사이의 깨진 변 (앞 번호 × 100 + 뒤 번호 → 사이의 점들): 맞닿은 면 둘이 같은 변을 쓴다

	## k배로 줄이고 키 1px마다 lean만큼 더 눕혀 off에 옮긴다. sec초 뒤에 솟는다.
	func moved(k: float, off: Vector2, sec: float, lean: float) -> Shard:
		var skew := Transform2D(Vector2(k, 0.0), Vector2(-lean * k, k), off + Vector2(lean * k * base, 0.0))
		pts = skew * pts
		for key: int in chips:
			chips[key] = skew * (chips[key] as PackedVector2Array)
		base = base * k + off.y
		high *= k
		start = sec
		return self

	## i에서 j까지의 변 (j는 뺀다).
	func edge(i: int, j: int) -> PackedVector2Array:
		var a := mini(i, j)
		var b := maxi(i, j)
		var out: PackedVector2Array = PackedVector2Array([pts[a]])
		out.append_array(chips.get(a * 100 + b, PackedVector2Array()))
		if i > j:
			out.append(pts[b])
			out.reverse()
			out.remove_at(out.size() - 1)
		return out


## high = 적의 키, p_hold = 맞는 자리의 끝 (땅의 밑동은 이 안), p_side = 큰 조각이 서는 쪽.
static func shards(high: float, p_hold := INF, p_side := 1.0, seed := 0) -> Array[Shard]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var big := maxf(minf(high, MOST), MOST * SMALL)
	var r := minf(minf(big * WIDE, WIDE_MOST), p_hold)
	var out: Array[Shard] = []
	for d: Array in SHARDS:
		var s := Shard.new()
		s.high = big * float(d[2])
		s.base = d[4]
		var way := signf(d[0])
		s.right = way * p_side > 0.0
		for i in SHAPE.size():
			var v: Vector2 = SHAPE[i]
			if v.y > 0.0 and v.y < 1.0:
				v += Vector2(rng.randf_range(-JITTER, JITTER), rng.randf_range(-JITTER, JITTER) * 0.5)
			var x := (float(d[0]) + v.x * way * float(d[1])) * r
			if v.y <= 0.0:
				x = clampf(x, -r, r)
			s.pts.append(Vector2((x + float(d[3]) * s.high * pow(v.y, 1.15)) * p_side, s.base - s.high * v.y))
		_chip(s, rng)
		out.append(s)
	return out


## 곁의 바위 둘 (밑동은 맞는 자리 안, 눕는 쪽으로 밖에 선다): [자리 (맞는 자리의 끝의 몫, x는 큰 조각 쪽이 +), 크기, 솟는 때, 눕는 쪽, 더 눕는 몫 (곧게 서면 몸들에 가려 안 보였다)]. 뒤의 것부터 그린다.
const BESIDE := [[Vector2(-0.46, -0.3), 0.6, 0.05, -1.0, 0.55], [Vector2(0.34, 0.32), 0.5, 0.1, 1.0, 0.45]]
const PICK := [0, 3]  ## 곁의 바위에 쓰는 조각 (큰 것과 발밑의 낮은 것)


## 적 발밑의 바위와 그 둘레 두 곳의 작은 바위: 발밑이 먼저, 둘레는 한 박자씩 뒤 (메인 12-28 "아직 주연이 아닙니다").
static func around(high: float, p_hold: float, p_side: float, seed: int) -> Array[Shard]:
	var out: Array[Shard] = []
	for i in BESIDE.size():
		var d: Array = BESIDE[i]
		var got := shards(high, p_hold, p_side * float(d[3]), seed + 1 + i)
		if i == 1:
			out.append_array(shards(high, p_hold, p_side, seed))  # 발밑의 큰 바위: 뒤의 것과 앞의 것 사이
		for k: int in PICK:
			out.append(got[k].moved(d[1], Vector2(d[0].x * p_side, d[0].y) * minf(p_hold, WIDE_MOST), d[2], p_side * float(d[3]) * float(d[4])))
	return out


## 변마다 잘게 깨뜨린다. 밑동의 변은 땅에 묻히니 그대로.
static func _chip(s: Shard, rng: RandomNumberGenerator) -> void:
	for f: Array in FACES:
		for k in f.size():
			var a: int = mini(f[k], f[(k + 1) % f.size()])
			var b: int = maxi(f[k], f[(k + 1) % f.size()])
			if s.chips.has(a * 100 + b) or (s.pts[a].y >= s.base - 0.1 and s.pts[b].y >= s.base - 0.1):
				continue
			var way := s.pts[b] - s.pts[a]
			var n := floori(way.length() / STEP)
			var mid := PackedVector2Array()
			for i in range(1, n):
				mid.append(s.pts[a] + way * ((i + rng.randf_range(-0.25, 0.25)) / n) + way.normalized().orthogonal() * rng.randf_range(-CHIP, CHIP))
			s.chips[a * 100 + b] = mid
	for f in FACES.size():
		var got := face(s, f)
		if Geometry2D.triangulate_polygon(got).size() != (got.size() - 2) * 3:
			s.chips = {}  # 드물게 잘게 깨진 변끼리 꼬이면 이 조각은 곧은 변으로 (꼬인 면은 구멍이 난다)
			return


class Buf:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var c0 := PackedFloat32Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()

	func add(s: Shard, face: PackedVector2Array, light: float) -> void:
		var at := v.size()
		for p in face:
			v.append(Vector3(p.x, s.base, 0.0))
			uv.append(Vector2(p.x, s.base))
			c0.append_array([0.0, light])
			col.append(Color(s.start, s.high / BrokenGroundFx.TOP, 1.0, clampf((s.base - p.y) / s.high, 0.0, 1.0)))
		for i in Geometry2D.triangulate_polygon(face):
			idx.append(at + i)

	## 붓 한 획: 깨진 변을 따라가며 굵기가 흔들리고 두 끝은 뾰족하다. 끊김은 셰이더가 낸다.
	func stroke(s: Shard, path: PackedVector2Array, wide: float, light: float, rng: RandomNumberGenerator) -> void:
		for i in path.size():
			var k := float(i) / (path.size() - 1)
			var n := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized().orthogonal() * wide * 0.5 * (0.25 + 0.75 * sin(PI * k)) * rng.randf_range(0.6, 1.25)
			for w: float in [-1.0, 1.0]:
				var p := path[i] + n * w
				if i > 0 and w < 0.0:
					idx.append_array([v.size() - 2, v.size() - 1, v.size(), v.size() - 1, v.size() + 1, v.size()])
				v.append(Vector3(p.x, s.base, 0.0))
				uv.append(Vector2(p.x, s.base))
				c0.append_array([w, light])
				col.append(Color(s.start, s.high / BrokenGroundFx.TOP, 1.0, clampf((s.base - p.y) / s.high, 0.0, 1.0)))


## COLOR = (솟는 때, 높이 / TOP, 1, 들리는 몫), UV = 땅에서의 px, CUSTOM0 = (획의 가로, 밝기).
static func mesh(p_shards: Array[Shard]) -> ArrayMesh:
	var b := Buf.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(p_shards[0].pts) if p_shards else 0
	for s in p_shards:
		var light: Array = LIGHT[0 if s.right else 1]
		for f in FACES.size():
			b.add(s, face(s, f), light[f])
		for e: Array in EDGES:
			b.stroke(s, _path(s, e[0], e[1]), LINE, INKED, rng)
		for i in RIM:
			var from := s.pts[i]
			var to := s.pts[i + 1]
			var n := (to - from).normalized().orthogonal()
			if n.dot((from + to) * 0.5 - s.pts[RIM + 2]) < 0.0:
				n = -n  # 바깥쪽
			b.stroke(s, _path(s, i, i + 1), RIM_LINE, INKED, rng)
			if n.dot(SUN) > 0.2:  # 빛을 받는 변은 먹선 안쪽에 돌빛이 한 번 더
				var pale := _path(s, i, i + 1)
				for j in pale.size():
					pale[j] -= n * RIM_LINE * 0.45
				b.stroke(s, pale, RIM_LINE * 0.6, PALE, rng)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = b.v
	arr[Mesh.ARRAY_TEX_UV] = b.uv
	arr[Mesh.ARRAY_CUSTOM0] = b.c0
	arr[Mesh.ARRAY_COLOR] = b.col
	arr[Mesh.ARRAY_INDEX] = b.idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RG_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return m


static func face(s: Shard, f: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in FACES[f].size():
		out.append_array(s.edge(FACES[f][k], FACES[f][(k + 1) % FACES[f].size()]))
	return out


static func _path(s: Shard, i: int, j: int) -> PackedVector2Array:
	var out := s.edge(i, j)
	out.append(s.pts[j])
	return out
