class_name GwStormMesh
extends RefCounted
## 광개토 낙뢰의 그물 (GwStorm, 27): 번개 갈래·땅 갈라짐·기는 전기·불꽃·돌. 처음 쓸 때 한 번만 만들어 판을 넘어 쥔다 —
## 꽂힘·깜빡임·벌어짐·날아감은 모두 셰이더가 나이로 셈하므로 매 틀 꼭짓점을 다시 세지 않는다.
## 점마다 담는 것은 셰이더 머리말에 (UV.x = 옆 + 4 × 벌, UV.y = 길 몫, COLOR = 옆 방향·굵기 몫·줄기인지).

const FAR := AABB(Vector3(-900, -1500, -1), Vector3(1800, 2400, 2))  ## 셰이더가 멀리 옮기므로 넉넉히 (잘려 안 그려지지 않게)

static var _made: Dictionary = {}


## 이름 → 그물 (bolt 작은 벼락 벌 SMALL개 · big 큰 기둥 · crawl 기는 전기 · arc 사슬 · crack · big_crack · spark · stone).
static func of(kind: StringName) -> ArrayMesh:
	var m: ArrayMesh = _made.get(kind)
	if m == null:
		m = _make(kind)
		m.custom_aabb = FAR
		_made[kind] = m
	return m


const SETS := {&"bolt": 5, &"big": 2, &"crawl": 6, &"arc": 3, &"crack": 4, &"big_crack": 2, &"spark": 4, &"stone": 1, &"glow": 1}


static func _make(kind: StringName) -> ArrayMesh:
	var b := Ribbons.new()
	for i in int(SETS[kind]):
		b.set_no = i
		match kind:
			&"bolt":
				_bolt(b, 1050.0, 1.0, VfxRng.range_i(3, 4))
			&"big":
				_big(b)
			&"crawl":
				var way := Vector2.from_angle(TAU * i / 6.0 + VfxRng.range_f(-0.35, 0.35))
				b.ribbon(jag(Vector2.ZERO, way, 0.26, 4), 0.9, 0.5, 0.0, 1.0, 1.0)
			&"arc":  # 길이 1인 사슬: (0,0) → (1,0)
				b.ribbon(jag(Vector2.ZERO, Vector2.RIGHT, 0.16, 4), 0.7, 0.7, 0.0, 1.0, 1.0)
			&"crack":
				_crack(b, VfxRng.range_i(4, 5), 3, 0.75)
			&"big_crack":
				_crack(b, 11, 4, 0.8)
			&"spark":
				_sparks(b, 15)
			&"stone":
				_stones(b, 40)
			&"glow":
				b.quad(Color(0.5, 0.5, 1.0, 1.0), true)
	return b.commit()


## 들쭉날쭉한 길: a → b를 가운데 밀기로 deep번 쪼갠다. amp = 첫 밀기 (길이 몫), 쪼갤 때마다 절반 남짓. 끝점은 그대로.
static func jag(a: Vector2, b: Vector2, amp: float, deep: int) -> PackedVector2Array:
	var pts := PackedVector2Array([a, b])
	var k := amp * a.distance_to(b)
	for _d in deep:
		var out := PackedVector2Array()
		for i in pts.size() - 1:
			var p := pts[i]
			var q := pts[i + 1]
			out.append(p)
			var side := (q - p).orthogonal().normalized()
			var push := VfxRng.range_f(0.35, 1.0) * (1.0 if VfxRng.f() < 0.5 else -1.0)
			out.append(p.lerp(q, VfxRng.range_f(0.38, 0.62)) + side * push * k)
		out.append(pts[-1])
		pts = out
		k *= 0.5
	return pts


## 하늘에서 땅(0,0)까지 줄기 하나 + 끝이 뾰족한 잔가지 n개 (가지마다 더 작은 가지 하나).
static func _bolt(b: Ribbons, height: float, thick: float, n: int, lean: float = 0.0) -> void:
	var top := Vector2(VfxRng.range_f(-90.0, 90.0) + lean, -height)
	var trunk := jag(top, Vector2.ZERO, 0.11, 5)
	b.ribbon(trunk, thick * 0.8, thick, 0.0, 1.0, 1.0)
	for i in n:
		var at := VfxRng.range_i(int(trunk.size() * (0.5 + 0.38 * i / n)), int(trunk.size() * (0.62 + 0.3 * (i + 1) / n)) - 1)
		at = clampi(at, 1, trunk.size() - 2)
		var way := (1.0 if (i % 2 == 0) == (b.set_no % 2 == 0) else -1.0)
		var dir := Vector2.DOWN.rotated(-way * deg_to_rad(VfxRng.range_f(30.0, 58.0)))
		var length := height * VfxRng.range_f(0.09, 0.19)
		var s0 := float(at) / (trunk.size() - 1)
		var limb := jag(trunk[at], trunk[at] + dir * length, 0.16, 4)
		b.ribbon(limb, thick * 0.5, 0.0, s0, minf(s0 + length / height, 1.0), 0.0)
		var mid := limb.size() / 2
		var twig := dir.rotated(way * deg_to_rad(VfxRng.range_f(25.0, 50.0)))
		b.ribbon(jag(limb[mid], limb[mid] + twig * length * 0.45, 0.18, 3), thick * 0.26, 0.0, s0 + length * 0.5 / height, minf(s0 + length / height, 1.0), 0.0)


## 큰 기둥: 굵은 줄기 + 휘감기는 곁줄기 둘 + 잔가지.
static func _big(b: Ribbons) -> void:
	var trunk := jag(Vector2(VfxRng.range_f(-60.0, 60.0), -1300.0), Vector2.ZERO, 0.045, 5)
	b.ribbon(trunk, 1.0, 1.0, 0.0, 1.0, 1.0)
	for i in 7:  # 옆으로 뻗는 가는 가지: 기둥에서 확실히 떨어져 나간다
		var at := int(trunk.size() * (0.42 + 0.08 * i))
		if at >= trunk.size() - 1:
			break
		var way := 1.0 if i % 2 == 0 else -1.0
		var dir := Vector2.DOWN.rotated(-way * deg_to_rad(VfxRng.range_f(48.0, 78.0)))
		var length := VfxRng.range_f(150.0, 260.0)
		var s0 := float(at) / (trunk.size() - 1)
		var limb := jag(trunk[at], trunk[at] + dir * length, 0.17, 4)
		b.ribbon(limb, 0.2, 0.0, s0, minf(s0 + length / 1300.0, 1.0), 0.0)
		var mid := limb.size() / 2
		b.ribbon(jag(limb[mid], limb[mid] + dir.rotated(way * 0.7) * length * 0.5, 0.18, 3), 0.11, 0.0, s0 + 0.08, minf(s0 + 0.2, 1.0), 0.0)
	for w in [-1.0, 1.0]:
		var pts := PackedVector2Array()
		var n := 9
		for i in n + 1:
			var k := float(i) / n
			var off: float = sin(k * PI * 3.0 + (0.0 if w < 0.0 else PI)) * 96.0 * (1.0 - k * 0.6) + VfxRng.range_f(-14.0, 14.0)
			pts.append(Vector2(off * (0.0 if i == n else 1.0), -1300.0 * (1.0 - k)))
		var fine := PackedVector2Array()
		for i in n:
			var seg := jag(pts[i], pts[i + 1], 0.12, 2)
			seg.remove_at(seg.size() - 1)
			fine.append_array(seg)
		fine.append(pts[n])
		b.ribbon(fine, 0.13, 0.13, 0.0, 1.0, 0.0)


## 땅 갈라짐: 반경 1 안에 n갈래, 갈래마다 곁가지. reach_min = 짧은 갈래의 몫.
static func _crack(b: Ribbons, n: int, deep: int, reach_min: float) -> void:
	var turn := VfxRng.f() * TAU
	for i in n:
		var a := turn + TAU * (i + VfxRng.range_f(-0.28, 0.28)) / n
		var r := VfxRng.range_f(reach_min * 0.8, 1.0)
		var pts := jag(Vector2.from_angle(a) * 0.03, Vector2.from_angle(a) * r, 0.15, deep)
		b.ribbon(pts, 1.0, 0.0, 0.0, r, 1.0)
		for f in 2:
			var at := clampi(int(pts.size() * VfxRng.range_f(0.3, 0.7)), 1, pts.size() - 2)
			var fa := a + deg_to_rad(VfxRng.range_f(28.0, 55.0)) * (1.0 if f == 0 else -1.0)
			var length := r * VfxRng.range_f(0.2, 0.38)
			var s0 := r * at / (pts.size() - 1)
			b.ribbon(jag(pts[at], pts[at] + Vector2.from_angle(fa) * length, 0.16, maxi(deep - 1, 2)), 0.5, 0.0, s0, minf(s0 + length, 1.0), 0.0)


## 불꽃 줄기: 위쪽으로 부채처럼, 몇은 옆으로 낮게.
static func _sparks(b: Ribbons, n: int) -> void:
	for i in n:
		var low := i % 4 == 3
		var a := -PI * 0.5 + VfxRng.range_f(-1.15, 1.15) * (1.35 if low else 1.0)
		var c := Color(fposmod(a / TAU, 1.0), VfxRng.range_f(0.15, 1.0), VfxRng.f(), 0.0)
		b.quad(c)


## 흙덩이·돌: 모난 조각, 먹 테 → 그늘진 몸 → 빛 받은 윗면.
static func _stones(b: Ribbons, n: int) -> void:
	for i in n:
		var big := i < 7
		var size := VfxRng.range_f(12.0, 21.0) if big else VfxRng.range_f(4.0, 9.0)
		var c := Color(VfxRng.f(), VfxRng.range_f(0.1, 1.0), VfxRng.range_f(0.15, 0.7) if big else VfxRng.range_f(0.2, 1.0), VfxRng.f())
		var m := VfxRng.range_i(5, 7)
		var rim := PackedVector2Array()
		for k in m:
			rim.append(Vector2.from_angle(TAU * (k + VfxRng.range_f(-0.3, 0.3)) / m) * VfxRng.range_f(0.72, 1.0))
		b.shard(rim, size, c)


## 그물 모으기: 띠(마디마다 두 점), 불꽃 네모, 돌 부채꼴.
class Ribbons:
	var set_no := 0
	var _p := PackedVector2Array()
	var _u := PackedVector2Array()
	var _c := PackedColorArray()
	var _i := PackedInt32Array()

	## 길 pts에 띠: 굵기 몫 w0 → w1 (끝 0 = 뾰족), 길 몫 s0 → s1.
	func ribbon(pts: PackedVector2Array, w0: float, w1: float, s0: float, s1: float, trunk: float) -> void:
		var n := pts.size() - 1
		for i in n + 1:
			var a := (pts[i] - pts[maxi(i - 1, 0)]).normalized()
			var z := (pts[mini(i + 1, n)] - pts[i]).normalized()
			if i == 0:
				a = z
			elif i == n:
				z = a
			var way := (a + z).normalized() if (a + z).length_squared() > 0.01 else a
			var side := Vector2(-way.y, way.x)
			side *= minf(1.0 / maxf(absf(side.dot(Vector2(-a.y, a.x))), 0.4), 1.7)  # 꺾인 데서도 굵기가 그대로
			var k := float(i) / n
			var w := lerpf(w0, w1, k) * (VfxRng.range_f(0.72, 1.0) if i > 0 and i < n else 1.0)
			var col := Color(side.x * 0.25 + 0.5, side.y * 0.25 + 0.5, clampf(w, 0.0, 1.0), trunk)
			for e in [-1.0, 1.0]:
				_p.append(pts[i])
				_u.append(Vector2(e + 4.0 * set_no, lerpf(s0, s1, k)))
				_c.append(col)
			if i > 0:
				var v := _p.size() - 4
				_i.append_array(PackedInt32Array([v, v + 1, v + 3, v, v + 3, v + 2]))

	func quad(c: Color, centred: bool = false) -> void:
		var v := _p.size()
		for at: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(1, 1), Vector2(-1, 1)]:
			_p.append(Vector2(at.x, at.y * 2.0 - 1.0) if centred else at)
			_u.append(Vector2(at.x + 4.0 * set_no, at.y))
			_c.append(c)
		_i.append_array(PackedInt32Array([v, v + 1, v + 2, v, v + 2, v + 3]))

	func shard(rim: PackedVector2Array, size: float, c: Color) -> void:
		for pass_i in 2:  # 먹 테 (조금 크게) → 몸
			var grow := 1.0 + 3.0 / size if pass_i == 0 else 1.0
			var peak := Vector2(-0.18, -0.24)
			for k in rim.size():
				var a := rim[k] * grow
				var z := rim[(k + 1) % rim.size()] * grow
				var out := ((a + z) * 0.5).normalized()
				var shade := 0.0 if pass_i == 0 else clampf(0.45 + 0.5 * out.dot(Vector2(-0.5, -0.85)), 0.08, 1.0)  # 면마다 한 밝기
				var v := _p.size()
				for at: Vector2 in [peak, a, z]:
					_p.append(at)
					_u.append(Vector2(shade, size))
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
		return m
