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


const SETS := {&"bolt": 5, &"big": 2, &"crawl": 6, &"arc": 3, &"crack": 4, &"big_crack": 2, &"spark": 4, &"stone": 1, &"glow": 1, &"shaft": 2, &"run": 9, &"trail": 3, &"live": 6}
const RUNS := 3  ## run의 벌 0~2 = 0장의 벼락 (29) · RUNS + 0~2 = 넓은 벼락 패: 바로 그 벼락에 장마다 옆가지 하나씩 더 · RUNS × 2 + 0~2 = 완성 (_full)
const LINKS := Vector2i(3, 5)  ## live 가운데 적과 적을 잇는 줄 벌 (잔가지 없음: 갈래는 그물이 낸다)
const STRANDS := 8  ## 큰 기둥에 넣어 두는 곁줄기 (셰이더가 수만큼만 그린다)

static var _trunks: Dictionary = {}  # 길을 달리는 벼락 벌 → 줄기 길 (길에 밴 벼락이 같은 획을 쓴다)
static var _half: Dictionary = {}  # 이름 → 벌마다 옆으로 가장 멀리 뻗은 데 (길이 1 그물)
static var _ways: Dictionary = {}  # 큰 갈라짐 벌 → 갈래 길들 (틈에서 솟는 빛이 같은 길을 탄다)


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
			&"run":
				if i < RUNS:
					_trunks[i] = _run(b, 0.07, 7, 0.2, 0.42)
				elif i < RUNS * 2:
					_more(b, i - RUNS, _trunks[i - RUNS])
				else:
					_trunks[i] = _wild()
					_full(b, _trunks[i])
			&"live":
				of(&"run")
				_live(b, i)
			&"trail":
				_run(b, 0.045, 9, 0.13, 0.4)
			&"crack":
				_crack(b, VfxRng.range_i(4, 5), 3, 0.75)
			&"big_crack":
				_crack(b, 11, 4, 0.8, true)
			&"spark":
				_sparks(b, 15)
			&"stone":
				_stones(b, 40)
			&"shaft":
				of(&"big_crack")  # 길을 먼저 정한다
				for way: PackedVector2Array in _ways[i]:
					b.curtain(way)
			&"glow":
				b.quad(Color(0.5, 0.5, 1.0, 1.0), true)
		if kind in [&"run", &"trail"]:
			_half.get_or_add(kind, PackedFloat32Array()).append(b.half_of(i))
	return b.commit()


## 길을 달리는 벼락 set_no번(0~2) 벌의 줄기 길 (길이 1). 다 채운 벼락의 것: 변형은 완성 위에만 붙는다.
static func trunk(set_no: int) -> PackedVector2Array:
	of(&"run")
	return _trunks[RUNS * 2 + set_no % RUNS]


## 길이 1인 길 그물(run·trail)의 set_no번 벌이 옆으로 얼마나 뻗었나.
static func half(kind: StringName, set_no: int) -> float:
	of(kind)
	return absf(_half[kind][set_no])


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


## 누운 길 (0,0) → (1,0): 뒤가 뾰족한 굵은 줄기 + 앞으로 비스듬히 갈라지는 뾰족한 가지 n개 (벽력돌파의 벼락과 갈라진 길).
static func _run(b: Ribbons, amp: float, n: int, limb: float, limb_w: float) -> PackedVector2Array:
	var trunk := jag(Vector2.ZERO, Vector2.RIGHT, amp, 5)
	var tail := (trunk.size() - 1) / 8  # 뒤쪽 8분의 1은 뾰족하게
	b.ribbon(trunk.slice(0, tail + 1), 0.1, 0.85, 0.0, 0.125, 1.0)
	b.ribbon(trunk.slice(tail), 0.85, 1.0, 0.125, 1.0, 1.0)
	for i in n:
		var at := clampi(int(trunk.size() * (i + VfxRng.range_f(0.5, 1.0)) / n), 1, trunk.size() - 2)
		var way := 1.0 if i % 2 == 0 else -1.0
		var dir := Vector2.RIGHT.rotated(way * deg_to_rad(VfxRng.range_f(28.0, 62.0)))
		var length := limb * VfxRng.range_f(0.55, 1.0)
		var s0 := float(at) / (trunk.size() - 1)
		b.ribbon(jag(trunk[at], trunk[at] + dir * length, 0.16, 3), limb_w, 0.0, s0, minf(s0 + length, 1.0), 0.0)
	return trunk


## 넓은 벼락 패 1~4장 (메인 12-27 "0장의 그 벼락이 자란다"): 0장 벌 n을 그대로 옮기고 옆가지 넷을 더한다. 셰이더가 장 수만큼만 그린다 (COLOR.a = 0.1 × 몇째 장).
static func _more(b: Ribbons, n: int, main: PackedVector2Array) -> void:
	var far := absf(b.half_of(n))
	b.copy(n)
	for k in 4:
		var at := int(main.size() * [0.3, 0.55, 0.14, 0.7][k])
		var way := 1.0 if k % 2 == 0 else -1.0
		var dir := Vector2.RIGHT.rotated(way * deg_to_rad(VfxRng.range_f(40.0, 60.0)))
		var rise := maxf(far * VfxRng.range_f(0.85, 1.0) - way * main[at].y, far * 0.4)
		var s0 := float(at) / (main.size() - 1)
		b.ribbon(_limb(main[at], dir, rise), 0.42, 0.0, s0, minf(s0 + rise, 1.0), 0.1 * (k + 1))


## from에서 dir 쪽으로 들쭉날쭉 뻗는 가지. 옆으로 가장 먼 꺾임이 꼭 rise만큼 (넘어서 폭 밖으로 나가지 않게).
static func _limb(from: Vector2, dir: Vector2, rise: float) -> PackedVector2Array:
	var limb := jag(from, from + dir * rise / absf(dir.y), 0.17, 3)
	var way := signf(dir.y)
	var top := 0.001
	for q in limb:
		top = maxf(top, way * (q.y - from.y))
	for i in limb.size():
		limb[i].y = from.y + (limb[i].y - from.y) * rise / top
	return limb


## 완성의 줄기: 낙뢰처럼 크게 꺾인다.
const LIMB := 0.27  ## 완성의 긴 가지가 옆으로 닿는 데 (길이 1인 길에서)


static func _wild() -> PackedVector2Array:
	var pts := jag(Vector2.ZERO, Vector2.RIGHT, 0.17, 5)
	var far := 0.01
	for p in pts:
		far = maxf(far, absf(p.y))
	var k := VfxRng.range_f(0.085, 0.115) / far  # 줄기는 길에서 안 벗어난다
	for i in pts.size():
		pts[i].y *= k
	return pts


## 완성의 벼락 (메인 12-27 "31 완성의 밀도를 폭 160 안에"): 넓은 벼락의 그 줄기 + 31처럼 곁에서 꼬이는 가는 벼락 둘 + 셋에서 폭 끝까지 뻗는 가지.
## 31은 세 벌을 겹쳐 그렸다: 여기서는 한 벌이라 그리는 수가 3분의 1이다.
## 줄기가 가장 굵고 가지는 가늘게, 두 끝으로 갈수록 짧게: 고르게 채우면 네모난 노란 판이 됐다.
const SIDE_LIMBS := 13


static func _full(b: Ribbons, main: PackedVector2Array) -> void:
	var bold := PackedVector2Array()  # 굵은 줄기는 마디를 넷에 하나만: 마디가 굵기보다 짧으면 꺾인 데서 노란 뿔이 폭 밖으로 솟았다
	for i in range(0, main.size(), 4):
		bold.append(main[i])
	b.ribbon(bold.slice(0, 2), 0.2, 0.9, 0.0, 1.0 / (bold.size() - 1), 1.0, 1.15)
	b.ribbon(bold.slice(1), 0.9, 1.0, 1.0 / (bold.size() - 1), 1.0, 1.0, 1.15)
	var ways: Array[PackedVector2Array] = [main]
	for side: float in [1.0, -1.0]:  # 줄기를 넘나들며 꼬인다
		var pts := jag(Vector2.ZERO, Vector2.RIGHT, 0.12, 5)
		var far := 0.01
		for p in pts:
			far = maxf(far, absf(p.y))
		var k := LIMB * VfxRng.range_f(0.5, 0.65) / far * (side if pts[pts.size() / 2].y > 0.0 else -side)
		for i in pts.size():
			pts[i].y *= k
		var half_way := pts.size() / 2
		b.ribbon(pts.slice(0, half_way + 1), 0.06, 0.4, 0.0, 0.5, 0.0)
		b.ribbon(pts.slice(half_way), 0.4, 0.06, 0.5, 1.0, 0.0)
		ways.append(pts)
	for i in SIDE_LIMBS:  # 길을 따라 양옆 번갈아. 가운데의 긴 것이 폭 끝까지
		var way := 1.0 if i % 2 == 0 else -1.0
		var from := ways[0] if i % 3 < 2 else ways[1 if way > 0.0 else 2]
		var at := clampi(int((0.05 + 0.8 * (i + VfxRng.range_f(0.2, 0.8)) / SIDE_LIMBS) * from.size()), 1, from.size() - 2)
		var s0 := float(at) / (from.size() - 1)
		var tip := LIMB * lerpf(0.45, 1.0, sin(PI * clampf(s0 + 0.1, 0.0, 1.0))) * VfxRng.range_f(0.65, 1.0)
		if i in [3, 6, 8]:
			tip = LIMB
		var dir := Vector2.RIGHT.rotated(way * deg_to_rad(VfxRng.range_f(38.0, 64.0)))
		var rise := maxf(tip - way * from[at].y, 0.06)
		b.ribbon(_limb(from[at], dir, rise), 0.4, 0.0, s0, minf(s0 + rise * 0.6, 1.0), 0.0)


## 길에 밴 벼락 (남은 벼락): 벌 0~2 = 달려간 벼락의 그 줄기, 3~5 = 튀는 벼락이 적과 적을 잇는 줄 (길이 1).
static func _live(b: Ribbons, n: int) -> void:
	if n < 3:
		b.ribbon(trunk(n), 0.7, 0.9, 0.0, 1.0, 1.0)
		return
	b.ribbon(jag(Vector2.ZERO, Vector2.RIGHT, 0.12, 4), 0.8, 0.6, 0.0, 1.0, 1.0)


## 큰 기둥: 굵은 줄기 + 옆으로 뻗는 가지 + 맞는 순간 끌려드는 곁줄기 + 땅에 부딪혀 옆으로 터지는 갈래.
static func _big(b: Ribbons) -> void:
	var trunk := jag(Vector2(VfxRng.range_f(-60.0, 60.0), -1300.0), Vector2.ZERO, 0.06, 5)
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
	for i in STRANDS:  # 곁줄기: 좌우 번갈아, 갈수록 멀리서. 감지 않는다 (감으면 나무뿌리로 읽혔다)
		var w := 1.0 if i % 2 == 0 else -1.0
		var far := 70.0 + 38.0 * i + VfxRng.range_f(0.0, 26.0)
		b.ribbon(jag(Vector2(w * far * 2.0, -1300.0), Vector2(w * far, VfxRng.range_f(-22.0, 22.0)), 0.08, 5), 0.14, 0.17, 0.0, 1.0, 0.3 + 0.05 * i)
	for i in 9:  # 땅에 부딪혀 옆으로 터지는 갈래 (낮고 납작하게)
		var a := lerpf(-PI + 0.12, -0.12, (i + VfxRng.range_f(0.1, 0.9)) / 9.0)
		var length := VfxRng.range_f(70.0, 165.0) * lerpf(1.0, 0.55, absf(sin(a)))
		b.ribbon(jag(Vector2(0, -4), Vector2.from_angle(a) * length * Vector2(1.0, 0.6), 0.16, 3), 0.34, 0.0, 0.985, 1.0, 0.0)


## 땅 갈라짐: 반경 1 안에 n갈래, 갈래마다 곁가지. reach_min = 짧은 갈래의 몫.
static func _crack(b: Ribbons, n: int, deep: int, reach_min: float, keep: bool = false) -> void:
	if keep:
		_ways[b.set_no] = []
	var turn := VfxRng.f() * TAU
	for i in n:
		var a := turn + TAU * (i + VfxRng.range_f(-0.28, 0.28)) / n
		var r := VfxRng.range_f(reach_min * 0.8, 1.0)
		var pts := jag(Vector2.from_angle(a) * 0.03, Vector2.from_angle(a) * r, 0.2, deep)
		b.ribbon(pts, 1.0, 0.0, 0.0, r, 1.0)
		if keep:
			_ways[b.set_no].append(pts)
		for f in (1 + i % 2):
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

	## 벌 n의 옆 끝 (|y| 최대).
	func half_of(n: int) -> float:
		var far := 0.0
		for i in _p.size():
			if floorf((_u[i].x + 2.0) / 4.0) == n:
				far = _p[i].y if absf(_p[i].y) > absf(far) else far
		return far

	## 벌 n을 지금 벌로 그대로 옮긴다.
	func copy(n: int) -> void:
		var to := {}
		for i in _p.size():
			if floorf((_u[i].x + 2.0) / 4.0) == n:
				to[i] = _p.size()
				_p.append(_p[i])
				_u.append(_u[i] + Vector2(4.0 * (set_no - n), 0.0))
				_c.append(_c[i])
		for i in _i.size():
			if to.has(_i[i]):
				_i.append(to[_i[i]])

	## 길 pts에 띠: 굵기 몫 w0 → w1 (끝 0 = 뾰족), 길 몫 s0 → s1.
	func ribbon(pts: PackedVector2Array, w0: float, w1: float, s0: float, s1: float, trunk: float, miter: float = 1.7) -> void:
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
			side *= minf(1.0 / maxf(absf(side.dot(Vector2(-a.y, a.x))), 0.4), miter)  # 꺾인 데서도 굵기가 그대로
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

	## 길 위로 솟는 빛 막: 아래 끝은 땅, 위 끝은 셰이더가 px로 올린다 (UV.y = 땅 0 → 위 1, UV.x = 길 몫).
	func curtain(pts: PackedVector2Array) -> void:
		var n := pts.size() - 1
		for i in n + 1:
			for up in [0.0, 1.0]:
				_p.append(pts[i])
				_u.append(Vector2(minf(pts[i].length(), 1.0) * 2.0 - 1.0 + 4.0 * set_no, up))
				_c.append(Color(0.5, 0.5, 1.0, float(i) / n))
			if i > 0:
				var v := _p.size() - 4
				_i.append_array(PackedInt32Array([v, v + 1, v + 3, v, v + 3, v + 2]))

	func shard(rim: PackedVector2Array, size: float, c: Color) -> void:
		for pass_i in 2:  # 먹 테 (조금 크게) → 몸
			var grow := 1.0 + 2.0 / size if pass_i == 0 else 1.0
			var peak := Vector2(-0.18, -0.24)
			for k in rim.size():
				var a := rim[k] * grow
				var z := rim[(k + 1) % rim.size()] * grow
				var out := ((a + z) * 0.5).normalized()
				var shade := 0.0 if pass_i == 0 else clampf(0.45 + 0.5 * out.dot(Vector2(-0.5, -0.85)), 0.08, 1.0)  # 면마다 한 밝기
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
		return m
