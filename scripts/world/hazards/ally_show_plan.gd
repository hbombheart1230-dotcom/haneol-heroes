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
			w = maxf(w, d.hold + d.fade_out) if d.exit_time <= 0.0 else maxf(w, d.exit_start + d.exit_time + d.smoke_life)
		AllyShowData.Kind.RIDERS:
			w = d.sweep_time * 0.5 + sweep_tail(d, half_run) + d.puff_life
		AllyShowData.Kind.DRAGON:
			w = maxf(w, (0.5 + d.dragon_len) * d.dragon_time)  # 꼬리가 줄 끝을 지날 때까지
	return w + 0.05


## 배가 제자리에서 바깥(화면 밖 쪽)으로 비킨 거리(px, x)와 뱃머리가 든 기울기(라디안, y) (12-15 안 ㄱ·ㄴ·ㄹ):
## 예고 시작에 화면 밖에서 들어와 감속해 서고(enter), 쏠 때마다 반동으로 밀렸다 돌아오고(recoil), 친 뒤 가속해 빠져나간다(exit).
## launches = 쏘는 때들(u, 음수). 판정·박자와 무관 — 그리는 자리만.
static func ship_offset(u: float, warn: float, d: AllyShowData, width: float, launches: PackedFloat32Array) -> Vector2:
	var out := 0.0
	var tilt := 0.0
	if d.enter_time > 0.0:
		var t := clampf((u + warn) / d.enter_time, 0.0, 1.0)
		out += d.enter_from * width * pow(1.0 - t, maxf(d.enter_ease, 0.5))  # 들어와 물결을 가르며 감속해 선다 (지수 클수록 앞에서 빠름)
	for l in launches:
		var k := recoil_kick(u - l, d.recoil_time, d.recoil_peak)
		out += d.recoil_px * k
		tilt += deg_to_rad(d.recoil_tilt) * k
	if d.exit_time > 0.0 and u > d.exit_start:
		var t := (u - d.exit_start) / d.exit_time
		out += d.exit_to * width * pow(t, maxf(d.exit_ease, 0.5))  # 천천히 떠나 점점 빨라진다
		tilt += deg_to_rad(d.exit_tilt) * minf(t, 1.0)
	return Vector2(out, tilt)


## 반동 모양 0 → 1 → 0: 쏜 뒤 peak 비율까지 밀려(감속) 꼭대기 1, 나머지 동안 천천히 돌아온다 (age = 쏜 뒤 초).
## 꼭대기를 포구 불이 바랜 뒤로 두어 밀림·기울기가 불에 묻히지 않게 (12-15 Codex).
static func recoil_kick(age: float, time: float, peak: float = 0.12) -> float:
	if time <= 0.0 or age < 0.0 or age >= time:
		return 0.0
	var x := age / time
	var p := clampf(peak, 0.01, 0.9)
	if x < p:
		var r := x / p
		return 1.0 - (1.0 - r) * (1.0 - r)
	var back := (x - p) / (1.0 - p)
	return (1.0 - back) * (1.0 - back)


## 움직이는 배의 보이는 정도: 들어오는 배는 화면 밖에서 시작하니 짧게(0.12초) 차오르고, 빠지는 배는 끝 30% 동안 바랜다.
## 들어옴·빠짐 시간이 0이면 예전 body_alpha 그대로.
static func ship_alpha(u: float, warn: float, d: AllyShowData) -> float:
	var a := body_alpha(u, warn, d.fade_in, d.hold, d.fade_out)
	if d.enter_time > 0.0 and u < 0.0:
		a = clampf((u + warn) / 0.12, 0.0, 1.0)
	if d.exit_time > 0.0 and u >= 0.0:
		a = clampf(1.0 - (u - d.exit_start - d.exit_time * 0.7) / (d.exit_time * 0.3), 0.0, 1.0)
	return a


## 배 물결 진하기 0~1: 두 모습(0.04초 앞, 지금) 사이 움직인 빠르기 / wake_speed.
static func ship_speed(before: Vector3, now: Vector3, d: AllyShowData) -> float:
	return clampf(Vector2(now.x - before.x, now.y - before.y).length() / 0.04 / maxf(d.wake_speed, 1.0), 0.0, 1.0)


## 그림만 더하는 자리 (12-16 "크게크게"): 진짜 자리 뒤에 진짜 자리 둘레 ±extra_spread의 extra_spots개 (화면 안쪽으로 당김).
static func with_extras(real: PackedVector2Array, d: AllyShowData, view: Rect2, rng: RandomNumberGenerator) -> PackedVector2Array:
	var out := real.duplicate()
	if real.is_empty():
		return out
	var inner := view.grow(-60.0)
	for k in d.extra_spots:
		var p := real[k % real.size()] + Vector2(rng.randf_range(-1.0, 1.0) * d.extra_spread.x, rng.randf_range(-1.0, 1.0) * d.extra_spread.y)
		out.append(Vector2(clampf(p.x, inner.position.x, inner.end.x), clampf(p.y, inner.position.y, inner.end.y)))
	return out
