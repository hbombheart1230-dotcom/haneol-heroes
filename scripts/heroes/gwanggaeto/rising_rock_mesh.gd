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
const LINE := 2.6     ## 테와 먹금의 굵기 (px)
const PALE := 2.0     ## 밝기 자리에 이 값이면 밝은 테, INKED면 먹금 (셰이더)
const INKED := -1.0
const SUN := Vector2(-0.5, -0.86)  ## 빛이 오는 쪽
const JITTER := 0.05  ## 점마다 흔들리는 몫


class Shard:
	var pts: PackedVector2Array  ## 다 솟았을 때의 점들 (발밑이 원점, SHAPE의 차례)
	var base: float  ## 밑동의 세로 자리
	var high: float
	var right: bool  ## 오른쪽으로 눕는다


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
		out.append(s)
	return out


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
			col.append(Color(0.0, s.high / BrokenGroundFx.TOP, 1.0, clampf((s.base - p.y) / s.high, 0.0, 1.0)))
		for i in Geometry2D.triangulate_polygon(face):
			idx.append(at + i)


## COLOR = (솟는 때, 높이 / TOP, 1, 들리는 몫), UV = 땅에서의 px, CUSTOM0 = (안 씀, 밝기).
static func mesh(p_shards: Array[Shard]) -> ArrayMesh:
	var b := Buf.new()
	for s in p_shards:
		var light: Array = LIGHT[0 if s.right else 1]
		for f in FACES.size():
			b.add(s, face(s, f), light[f])
		for e: Array in EDGES:
			b.add(s, _line(s.pts[e[0]], s.pts[e[1]]), INKED)
		for i in RIM:
			var from := s.pts[i]
			var to := s.pts[i + 1]
			var n := (to - from).normalized().orthogonal()
			if n.dot((from + to) * 0.5 - s.pts[RIM + 2]) < 0.0:
				n = -n  # 바깥쪽
			if n.dot(SUN) > 0.2:
				b.add(s, _line(from, to), PALE)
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
	for i: int in FACES[f]:
		out.append(s.pts[i])
	return out


## 끝이 뾰족한 가는 획.
static func _line(from: Vector2, to: Vector2) -> PackedVector2Array:
	var n := (to - from).normalized().orthogonal() * LINE * 0.5
	var mid := from.lerp(to, 0.45)
	return PackedVector2Array([from, mid + n, to, mid - n])
