class_name PilsalVinePath
extends RefCounted
## 묵포공 덩굴 밑그림 길 (순수 계산, 12-23): 보이는 전장을 굽이지는 한 줄. 난수 없음 — 대장·영웅·소품 자리로 모양이 갈린다.
## 굽이 모양 몇 가지를 대장 둘레로 비켜 세운 뒤, 걸을 수 있고 · 굽이끼리 안 붙고 · 한 끝이 영웅 가까이(붙지는 않게) 오는 것을 고른다.

const STEP := 24.0  ## 칸 사이 (px): 채우기·그림이 함께 쓰는 마디
const RAW := 44
const WAVES: Array[float] = [1.5, 1.0, 2.0]
const LANE := 105.0  ## 굽이끼리 이보다 가까우면 어느 줄을 걷는지 안 읽힘
const NEAR := Vector2(115.0, 150.0)  ## 가까운 끝까지 영웅 거리: 이만큼은 떨어지고, 이보다 멀면 손해
## 덩굴이 자라는 넓이: 넓은 화면(접는 폰 안쪽)에서도 세로 화면만큼만, 영웅과 대장 사이에 — 가까운 끝이 멀어 못 긋던 것 (12-23 검토).
const ROOM := Vector2(560.0, 760.0)
const GOOD := 0.6  ## 이보다 좋으면 더 안 찾는다


## 덩굴 마디 자리 (STEP 간격). 첫 마디 = 영웅에게 가까운 끝.
static func make(hero: Vector2, boss: Vector2, want: float, gap: float, view: Rect2, s: PilsalPushPlan.Space) -> PackedVector2Array:
	view = near_view(view, hero.lerp(boss, 0.4))
	var best := PackedVector2Array()
	var low := INF
	var c := view.get_center()
	var cells := maxi(int(want / STEP), 8) + 1
	for w in WAVES:
		for lay: Array in [[0.0, view.size.x, view.size.y], [PI * 0.5, view.size.y, view.size.x], [0.35, view.size.x * 0.9, view.size.y * 0.85], [-0.35, view.size.x * 0.9, view.size.y * 0.85]]:
			for m: float in [1.0, -1.0]:
				var p := _around(_wave(c, lay[0], lay[1] * 0.5 * m, lay[2], w), view, boss, gap, s.area)
				var q := _even(_around(_smooth(p, 3), view, boss, gap, s.area))
				var spare := maxi(q.size() - cells, 0)
				for from: int in ([0] if spare == 0 else [0, spare / 2, spare]):
					var cut := q.slice(from, mini(from + cells, q.size()))
					var k := cost(cut, hero, boss, gap, view, s, cells)
					if k < low:
						low = k
						best = cut
					if low < GOOD:
						return _near_first(best, hero)
	return _near_first(best, hero)


## 순수: view 안에서 ROOM만큼만, at에 가장 가깝게.
static func near_view(view: Rect2, at: Vector2) -> Rect2:
	var size := view.size.min(ROOM)
	return Rect2((at - size * 0.5).clamp(view.position, view.end - size), size)


static func _near_first(p: PackedVector2Array, hero: Vector2) -> PackedVector2Array:
	if p.size() > 1 and p[-1].distance_squared_to(hero) < p[0].distance_squared_to(hero):
		p.reverse()
	return p


static func _wave(c: Vector2, turn: float, amp: float, long: float, waves: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var phase := PI * 0.5 if int(waves * 2.0) % 2 == 1 else 0.0
	for i in RAW + 1:
		var u := float(i) / RAW - 0.5
		out.append(c + Vector2(amp * sin(TAU * waves * u + phase), u * long).rotated(turn))
	return out


## 화면 안으로, 대장 둘레 gap 밖으로, 걸을 수 있는 곳 안으로.
static func _around(p: PackedVector2Array, view: Rect2, boss: Vector2, gap: float, area: PackedVector2Array) -> PackedVector2Array:
	for i in p.size():
		var at := p[i].clamp(view.position, view.end)
		var off := at - boss
		if off.length() < gap:
			at = boss + (off.normalized() if off.length() > 1.0 else Vector2.DOWN) * gap
		p[i] = WalkArea.clamp_point(area, at)
	return p


static func _smooth(p: PackedVector2Array, times: int) -> PackedVector2Array:
	for n in times:
		var was := p.duplicate()
		for i in range(1, p.size() - 1):
			p[i] = (was[i - 1] + was[i] * 2.0 + was[i + 1]) * 0.25
	return p


## 고른 간격(STEP)으로 다시 찍는다.
static func _even(p: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array([p[0]])
	var left := STEP
	for i in range(1, p.size()):
		var a := p[i - 1]
		var len := a.distance_to(p[i])
		var t := left
		while t <= len:
			out.append(a.lerp(p[i], t / len))
			t += STEP
		left = t - len
	return out


## 작을수록 좋은 길 (0 = 흠 없음). 못 걷는 마디가 가장 크다.
static func cost(p: PackedVector2Array, hero: Vector2, boss: Vector2, gap: float, view: Rect2, s: PilsalPushPlan.Space, cells: int) -> float:
	if p.size() < 2:
		return INF
	var k := absf(p.size() - cells) * 0.6 + bad_count(p, boss, gap, view, s) * 3.0
	for i in range(0, p.size(), 3):
		for j in range(i + 9, p.size(), 3):
			if p[i].distance_squared_to(p[j]) < LANE * LANE:
				k += 1.2
	var near := minf(p[0].distance_to(hero), p[-1].distance_to(hero))
	return k + maxf(near - NEAR.y, 0.0) / 25.0 + maxf(NEAR.x - near, 0.0) / 10.0


## 걸을 수 없거나 화면 밖이거나 대장에게 붙은 마디 수.
static func bad_count(p: PackedVector2Array, boss: Vector2, gap: float, view: Rect2, s: PilsalPushPlan.Space) -> int:
	var n := 0
	var r := view.grow(2.0)
	for at in p:
		if not r.has_point(at) or at.distance_to(boss) < gap - 12.0 or not WalkArea.contains(s.area, at):
			n += 1
			continue
		for c in s.rocks:
			if at.distance_to(Vector2(c.x, c.y)) < c.z + 8.0:  # 몸이 소품 곁을 스치며 지나도 폭(vine_width) 안이라 채워진다
				n += 1
				break
	return n
