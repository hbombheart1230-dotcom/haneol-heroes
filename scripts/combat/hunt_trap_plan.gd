class_name HuntTrapPlan
extends RefCounted
## 이만주 덫과 물러날 자리 (순수 계산, 12-23): 난수 없음 — 이만주·영웅·소품 자리로 갈린다.
## 덫 하나는 영웅이 곧 갈 수 있고, 어느 덫도 영웅이 이만주를 쫓아가는 길에는 없다 (저절로 꾀어지지 않게).

const GRID := 40.0
const WAYS := 20
const SIDE := 190.0
const TALL := 330.0


## 걸을 수 있고 화면 안이고 소품에 안 묻힌 자리.
static func ok(p: Vector2, view: Rect2, s: PilsalPushPlan.Space, room: float) -> bool:
	if (view.has_area() and not view.has_point(p)) or not WalkArea.contains(s.area, p):
		return false
	for c in s.rocks:
		if p.distance_to(Vector2(c.x, c.y)) < c.z + room:
			return false
	return true


## p가 a → b 길에서 떨어진 거리.
static func off_lane(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))


## 물러나 노릴 자리: 영웅에게서 perch 안팎, 위쪽·가까운 곳, 그리로 쫓아가는 길에 덫이 없는 곳.
static func perch(boss: Vector2, hero: Vector2, traps: PackedVector2Array, d: HuntTrapData, view: Rect2, s: PilsalPushPlan.Space) -> Vector2:
	var best := boss
	var low := INF
	for r: float in [d.perch, d.perch * 0.85, d.perch * 0.7]:
		for i in WAYS:
			var p := hero + Vector2.from_angle(TAU * i / WAYS) * r
			if not ok(p, view, s, s.boss_r):
				continue
			var k := p.distance_to(boss) * 0.25 + maxf(p.y - hero.y, 0.0) * 0.35 + (d.perch - r) * 0.8  # 위쪽 먼저: 큰 몸이 영웅을 안 가림
			k += maxf(absf(p.x - hero.x) - SIDE, 0.0)  # 세로 화면: 옆으로 멀면 잘린다
			for t in traps:
				k += maxf(d.lane - off_lane(t, hero, p), 0.0) * 2.0 + maxf(d.boss_gap - p.distance_to(t), 0.0) * 1.5
			if k < low:
				low = k
				best = p
	return best


## 덫을 놓을 수 있는 자리 (격자).
static func _spots(box: Rect2, from: Vector2, hero: Vector2, gap: float, d: HuntTrapData, view: Rect2, s: PilsalPushPlan.Space) -> Array[Vector2]:
	var all: Array[Vector2] = []
	var y := box.position.y + 20.0
	while y <= box.end.y - 10.0:
		var x := box.position.x + 20.0
		while x <= box.end.x - 10.0:
			var p := Vector2(x, y)
			if p.distance_to(hero) >= d.hero_gap and p.distance_to(from) >= gap and off_lane(p, hero, from) >= d.lane and ok(p, view, s, 46.0):
				all.append(p)
			x += GRID
		y += GRID
	return all


## 덫 자리 n개 (첫째 = 영웅에게서 walk_max 안).
static func place(from: Vector2, hero: Vector2, n: int, d: HuntTrapData, view: Rect2, s: PilsalPushPlan.Space) -> PackedVector2Array:
	var box := view if view.has_area() else Rect2(hero - Vector2(300, 380), Vector2(600, 760))
	var all: Array[Vector2] = []
	for gap: float in [d.boss_gap, d.boss_gap * 0.8]:  # 구석이라 가까운 자리가 없으면 이만주 쪽으로 조금 더
		all = _spots(box, from, hero, gap, d, view, s)
		if all.any(func(p: Vector2) -> bool: return p.distance_to(hero) <= d.walk_max):
			break
	var out := PackedVector2Array()
	while out.size() < n and not all.is_empty():
		var best := -1
		var score := -INF
		for i in all.size():
			var far := all[i].distance_to(hero)
			var v := -absf(far - 225.0) * 0.5 - (1000.0 if far > d.walk_max and out.is_empty() else 0.0)
			if out.is_empty():  # 첫 덫 곁에 서도 이만주가 화면 안에
				v -= maxf(absf(all[i].x - from.x) - SIDE, 0.0) * 1.5 + maxf(absf(all[i].y - from.y) - TALL, 0.0) * 1.5
			for q in out:
				var gap := all[i].distance_to(q)
				v += minf(gap, 340.0) - (3000.0 if gap < d.apart else 0.0)
			if v > score:
				score = v
				best = i
		if not out.is_empty() and score < -2000.0:
			break  # 서로 붙은 자리뿐: 덜 놓는다
		out.append(all[best])
		all.remove_at(best)
	return out


## 내달아 빠질 쪽: 떨어질 자리 밖까지 트인 곳 가운데 이만주에게서 비켜난 쪽.
static func escape(hero: Vector2, boss: Vector2, need: float, view: Rect2, s: PilsalPushPlan.Space) -> Vector2:
	var best := Vector2.DOWN
	var score := -INF
	var from := (hero - boss).normalized()
	for i in 16:
		var w := Vector2.from_angle(TAU * i / 16.0)
		var v := 0.0
		for k: float in [0.4, 0.7, 1.0]:
			v += 1.0 if ok(hero + w * need * k, view, s, s.body_r) else -2.0
		v += w.dot(from) * 0.4
		if v > score:
			score = v
			best = w
	return best
