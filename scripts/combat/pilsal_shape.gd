class_name PilsalShape
extends RefCounted
## 필살 마지막 타의 새 모양 (12-23 사용자 "필살기도 다 똑같네 대장들, 원형 피하기"): 순수 계산 한 곳.
## 판정(PilsalRange.hits) · 예고 그림(PilsalRangeView) · 치는 획(PilsalShapeFx)이 모두 zones()의 같은 다각형을 쓴다 — 그림과 판정이 어긋나지 않게.
##   HALF  반쪽: 가운데에서 dir 쪽 exit px에 그은 줄 뒤가 모두 위험. dir 쪽으로만 산다.
##   CROSS 엇갈린 두 줄: dir과 그 직각으로 반 너비 exit인 두 줄. 네 틈이 산다 (가장 가까운 살 곳 = exit × √2).
## 살 곳까지는 걸어서 못 나가고 (반응 0.35초 뒤 가장 빠른 순신 177px) 내닫기 한 번이면, 그 뒤 안 걸어도 나가게 (가장 짧은 광개토 233px) 180~200에 둔다.
## 반쪽은 30도까지 빗나가도, 엇갈린 두 줄은 틈이 좁아 내닫기만으로는 8도, 이어 걸으면 20도까지 빗나가도 산다.

## 다각형 반 길이 (판정: 전장보다 넉넉히) · 그림용 (화면보다 넉넉히).
const FAR := 4000.0
const VIEW := 1200.0
## 살 곳 줄을 넘어 이만큼 더 갈 수 있어야 트인 쪽.
const PAST := 40.0
const STEP := 20.0
const TURN := 15.0


## 이 파일이 셈하는 모양인가 (원·띠는 예전 PilsalRange 그대로).
static func made(kind: int) -> bool:
	return kind == PilsalRange.Kind.HALF or kind == PilsalRange.Kind.CROSS


## 위험한 다각형들. far = 반 길이.
static func zones(kind: int, c: Vector2, dir: Vector2, exit: float, far: float = FAR) -> Array[PackedVector2Array]:
	match kind:
		PilsalRange.Kind.HALF:
			return [_quad(c + dir * (exit - far) * 0.5, dir, (exit + far) * 0.5, far)]
		PilsalRange.Kind.CROSS:
			return [_quad(c, dir, far, exit), _quad(c, dir.orthogonal(), far, exit)]
	return []


static func _quad(c: Vector2, along: Vector2, half_len: float, half_width: float) -> PackedVector2Array:
	var a := along * half_len
	var b := along.orthogonal() * half_width
	return PackedVector2Array([c - a - b, c + a - b, c + a + b, c - a + b])


static func inside(kind: int, c: Vector2, dir: Vector2, exit: float, p: Vector2) -> bool:
	for z in zones(kind, c, dir, exit):
		if Geometry2D.is_point_in_polygon(p, z):
			return true
	return false


## 가운데에서 살 곳 끝까지의 벡터들 (가장 가까운 길).
static func outs(kind: int, dir: Vector2, exit: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	if kind == PilsalRange.Kind.HALF:
		out.append(dir * exit)
	elif kind == PilsalRange.Kind.CROSS:
		for i in 4:
			out.append(dir.rotated(PI * 0.25 + PI * 0.5 * i) * exit * sqrt(2.0))
	return out


## from에서 dir로 want까지 곧장 갈 수 있는 거리 (전장 끝·단단한 소품 앞까지).
static func free_len(from: Vector2, dir: Vector2, want: float, s: PilsalPushPlan.Space) -> float:
	var at := from
	var gone := 0.0
	while gone < want:
		var step := minf(STEP, want - gone)
		var to := at + dir * step
		if not WalkArea.contains(s.area, to) or s.bumps(at, to):
			break
		at = to
		gone += step
	return gone


## 어디에 놓을까: {dir, exit, outs}. now = 지금 놓인 쪽 (아직 트여 있으면 그대로 — 예고가 이리저리 뒤집히지 않게, ZERO = 처음).
## prefer = 바라는 쪽 (도, 화면 기준). HALF는 그 가운데 대장에게서 먼 쪽 먼저, 다 막혔으면 둘레를 훑는다.
## 어디로도 exit까지 못 가면 (아주 좁은 곳) 갈 수 있는 만큼으로 줄인다: 살 곳은 늘 있다.
static func place(kind: int, hero: Vector2, boss: Vector2, prefer: PackedFloat32Array, exit: float, now: Vector2, s: PilsalPushPlan.Space) -> Dictionary:
	var dirs: Array[Vector2] = []
	if now != Vector2.ZERO:
		dirs.append(now)
	var liked: Array[Vector2] = []
	for deg in prefer:
		liked.append(Vector2.from_angle(deg_to_rad(deg)))
	if kind == PilsalRange.Kind.HALF:
		liked.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.dot(hero - boss) > b.dot(hero - boss) + 0.01)
	dirs.append_array(liked)
	var first := liked[0] if not liked.is_empty() else Vector2.UP
	for i in int(360.0 / TURN):
		dirs.append(first.rotated(deg_to_rad(TURN * (ceili(i * 0.5) * (1 if i % 2 == 1 else -1)))))
	var best := {}
	var room := -1.0
	for d in dirs:
		var all := outs(kind, d, exit)
		var open := PackedVector2Array()
		var most := 0.0
		for o in all:
			var free := free_len(hero, o.normalized(), o.length() + PAST, s)
			most = maxf(most, free)
			if free >= o.length() + PAST - 0.5:
				open.append(o)
		if not open.is_empty():
			return {"dir": d, "exit": exit, "outs": open}
		if most > room:
			room = most
			best = {"dir": d}
	var need := outs(kind, best["dir"], 1.0)[0].length()
	var fit := maxf(room - PAST, 20.0) / need
	var left := PackedVector2Array()
	for o in outs(kind, best["dir"], fit):
		if free_len(hero, o.normalized(), o.length() + PAST, s) >= o.length():
			left.append(o)
	return {"dir": best["dir"], "exit": fit, "outs": left}
