class_name HuntTrapPlan
extends RefCounted
## 이만주 덫과 물러날 자리 (순수 계산, 12-23): 난수 없음 — 이만주·영웅·소품 자리로 갈린다.
## 늘 되는 답이 있게: 영웅이 walk_max 안을 걸어 설 수 있는 진짜 덫이 하나는 있다. 처음부터 이미 사이에 낀 덫은 없다.

const GRID := 44.0
const WAYS := 20


## 덫 at이 from → hero 도약을 문다: 길에서 bite 안, 영웅이 덫 뒤 behind 안.
static func blocks(from: Vector2, hero: Vector2, at: Vector2, d: HuntTrapData) -> bool:
	var line := hero - from
	var far := line.length()
	if far < 1.0:
		return false
	var u := line / far
	var along := (at - from).dot(u)
	return along > 40.0 and far - along >= d.behind.x and far - along <= d.behind.y and absf((at - from).cross(u)) <= d.bite


## 덫 뒤 설 자리.
static func stand_at(from: Vector2, at: Vector2, d: HuntTrapData) -> Vector2:
	return at + (at - from).normalized() * lerpf(d.behind.x, d.behind.y, 0.42)


## 걸을 수 있고 화면 안이고 소품에 안 묻힌 자리.
static func ok(p: Vector2, view: Rect2, s: PilsalPushPlan.Space, room: float) -> bool:
	if (view.has_area() and not view.has_point(p)) or not WalkArea.contains(s.area, p):
		return false
	for c in s.rocks:
		if p.distance_to(Vector2(c.x, c.y)) < c.z + room:
			return false
	return true


## 이만주가 from에 있을 때 영웅이 덫 at 뒤로 가는 거리 (px, 못 서면 INF). 덫을 밟지 않게 돌아가는 몫을 조금 더한다.
static func walk(from: Vector2, hero: Vector2, at: Vector2, d: HuntTrapData, view: Rect2, s: PilsalPushPlan.Space) -> float:
	var to := stand_at(from, at, d)
	if not ok(to, view, s, s.body_r):
		return INF
	var near := Geometry2D.get_closest_point_to_segment(at, hero, to)
	return hero.distance_to(to) + (45.0 if near.distance_to(at) < d.step_r + 12.0 else 0.0)


## 물러나 노릴 자리: 영웅에게서 perch 안팎, 덫(진짜·열린 것)이 쓸 만하게. traps가 비면 영웅 둘레에서 위쪽·가까운 곳.
static func perch(boss: Vector2, hero: Vector2, traps: PackedVector2Array, d: HuntTrapData, view: Rect2, s: PilsalPushPlan.Space) -> Vector2:
	var best := boss
	var low := INF
	for r: float in [d.perch, d.perch * 0.85, d.perch * 0.7]:
		for i in WAYS:
			var p := hero + Vector2.from_angle(TAU * i / WAYS) * r
			if not ok(p, view, s, s.boss_r):
				continue
			var k := p.distance_to(boss) * 0.25 + maxf(p.y - hero.y, 0.0) * 0.35 + (d.perch - r) * 0.8  # 위쪽 먼저: 큰 몸이 영웅을 안 가림
			var near := INF
			for t in traps:
				if blocks(p, hero, t, d):
					k += 500.0  # 저절로 끼는 자리
				if p.distance_to(t) < 110.0:
					k += 300.0
				near = minf(near, walk(p, hero, t, d, view, s))
			if not traps.is_empty():
				k += 1000.0 if near > d.walk_max else maxf(90.0 - near, 0.0) * 2.0
			if k < low:
				low = k
				best = p
		if low < 400.0:
			break
	return best


## 덫 자리 n개 (첫째 = 영웅이 walk_max 안에 뒤로 설 수 있는 것).
static func place(from: Vector2, hero: Vector2, n: int, d: HuntTrapData, view: Rect2, s: PilsalPushPlan.Space) -> PackedVector2Array:
	var box := view if view.has_area() else Rect2(hero - Vector2(300, 380), Vector2(600, 760))
	var all: Array[Dictionary] = []
	var y := box.position.y + 20.0
	while y <= box.end.y - 20.0:
		var x := box.position.x + 20.0
		while x <= box.end.x - 20.0:
			var p := Vector2(x, y)
			if p.distance_to(hero) >= d.hero_gap and p.distance_to(from) >= d.boss_gap and ok(p, view, s, 46.0) and not blocks(from, hero, p, d):
				all.append({"at": p, "walk": walk(from, hero, p, d, view, s)})
			x += GRID
		y += GRID
	var out := PackedVector2Array()
	while out.size() < n and not all.is_empty():
		var best := -1
		var score := -INF
		for i in all.size():
			var p: Vector2 = all[i]["at"]
			var w: float = all[i]["walk"]
			var v := -absf(w - 210.0) if w < INF else -2000.0
			if w > d.walk_max and out.is_empty():
				v -= 1000.0
			for q in out:
				var gap := p.distance_to(q)
				v += minf(gap, 330.0) - (3000.0 if gap < d.apart else 0.0)
			if v > score:
				score = v
				best = i
		if not out.is_empty() and score < -2600.0:
			break  # 서로 붙은 자리뿐: 덜 놓는다
		out.append(all[best]["at"])
		all.remove_at(best)
	return out
