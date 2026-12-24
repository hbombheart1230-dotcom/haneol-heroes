class_name BossHitMesh
extends RefCounted
## BossHitFx의 그물 (한 번만 만들어 판을 넘어 쥔다). 반지름 1 기준 — 놓을 때 Transform2D로 키운다.
## 점: UV.x = 옆(-1·1) + 4 × 벌, UV.y = 길 몫 (줄기 꼬리 0 → 머리 1, 물결은 한 바퀴 몫).
## 줄기 COLOR: r = 방향, g = 멀리, b = 높이·나는 초, a = 굵기 (0.3 아래 = 잔 방울).

const SETS := 4
const JETS := 13
const DROPS := 13
const SEGS := 9
const RIM := 96
const FAR := AABB(Vector3(-900, -1200, -1), Vector3(1800, 2100, 2))

static var _jets: ArrayMesh
static var _wave: ArrayMesh


static func jets() -> ArrayMesh:
	if _jets == null:
		var b := _Strip.new()
		for s in SETS:
			var turn := VfxRng.f()
			for i in JETS + DROPS:
				var big := i < JETS
				var n := JETS if big else DROPS
				var a := fposmod(turn + (i % JETS + VfxRng.range_f(-0.38, 0.38) + (0.0 if big else 0.5)) / n, 1.0)
				var c := Color(a, VfxRng.range_f(0.25, 1.0), VfxRng.range_f(0.15, 1.0), VfxRng.range_f(0.45, 1.0) if big else VfxRng.range_f(0.1, 0.28))
				b.strip(s, SEGS, c)
		_jets = b.commit()
	return _jets


static func wave() -> ArrayMesh:
	if _wave == null:
		var b := _Strip.new()
		for s in SETS:
			b.strip(s, RIM, Color(VfxRng.f(), VfxRng.f(), 1, 1))
		_wave = b.commit()
	return _wave


class _Strip:
	var _p := PackedVector2Array()
	var _u := PackedVector2Array()
	var _c := PackedColorArray()
	var _i := PackedInt32Array()

	func strip(set_no: int, segs: int, c: Color) -> void:
		for k in segs + 1:
			for e: float in [-1.0, 1.0]:
				_p.append(Vector2.ZERO)
				_u.append(Vector2(e + 4.0 * set_no, float(k) / segs))
				_c.append(c)
			if k > 0:
				var v := _p.size() - 4
				_i.append_array(PackedInt32Array([v, v + 1, v + 3, v, v + 3, v + 2]))

	func commit() -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = _p
		arr[Mesh.ARRAY_TEX_UV] = _u
		arr[Mesh.ARRAY_COLOR] = _c
		arr[Mesh.ARRAY_INDEX] = _i
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		m.custom_aabb = FAR
		return m
