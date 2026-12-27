class_name BossHitMesh
extends RefCounted
## BossHitFx의 그물 (한 번만 만들어 판을 넘어 쥔다). 반지름 1 기준 — 놓을 때 Transform2D로 키운다.
## 점: UV.x = 옆(-1·1) + 4 × 벌, UV.y = 길 몫 (줄기 꼬리 0 → 머리 1, 물결은 한 바퀴 몫).
## 줄기 COLOR: r = 방향, g = 멀리, b = 높이·나는 초, a = 굵기 (0.3 아래 = 잔 방울).

const SETS := 4
const JETS := 9
const DROPS := 10
const CHIPS := 9
const SHOTS := 7
const SEGS := 9
const RIM := 96
const FAR := AABB(Vector3(-900, -1200, -1), Vector3(1800, 2100, 2))

static var _jets: ArrayMesh
static var _wave: ArrayMesh
static var _crown: ArrayMesh
static var _chips: ArrayMesh
static var _clods: ArrayMesh
static var _shards: ArrayMesh
static var _shots: ArrayMesh
static var _disc: ArrayMesh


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


## 조각: 땅 그늘 → 먹 테 → 면마다 밝기가 다른 몸 (벌마다 CHIPS개). soft = 진흙 덩이 (둥근 테, 셰이더가 늘이고 눕힌다).
static func chips(soft: bool = false) -> ArrayMesh:
	var made := _clods if soft else _chips
	if made == null:
		var b := _Strip.new()
		for s in SETS:
			var turn := VfxRng.f()
			for i in CHIPS:
				var c := Color(fposmod(turn + (i + VfxRng.range_f(-0.35, 0.35)) / CHIPS, 1.0), VfxRng.f(), VfxRng.range_f(0.1, 1.0), VfxRng.f())
				var size := VfxRng.range_f(0.8, 1.25) if i % 3 == 0 else VfxRng.range_f(0.35, 0.7)
				var rim := PackedVector2Array()
				var n := 12 if soft else VfxRng.range_i(5, 6)
				for k in n:
					rim.append(Vector2.from_angle(TAU * (k + (0.0 if soft else VfxRng.range_f(-0.28, 0.28))) / n) * VfxRng.range_f(0.88 if soft else 0.68, 1.0) * 0.5)
				b.chip(s, rim, size, c)
		made = b.commit()
		if soft:
			_clods = made
		else:
			_chips = made
	return made


## 뾰족한 파편: 앞(+x)이 날카롭고 뒤는 깨진 자리처럼 고르지 않다. 먹 테는 조각의 1/4 두께, 크기는 제각각 (큰 것은 벌마다 둘뿐).
static func shards() -> ArrayMesh:
	if _shards == null:
		var b := _Strip.new()
		for s in SETS:
			var turn := VfxRng.f()
			for i in CHIPS:
				var c := Color(fposmod(turn + (i + VfxRng.range_f(-0.42, 0.42)) / CHIPS, 1.0), VfxRng.f(), VfxRng.range_f(0.1, 1.0), VfxRng.f())
				var fat := VfxRng.range_f(0.1, 0.24)
				var lean := VfxRng.range_f(-0.07, 0.07)
				var rim := PackedVector2Array([Vector2(0.62, lean), Vector2(VfxRng.range_f(0.0, 0.25), fat), Vector2(VfxRng.range_f(-0.3, -0.1), fat * VfxRng.range_f(0.5, 1.1)),
					Vector2(VfxRng.range_f(-0.55, -0.35), VfxRng.range_f(-0.05, 0.1)), Vector2(VfxRng.range_f(-0.3, 0.1), -fat * VfxRng.range_f(0.4, 1.0))])
				b.chip(s, rim, VfxRng.range_f(0.75, 1.0) if i % 5 == 0 else VfxRng.range_f(0.25, 0.65), c, 1.08)
		_shards = b.commit()
	return _shards


## 바닥 한 겹: 네모 하나 (1 = 판정 끝, 고르지 않은 앞머리 몫으로 조금 넓게).
static func disc() -> ArrayMesh:
	if _disc == null:
		const R := 1.25
		var b := _Strip.new()
		b.patch(-R, R, -R, R)
		_disc = b.commit()
	return _disc


## 꽂히는 것: 점 = (옆 -1·1, 땅 끝 0 → 뒤끝 1), 뒤(위쪽)부터 앞으로.
static func shots() -> ArrayMesh:
	if _shots == null:
		var b := _Strip.new()
		for s in SETS:
			var turn := VfxRng.f()
			var all: Array[Color] = []
			for i in SHOTS:
				all.append(Color(fposmod(turn + i * 0.382, 1.0), (i + 0.5) / SHOTS, VfxRng.f(), VfxRng.f()))
			all.sort_custom(func(x: Color, y: Color) -> bool: return sin(x.r * TAU) * sqrt(x.g) < sin(y.r * TAU) * sqrt(y.g))
			for c in all:
				b.quad(s, c)
		_shots = b.commit()
	return _shots


## 왕관: 점 = (각, 밑 0 → 끝 1). 뒤(위쪽)부터 앞으로 놓아 앞면이 뒷면을 덮는다.
static func crown() -> ArrayMesh:
	if _crown == null:
		const N := 80
		const V := 4
		var b := _Strip.new()
		var order := range(N)
		order.sort_custom(func(i: int, j: int) -> bool: return sin((i + 0.5) / N * TAU) < sin((j + 0.5) / N * TAU))
		for i: int in order:
			for k in V:
				b.patch(TAU * i / N, TAU * (i + 1) / N, float(k) / V, float(k + 1) / V)
		_crown = b.commit()
	return _crown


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

	func patch(a0: float, a1: float, v0: float, v1: float) -> void:
		var v := _p.size()
		for at: Vector2 in [Vector2(a0, v0), Vector2(a1, v0), Vector2(a1, v1), Vector2(a0, v1)]:
			_p.append(at)
			_u.append(Vector2.ZERO)
			_c.append(Color.WHITE)
		_i.append_array(PackedInt32Array([v, v + 1, v + 2, v, v + 2, v + 3]))

	func quad(set_no: int, c: Color) -> void:
		var v := _p.size()
		for at: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(1, 1), Vector2(-1, 1)]:
			_p.append(at)
			_u.append(Vector2(4.0 * set_no, 0.0))
			_c.append(c)
		_i.append_array(PackedInt32Array([v, v + 1, v + 2, v, v + 2, v + 3]))

	func chip(set_no: int, rim: PackedVector2Array, size: float, c: Color, edge: float = 1.3) -> void:
		for pass_i in 3:
			var peak := Vector2(-0.08, -0.1 if edge > 1.2 else -0.02) if pass_i > 0 else Vector2.ZERO
			for k in rim.size():
				var a := rim[k] * (edge if pass_i == 1 else 1.0)
				var z := rim[(k + 1) % rim.size()] * (edge if pass_i == 1 else 1.0)
				var shade := 2.0 if pass_i == 0 else (0.0 if pass_i == 1 else clampf(0.5 + 0.55 * ((a + z) * 0.5).normalized().dot(Vector2(-0.45, -0.9)), 0.1, 1.0))
				var v := _p.size()
				for at: Vector2 in [peak, a, z]:
					_p.append(at)
					_u.append(Vector2(shade + 4.0 * set_no, size))
					_c.append(c)
				_i.append_array(PackedInt32Array([v, v + 1, v + 2]))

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
