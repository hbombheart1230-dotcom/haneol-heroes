class_name CraneWingPlan
extends RefCounted
## 학익진의 순수 계산 (CraneWingData): 때 u의 날개 줄·배 자리. side = -1 왼쪽 / +1 오른쪽. 그리기와 시험이 같이 쓴다.


## 날개 줄의 네 점 (오른 날개, 화면 몫).
static func arm(d: CraneWingData, u: float) -> PackedVector2Array:
	var c := smoothstep(d.close.x, d.close.y, u)
	var out := PackedVector2Array()
	for i in 4:
		out.append(d.arm_open[i].lerp(d.arm_shut[i], c))
	return out


static func arm_at(a: PackedVector2Array, t: float) -> Vector2:
	return a[0].bezier_interpolate(a[1], a[2], a[3], t)


## 배 slot(0 = 가운데 ~ 끝)이 제자리까지 노 저어 온 몫 (0~1).
static func sailed(d: CraneWingData, slot: int, u: float, warn: float) -> float:
	var t := (u + warn - d.sail_step * (d.slots.size() - 1 - slot)) / maxf(d.sail_time, 0.01)
	return 1.0 - pow(1.0 - clampf(t, 0.0, 1.0), 2.2)


## 배 자리 (화면 가운데 기준 px).
static func ship_at(d: CraneWingData, slot: int, side: float, u: float, warn: float, size: Vector2) -> Vector2:
	var v := lerpf(d.sail_from, d.slots[slot], sailed(d, slot, u, warn))
	var p := arm_at(arm(d, u), maxf(v, 0.0)) * size
	p.y += maxf(-v, 0.0) * size.y * 1.2  # 줄이 시작하기 전: 화면 아래에서
	p.x += size.x * 0.9 * pow(maxf(u - d.ship_leave.x, 0.0), 1.5)
	return Vector2(p.x * side, p.y)


## 물길 머리가 간 자리 (줄 위 0~1): 끝 배를 따라간다.
static func water_head(d: CraneWingData, u: float, warn: float) -> float:
	var last := d.slots.size() - 1
	return maxf(lerpf(d.sail_from, d.slots[last], sailed(d, last, u, warn)), 0.0)


## 쏘는 차례 n(0 = 왼 날개 끝 … 2×배-1 = 오른 날개 끝)의 (slot, side).
static func ship_of(d: CraneWingData, n: int) -> Vector2i:
	var c := d.slots.size()
	return Vector2i(c - 1 - n, -1) if n < c else Vector2i(n - c, 1)


## 물기둥 낱장 번호 (-1 = 없음).
static func pillar_cell(d: CraneWingData, age: float) -> int:
	var f := floori(age / maxf(d.pillar_frame, 0.001))
	return f if age >= 0.0 and f < 6 else -1
