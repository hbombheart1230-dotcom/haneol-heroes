class_name AllyShowPlan
extends RefCounted
## 아군 사건 모습의 순수 계산 (AllyShowData): 시간 u는 치는 순간 = 0 (예고 중 음수, 친 뒤 양수).
## 판정·피해와 무관 — 그리는 자리·때만 정한다.


## 배마다 옆 가장자리 (-1 왼쪽 / +1 오른쪽): 자리가 화면 가운데 어느 쪽이냐로 가까운 가장자리, 모두 한쪽이면
## 하나 걸러 반대쪽 (학익진 양 날개 — 배가 한쪽에 몰리지 않게).
static func ship_sides(spots: PackedVector2Array, view: Rect2) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var cx := view.get_center().x
	var left := 0
	for s in spots:
		var side := -1.0 if s.x < cx else 1.0
		left += 1 if side < 0.0 else 0
		out.append(side)
	if spots.size() > 1 and (left == 0 or left == spots.size()):
		for i in range(1, out.size(), 2):
			out[i] = -out[i]
	return out


## 배 몸 가운데: 옆 가장자리에서 inset만큼 안쪽, 높이는 자리 높이 (화면 위아래 끝에 안 걸리게).
static func ship_anchor(spot: Vector2, view: Rect2, side: float, size: Vector2, inset: float) -> Vector2:
	var x := view.end.x - inset - size.x * 0.5 if side > 0.0 else view.position.x + inset + size.x * 0.5
	var y := clampf(spot.y, view.position.y + size.y * 0.6, view.end.y - size.y * 0.6)  # 몸 반높이 + 10% (돛·노가 화면 끝에 안 잘리게)
	return Vector2(x, y)


## 날아가는 것의 진행 0 → 1 (u = -flight에 떠나 u = 0에 닿는다). 범위 밖이면 -1.
static func flight_ratio(u: float, flight: float) -> float:
	if flight <= 0.0 or u < -flight or u >= 0.0:
		return -1.0
	return 1.0 + u / flight


## 포물선 위 점 (화면 위쪽으로 arc만큼 솟는다).
static func arc_point(from: Vector2, to: Vector2, p: float, arc: float) -> Vector2:
	return from.lerp(to, p) + Vector2.UP * arc * 4.0 * p * (1.0 - p)


## 포물선 위 점 p의 나아가는 방향 (그림 돌림).
static func arc_dir(from: Vector2, to: Vector2, p: float, arc: float) -> Vector2:
	var v := (to - from) + Vector2.UP * arc * 4.0 * (1.0 - 2.0 * p)
	return v.normalized() if v.length_squared() > 0.01 else Vector2.RIGHT


## 기병 무리 가운데가 줄 가운데에서 떨어진 거리 (줄 방향, px): u = 0에 0, sweep초에 반길이*2를 지난다.
static func sweep_offset(u: float, half_run: float, sweep: float) -> float:
	return u / maxf(sweep, 0.01) * half_run * 2.0


## 달리는 동안인가 (무리 끝이 줄 끝 여유 안).
static func sweeping(u: float, sweep: float, tail: float) -> bool:
	return u >= -sweep * 0.5 and u <= sweep * 0.5 + tail


## 길에 떨군 먼지 k의 나이 (초): 무리가 그 자리를 지난 뒤 흐른 시간 (아직이면 음수).
static func dust_age(u: float, at: float, half_run: float, sweep: float) -> float:
	return u - at / maxf(half_run * 2.0, 1.0) * sweep


## 몸이 보이는 정도: 예고 시작부터 fade_in에 걸쳐 차오르고, 친 뒤 hold초 그대로, fade_out에 걸쳐 바랜다.
static func body_alpha(u: float, warn_time: float, fade_in: float, hold: float, fade_out: float) -> float:
	if u < 0.0:
		return clampf((u + warn_time) / maxf(fade_in, 0.01), 0.0, 1.0)
	return clampf(1.0 - (u - hold) / maxf(fade_out, 0.01), 0.0, 1.0)


## 연기 한 덩이: 나이 age(0 → life)에 크기 1 → grow, 진하기 1 → 0 (앞 rise 비율 동안 빨리 차오름). 범위 밖이면 Vector2(-1, 0).
static func puff(age: float, life: float, grow: float, rise: float = 0.15) -> Vector2:
	if age < 0.0 or age > life or life <= 0.0:
		return Vector2(-1.0, 0.0)
	var t := age / life
	var a := clampf(t / maxf(rise, 0.001), 0.0, 1.0) * (1.0 - t)
	return Vector2(lerpf(1.0, grow, sqrt(t)), a)


## 기병 무리 맨 뒤가 머리보다 늦는 시간(초): 머리가 줄 끝 여유(half_run)에 닿은 뒤에도 뒤 무리가 다 빠져나갈 때까지 달린다.
static func sweep_tail(d: AllyShowData, half_run: float) -> float:
	var back := float(maxi(d.body_count, 1) - 1) * d.body_gap * 0.5
	return back / maxf(half_run * 2.0 / maxf(d.sweep_time, 0.01), 1.0)


## 친 뒤 모습이 끝나는 때(초): 배·기병이 바래고, 연기·꽂힌 화살·먼지가 다 사라질 때까지 (+ 한 틱 여유).
## half_run = 기병 줄 반길이 + 몸 폭 (배·화살은 안 씀, 기병은 꼭 — 0이면 뒤 무리 늦음이 아주 길어진다: 12-13 촬영 도구가 빠뜨려 150초).
static func after_window(d: AllyShowData, half_run: float) -> float:
	var w := maxf(d.puff_life, d.stuck_time)
	match d.kind:
		AllyShowData.Kind.SHIPS:
			w = maxf(w, d.hold + d.fade_out)
		AllyShowData.Kind.RIDERS:
			w = d.sweep_time * 0.5 + sweep_tail(d, half_run) + d.puff_life
	return w + 0.05
