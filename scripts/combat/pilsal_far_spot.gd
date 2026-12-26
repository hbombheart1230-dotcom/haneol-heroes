class_name PilsalFarSpot
extends RefCounted
## 필살 답 물체를 대장에게서 멀리 놓을 자리 (순수 계산, 12-22 사용자 "그냥 뚜까패다보면 얻어걸림" → 답 물체는 대장 곁에 두지 않는다).
## from에서 dir 쪽 px에 가장 가까운 자리: 걸을 수 있는 곳 · 단단한 소품 밖 · 대장에게서 min_boss 넘게 · (view가 있으면) 보이는 화면 안 · 거인 몸 그림 뒤가 아닌 곳.

const TURN := 15.0
const SCALES: Array[float] = [1.0, 0.85, 1.15, 0.7]


## 자리가 없으면 화면 → 전장 여백(wide, AnswerView.reach · 단추에 걸리는 띠 avoid는 빼고) → 곧은 길 조건을 차례로 풀고, 그래도 없으면 Vector2.INF. walker = 걸어갈 영웅 자리 (INF = 길은 안 봄).
static func pick(from: Vector2, dir: Vector2, px: float, min_boss: float, view: Rect2, s: PilsalPushPlan.Space, walker := Vector2.INF, wide := Rect2(), avoid := Rect2()) -> Vector2:
	for step: Array in [[view, walker, Rect2()], [wide, walker, avoid], [view, Vector2.INF, Rect2()], [wide, Vector2.INF, avoid], [wide, walker, Rect2()], [Rect2(), walker, Rect2()], [Rect2(), Vector2.INF, Rect2()]]:
		var at := _scan(from, dir, px, min_boss, step[0], s, step[1], step[2])
		if at.is_finite():
			return at
	return Vector2.INF


## 순수: a에서 b까지 곧장 걸을 수 있나 (전장 안 · 단단한 소품에 안 걸림) — 통 앞에서 항아리에 막혀 못 가던 판 (소다 12-22 재기).
static func clear_walk(a: Vector2, b: Vector2, s: PilsalPushPlan.Space) -> bool:
	var n := maxi(ceili(a.distance_to(b) / 30.0), 1)
	for i in range(1, n + 1):
		if not WalkArea.contains(s.area, a.lerp(b, float(i) / n)):
			return false
	for c in s.rocks:
		var o := Vector2(c.x, c.y)
		if Geometry2D.get_closest_point_to_segment(o, a, b).distance_to(o) < c.z + s.body_r:
			return false
	return true


static func _scan(from: Vector2, dir: Vector2, px: float, min_boss: float, view: Rect2, s: PilsalPushPlan.Space, walker: Vector2, avoid: Rect2 = Rect2()) -> Vector2:
	var face := dir.normalized() if dir.length_squared() > 0.0001 else Vector2.DOWN
	for i in int(180.0 / TURN) + 1:  # 바라던 쪽에서 가까운 것부터, 좌우 번갈아
		for side: float in ([1.0] if i == 0 else [1.0, -1.0]):
			for k in SCALES:
				var at := from + face.rotated(deg_to_rad(i * TURN * side)) * px * k
				if at.distance_to(s.boss) >= min_boss and WalkArea.contains(s.area, at) and not s.bumps(from, at) and not s.hidden(at) \
						and (not view.has_area() or view.has_point(at)) and not avoid.has_point(at) and (not walker.is_finite() or clear_walk(walker, at, s)):
					return at
	return Vector2.INF


## 순수: 둘레 자리 count개 — 영웅·우두머리에게서 spread_gap 넘게, 서로 가장 멀리.
static func spread(center: Vector2, hero: Vector2, boss_at: Vector2, d: PilsalAnswerData, r: Rect2) -> PackedVector2Array:
	var all := PackedVector2Array()
	for i in 16:
		var p := PilsalAnswerSpots.clamp_into(center + Vector2.from_angle(TAU * i / 16.0) * d.far_px, r)
		if p.distance_to(hero) >= d.spread_gap and p.distance_to(boss_at) >= d.spread_gap:
			all.append(p)
	var out := PackedVector2Array()
	while out.size() < d.count and not all.is_empty():
		var best := 0
		var score := -INF
		for i in all.size():
			var near := INF
			for q in out:
				near = minf(near, all[i].distance_to(q))
			var v := near if not out.is_empty() else -absf(all[i].distance_to(hero) - d.far_px)
			if v > score:
				score = v
				best = i
		out.append(all[best])
		all.remove_at(best)
	return out
