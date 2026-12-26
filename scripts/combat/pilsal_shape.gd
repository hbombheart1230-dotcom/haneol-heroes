class_name PilsalShape
extends RefCounted
## 필살 마지막 타의 새 모양 (12-23 사용자 "필살기도 다 똑같네 대장들, 원형 피하기"): 순수 계산 한 곳.
## 판정(PilsalRange.hits) · 예고 그림(PilsalRangeView) · 치는 획(PilsalShapeFx)이 모두 zones()의 같은 다각형을 쓴다 — 그림과 판정이 어긋나지 않게.
##   HALF  반쪽: 가운데에서 dir 쪽 exit px에 그은 줄 뒤가 모두 위험. dir 쪽으로만 산다.
##   LANE  가로지르는 띠: dir을 따라 반 너비 exit. 양옆으로 산다 (갈로한 말 떼).
##   POCKET 한 자리만 빼고 온 곳: dir 쪽에 반지름 size인 살 곳 하나 (끝까지 exit). 대장이 그 한가운데로 뛰어 앉는다 (오이당).
##   FAN   대장이 dir 쪽 코앞에 뛰어내려 등 뒤만 빼고 모두: 꼭짓점이 exit 앞, 반각 size(도)만 산다 (소다).
##   PAIR  안전한 골목 둘: dir과 그 반대쪽으로 exit 앞에서 시작해 끝없이, 반 너비 size (모용희, 눈보라 속 잔잔한 길).
##   RAYS  금 셋: 영웅 자리에서 120도씩, 반 너비 exit. 금 사이로 산다 — 끝까지 exit ÷ sin 60 (이만주).
##   TWICE 두 번: 살 곳 쪽 반에 먼저 떨어지고 (pilsal_range_first초), 칠 때 영웅 쪽 반에. 먼저 떨어진 쪽으로 (오시와케). 판정은 HALF.
##   FOLD  접힘: 골목 하나 — 양옆에서 접혀 들어와 dir 쪽 긴 틈(반 너비 size)만 남는다 (묵포공).
##         둘 다 살 곳이 내닫는 쪽으로 길다: 손을 안 떼고 끝까지 내달아도 지나치지 않는다 (메인 12-23).
##   CROSS 엇갈린 두 줄: dir과 그 직각으로 반 너비 exit인 두 줄. 네 틈이 산다 (가장 가까운 살 곳 = exit × √2).
## 살 곳까지는 걸어서 못 나가고 (반응 0.35초 뒤 가장 빠른 순신 177px) 내닫기 한 번이면, 그 뒤 안 걸어도 나가게 (가장 짧은 광개토 233px) 180~200에 둔다.
## 반쪽은 30도까지 빗나가도, 엇갈린 두 줄은 틈이 좁아 내닫기만으로는 8도, 이어 걸으면 20도까지 빗나가도 산다.

## 다각형 반 길이 (판정: 전장보다 넉넉히) · 그림용 (화면보다 넉넉히).
const FAR := 4000.0
const VIEW := 1200.0
## 오이당: 살 곳이 내닫는 쪽으로 이만큼 길다 (손을 안 뗀 순신이 곁을 지나쳐 맞던 것, 12-23 재기).
const POCKET_LONG := 130.0
## 소다: 꼭짓점에서 영웅 쪽으로 이만큼 앞에 선다 (꼭짓점은 등 뒤).
const FAN_STAND := 65.0
## 소다: 발이 영웅보다 이만큼 위에 (그림 앞뒤 차례): 큰 몸이 영웅과 등 뒤 살 곳을 덮지 않고 영웅이 앞에 보이게 (12-23 영상).
const FAN_BACK := Vector2(0, -40)
## 살 곳 줄을 넘어 이만큼 더 갈 수 있어야 트인 쪽.
const PAST := 40.0
const STEP := 20.0
const TURN := 15.0


## 이 파일이 셈하는 모양인가 (원·띠는 예전 PilsalRange 그대로).
static func made(kind: int) -> bool:
	return kind >= PilsalRange.Kind.HALF


## 대장이 범위에 맞춰 뛰어 앉는 모양인가: 옮겨 서는 것이 곧 예고다 (PilsalHop).
static func hops(kind: int) -> bool:
	return kind == PilsalRange.Kind.POCKET or kind == PilsalRange.Kind.FAN


## 뛰어 앉을 자리 (범위 가운데에서).
static func stand(kind: int, dir: Vector2, exit: float, size: float) -> Vector2:
	return dir * (exit + size + POCKET_LONG * 0.5) if kind == PilsalRange.Kind.POCKET else dir * (exit - FAN_STAND) + FAN_BACK


## 위험한 다각형들. far = 반 길이.
static func zones(kind: int, c: Vector2, dir: Vector2, exit: float, far: float = FAR, size: float = 0.0) -> Array[PackedVector2Array]:
	match kind:
		PilsalRange.Kind.HALF:
			return [_quad(c + dir * (exit - far) * 0.5, dir, (exit + far) * 0.5, far)]
		PilsalRange.Kind.TWICE:
			return zones(PilsalRange.Kind.HALF, c, dir, exit, far)
		PilsalRange.Kind.FOLD:
			var out: Array[PackedVector2Array] = [_quad(c + dir * (exit - far) * 0.5, dir, (exit + far) * 0.5, far)]
			out.append_array(_walls(c, dir, exit, size, far))
			return out
		PilsalRange.Kind.RAYS:
			var out: Array[PackedVector2Array] = []
			for i in 3:
				var a := -dir.rotated(TAU * i / 3.0)
				out.append(_quad(c + a * far * 0.5, a, far * 0.5, exit))
			return out
		PilsalRange.Kind.PAIR:
			var out: Array[PackedVector2Array] = [_quad(c, dir, exit, far)]
			out.append_array(_walls(c, dir, exit, size, far))
			out.append_array(_walls(c, -dir, exit, size, far))
			return out
		PilsalRange.Kind.CROSS:
			return [_quad(c, dir, far, exit), _quad(c, dir.orthogonal(), far, exit)]
		PilsalRange.Kind.LANE:
			return [_quad(c, dir, far, exit)]
		PilsalRange.Kind.POCKET:  # 바깥 원과 살 곳 원을 틈 없는 다리로 이은 한 다각형
			var hole := capsule(c + dir * (exit + size), dir, size)
			hole.reverse()
			var out := capsule(c + dir * (exit + size), dir, far)
			out.append_array(hole)
			return [out]
		PilsalRange.Kind.FAN:
			var tip := c + dir * exit
			var pie := PackedVector2Array([tip])
			pie.append_array(arc(tip, -dir, PI - deg_to_rad(size), far))
			return [pie]
	return []


## 골목 양옆의 두 벽: exit 앞부터 far까지, 골목 반 너비 size.
static func _walls(c: Vector2, dir: Vector2, exit: float, size: float, far: float) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for side: float in [1.0, -1.0]:
		out.append(_quad(c + dir * (exit + far) * 0.5 + dir.orthogonal() * side * (size + far) * 0.5, dir, (far - exit) * 0.5, (far - size) * 0.5))
	return out


## 골목 테 (ㄷ 꼴): 먼 쪽 한 옆 → 어귀 → 먼 쪽 다른 옆.
static func _mouth(c: Vector2, dir: Vector2, exit: float, size: float) -> PackedVector2Array:
	var o := dir.orthogonal() * size
	return PackedVector2Array([c + dir * VIEW - o, c + dir * exit - o, c + dir * exit + o, c + dir * VIEW + o])


## 호: 가운데 at, 바라보는 쪽 dir에서 양쪽으로 half(rad), 반지름 r.
static func arc(at: Vector2, dir: Vector2, half: float, r: float, n: int = 36) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n + 1:
		pts.append(at + dir.rotated(lerpf(-half, half, float(i) / n)) * r)
	return pts


## 길쭉한 원: at 둘레 반지름 r을 dir 쪽으로 POCKET_LONG만큼 늘인 둘레 (끝점 = 첫점).
static func capsule(at: Vector2, dir: Vector2, r: float, n: int = 36) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n + 1:
		var a := lerpf(-PI, PI, float(i) / n)
		pts.append(at + dir.rotated(a) * r + (dir * POCKET_LONG if absf(a) < PI * 0.5 else Vector2.ZERO))
	return pts


## 예고 테를 그을 줄들 (살 곳과 맞닿은 데만 — 화면 밖 끝은 뺀다).
static func edges(kind: int, c: Vector2, dir: Vector2, exit: float, size: float = 0.0) -> Array[PackedVector2Array]:
	match kind:
		PilsalRange.Kind.HALF:
			var o := dir.orthogonal() * VIEW
			return [PackedVector2Array([c + dir * exit - o, c + dir * exit + o])]
		PilsalRange.Kind.TWICE:
			return edges(PilsalRange.Kind.HALF, c, dir, exit)
		PilsalRange.Kind.FOLD:
			return [_mouth(c, dir, exit, size)]
		PilsalRange.Kind.PAIR:
			return [_mouth(c, dir, exit, size), _mouth(c, -dir, exit, size)]
		PilsalRange.Kind.RAYS:
			var out: Array[PackedVector2Array] = []
			for o in outs(kind, dir, exit):
				var g := o.normalized()
				out.append(PackedVector2Array([c + o + g.rotated(-PI / 3.0) * VIEW, c + o, c + o + g.rotated(PI / 3.0) * VIEW]))
			return out
		PilsalRange.Kind.LANE:
			var o := dir.orthogonal() * exit
			return [PackedVector2Array([c + o - dir * VIEW, c + o + dir * VIEW]), PackedVector2Array([c - o - dir * VIEW, c - o + dir * VIEW])]
		PilsalRange.Kind.CROSS:
			var out: Array[PackedVector2Array] = []
			for i in 4:  # 틈마다 ㄱ자 하나
				var a := dir.rotated(PI * 0.5 * i)
				var b := a.orthogonal() * -1.0
				var v := c + (a + b) * exit
				out.append(PackedVector2Array([v + a * VIEW, v, v + b * VIEW]))
			return out
		PilsalRange.Kind.POCKET:
			return [capsule(c + dir * (exit + size), dir, size, 18)]
		PilsalRange.Kind.FAN:
			var tip := c + dir * exit
			var h := deg_to_rad(size)
			return [PackedVector2Array([tip + dir.rotated(-h) * VIEW, tip, tip + dir.rotated(h) * VIEW])]
	return []


static func _quad(c: Vector2, along: Vector2, half_len: float, half_width: float) -> PackedVector2Array:
	var a := along * half_len
	var b := along.orthogonal() * half_width
	return PackedVector2Array([c - a - b, c + a - b, c + a + b, c - a + b])


static func inside(kind: int, c: Vector2, dir: Vector2, exit: float, p: Vector2, size: float = 0.0) -> bool:
	for z in zones(kind, c, dir, exit, FAR, size):
		if _holds(z, p):
			return true
	return false


## 다각형 안인가, 선 위도 안 (맞붙은 칸 사이 — 이만주 금 셋이 만나는 가운데가 바로 영웅이 섰던 자리다).
## 엔진의 is_point_in_polygon은 드물게 거꾸로 답해 안전한 자리에서 맞을 수 있다 (WalkArea.crossed 설명, 12-26).
static func _holds(z: PackedVector2Array, p: Vector2) -> bool:
	if WalkArea.crossed(z, p):
		return true
	for i in z.size():
		if Geometry2D.get_closest_point_to_segment(p, z[i], z[(i + 1) % z.size()]).distance_squared_to(p) < 0.0025:
			return true
	return false


## 가운데에서 살 곳 끝까지의 벡터들 (가장 가까운 길).
static func outs(kind: int, dir: Vector2, exit: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	if kind in [PilsalRange.Kind.HALF, PilsalRange.Kind.TWICE, PilsalRange.Kind.FOLD] or hops(kind):
		out.append(dir * exit)
	elif kind == PilsalRange.Kind.PAIR:
		out.append_array([dir * exit, dir * -exit])
	elif kind == PilsalRange.Kind.RAYS:
		for i in 3:
			out.append(dir.rotated(TAU * i / 3.0) * exit / sin(PI / 3.0))
	elif kind == PilsalRange.Kind.LANE:
		out.append_array([dir.orthogonal() * exit, dir.orthogonal() * -exit])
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


## 대장이 설 수 있는 자리인가 (전장 안 · 단단한 소품 밖).
static func _clear_spot(at: Vector2, s: PilsalPushPlan.Space) -> bool:
	return WalkArea.contains(s.area, at) and not Array(s.rocks).any(func(c: Vector3) -> bool: return at.distance_to(Vector2(c.x, c.y)) < c.z + 20.0)


## 어디에 놓을까: {dir, exit, outs}. now = 지금 놓인 쪽 (아직 트여 있으면 그대로 — 예고가 이리저리 뒤집히지 않게, ZERO = 처음).
## prefer = 바라는 쪽 (도, 화면 기준, 비면 영웅에서 대장 쪽). HALF는 그 가운데 대장에게서 먼 쪽 먼저, 다 막혔으면 둘레를 훑는다.
## 어디로도 exit까지 못 가면 (아주 좁은 곳) 갈 수 있는 만큼으로 줄인다: 살 곳은 늘 있다.
static func place(kind: int, hero: Vector2, boss: Vector2, prefer: PackedFloat32Array, exit: float, now: Vector2, s: PilsalPushPlan.Space, size: float = 0.0) -> Dictionary:
	var dirs: Array[Vector2] = []
	var liked: Array[Vector2] = []
	for deg in prefer:
		liked.append(Vector2.from_angle(deg_to_rad(deg)))
	if liked.is_empty():
		liked.append((boss - hero).normalized() if boss.distance_to(hero) > 1.0 else Vector2.UP)
	if kind == PilsalRange.Kind.HALF or kind == PilsalRange.Kind.TWICE:
		liked.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.dot(hero - boss) > b.dot(hero - boss) + 0.01)
	elif kind == PilsalRange.Kind.FAN:  # 가까운 쪽에 뛰어내린다
		liked.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.dot(boss - hero) > b.dot(boss - hero) + 0.01)
	if now != Vector2.ZERO and liked.any(func(a: Vector2) -> bool: return a.dot(now) > 0.99):
		dirs.append(now)
	dirs.append_array(liked)
	if now != Vector2.ZERO:  # 막혀서 고른 다른 쪽은, 바라는 쪽이 트이면 양보한다
		dirs.append(now)
	var first := liked[0]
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
		if not open.is_empty() and (not hops(kind) or _clear_spot(hero + stand(kind, d, exit, size), s)):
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
