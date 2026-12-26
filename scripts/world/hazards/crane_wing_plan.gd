class_name CraneWingPlan
extends RefCounted
## 학익진 날개의 순수 계산 (CraneWingData): 때 u의 팔·깃·배 자리. side = -1 왼쪽 / +1 오른쪽. 그리기와 시험이 같이 쓴다.


## (펴진 몫, 오므라든 몫).
static func pose(d: CraneWingData, u: float, warn: float) -> Vector2:
	return Vector2(1.0 - pow(1.0 - clampf((u + warn) / maxf(d.open_time, 0.01), 0.0, 1.0), 2.4), smoothstep(d.close.x, d.close.y, u))


## 팔의 네 점 (오른 날개, 화면 몫).
static func arm(d: CraneWingData, u: float, warn: float) -> PackedVector2Array:
	var p := pose(d, u, warn)
	var out := PackedVector2Array()
	for i in 4:
		out.append(d.arm_fold[i].lerp(d.arm_open[i], p.x).lerp(d.arm_shut[i], p.y))
	return out


static func arm_at(a: PackedVector2Array, t: float) -> Vector2:
	return a[0].bezier_interpolate(a[1], a[2], a[3], t)


## 깃 i가 자란 몫 (0 = 아직).
static func grown(d: CraneWingData, i: int, u: float, warn: float) -> float:
	return smoothstep(0.0, 1.0, (u + warn - d.feather_delay - d.feather_step * i) / maxf(d.feather_time, 0.01))


## 깃 i의 길 (segs마디, 화면 가운데 기준 px): 팔에서 바깥 위로 벌어져 살짝 휜다.
static func feather(d: CraneWingData, i: int, side: float, u: float, warn: float, size: Vector2, segs: int) -> PackedVector2Array:
	var a := arm(d, u, warn)
	var k := float(i) / maxi(d.feathers - 1, 1)
	var v := lerpf(d.root_from, 1.0, k)
	var root := arm_at(a, v) * size
	var th := ((arm_at(a, minf(v + 0.01, 1.0)) - arm_at(a, v - 0.01)) * size).angle()
	var g := grown(d, i, u, warn)
	var spread := deg_to_rad(lerpf(d.spread_deg.x, d.spread_deg.y, k)) * lerpf(0.15, 1.0, g) * lerpf(1.0, d.close_spread, pose(d, u, warn).y)
	var along := Vector2.from_angle(th + spread)
	var long := lerpf(d.length.x, d.length.y, pow(k, 0.8)) * size.x * g
	var out := PackedVector2Array()
	for j in segs + 1:
		var t := float(j) / segs
		var p := root + along * long * t + Vector2(-along.y, along.x) * long * d.bow * 4.0 * t * (1.0 - t)
		out.append(Vector2(p.x * side, p.y))
	return out


## 배 slot(0 = 맨 아래 ~ ships-1 = 날개 끝)이 선 자리 (깃 끝, 화면 가운데 기준 px).
static func ship_at(d: CraneWingData, slot: int, side: float, u: float, warn: float, size: Vector2) -> Vector2:
	var i := feather_of(d, slot)
	var p := feather(d, i, side, u, warn, size, 1)[1]
	var out := size.x * (0.5 + d.ship_width * (d.ship_edge - 0.5))
	return Vector2(clampf(p.x, -out, out), p.y)


static func feather_of(d: CraneWingData, slot: int) -> int:
	return roundi(float(slot) * (d.feathers - 1) / maxi(d.ships - 1, 1))


## 쏘는 차례 n(0 = 왼 날개 끝 … 2×ships-1 = 오른 날개 끝)의 (slot, side).
static func ship_of(d: CraneWingData, n: int) -> Vector2i:
	return Vector2i(d.ships - 1 - n, -1) if n < d.ships else Vector2i(n - d.ships, 1)


## 사라지는 몫 (0 = 그대로, 1 = 다 갈라짐).
static func gone(d: CraneWingData, u: float) -> float:
	return smoothstep(d.leave.x, d.leave.y, u)
