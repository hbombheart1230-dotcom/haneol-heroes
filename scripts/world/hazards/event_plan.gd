class_name EventPlan
extends RefCounted
## 전장 사건의 순수 계산 (BattleEventData): 어디에 떨어질지, 누가 모양 안에 있는지, 어느 쪽으로 밀지.


## 첫 자리: aim에 따라 영웅 자리(+ 걷는 쪽 앞당김) / 적이 가장 몰린 적 자리 / 화면 안 아무 곳. 화면 안으로 당긴다.
static func first_center(d: BattleEventData, hero: Vector2, hero_vel: Vector2, enemies: PackedVector2Array,
		view: Rect2, rng: RandomNumberGenerator) -> Vector2:
	var c := hero
	match d.aim:
		BattleEventData.Aim.HERO:
			c = hero + hero_vel * d.lead_time
		BattleEventData.Aim.CROWD:
			c = crowd_center(enemies, maxf(d.radius, d.half_width), hero)
		BattleEventData.Aim.VIEW:
			c = Vector2(rng.randf_range(view.position.x, view.end.x), rng.randf_range(view.position.y, view.end.y))
	return clamp_in(c, view, 40.0)


## 적이 가장 많이 몰린 적 자리 (반지름 r 안 적 수, 같으면 영웅에게 가까운 쪽). 적이 없으면 영웅 자리.
static func crowd_center(enemies: PackedVector2Array, r: float, hero: Vector2) -> Vector2:
	var best := hero
	var best_score := -INF
	for p in enemies:
		var n := 0
		for q in enemies:
			if p.distance_squared_to(q) <= r * r:
				n += 1
		var score := float(n) - p.distance_to(hero) / 100000.0
		if score > best_score:
			best_score = score
			best = p
	return best


## 자리 count개: 첫 자리 + 둘레에 spread 거리로 고르게 돌린 자리 (rng가 시작 각을 정한다).
static func centers(d: BattleEventData, first: Vector2, view: Rect2, rng: RandomNumberGenerator) -> PackedVector2Array:
	var out := PackedVector2Array([first])
	var n := maxi(d.count, 1) - 1
	var a0 := rng.randf() * TAU
	for i in n:
		out.append(clamp_in(first + Vector2.from_angle(a0 + TAU * i / maxf(n, 1)) * d.spread, view, 40.0))
	return out


static func clamp_in(p: Vector2, view: Rect2, margin: float) -> Vector2:
	var r := view.grow(-margin)
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return p
	return p.clamp(r.position, r.end)


## 자리들을 우두머리 둘레 clear 밖으로 민다: 우두머리 → 자리 방향을 먼저, 화면 끝에 막혀 다시 가까워지면 위·아래·옆 순으로
## (세로 화면은 폭이 좁아 옆으로는 못 비키는 일이 많다). 다 막히면 가장 먼 자리. clear 0이면 그대로.
static func keep_off(spots: PackedVector2Array, bosses: PackedVector2Array, clear: float, view: Rect2) -> PackedVector2Array:
	if clear <= 0.0 or bosses.is_empty():
		return spots
	var out := PackedVector2Array()
	for s in spots:
		var p := s
		for b in bosses:
			if p.distance_to(b) >= clear:
				continue
			var v := p - b
			var dirs := [v.normalized() if v.length_squared() > 1.0 else Vector2.DOWN, Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]
			var best := p
			var best_d := -1.0
			for d: Vector2 in dirs:
				var q := clamp_in(b + d * clear, view, 40.0)
				var dist := q.distance_to(b)
				if dist >= clear - 0.5:
					best = q
					break
				if dist > best_d:
					best_d = dist
					best = q
			p = best
		out.append(p)
	return out


## 점 p(몸 반지름 r)가 자리 c(줄이면 방향 angle)의 모양에 걸치는가.
static func covers(d: BattleEventData, c: Vector2, angle: float, p: Vector2, r: float) -> bool:
	match d.shape:
		BattleEventData.Shape.LINE:
			var local := (p - c).rotated(-angle)
			return absf(local.y) <= d.half_width + r and absf(local.x) <= d.length * 0.5 + r
		BattleEventData.Shape.AREA:
			if d.corner <= 0.0:
				return Rect2(c - d.area_size * 0.5, d.area_size).grow(r).has_point(p)
			return round_px(p - c, d.area_size * 0.5, d.corner) >= -r
		BattleEventData.Shape.ELLIPSE:
			return ellipse(p - c, d.area_size * 0.5 + Vector2(r, r), Vector2.from_angle(angle)) <= 1.0
	return p.distance_to(c) <= d.radius + r


## 모서리를 corner만큼 둥글게 깎은 네모의 둘레까지 px (안이 +). 그림(event_snowfall.gdshader의 round_px)도 같은 식: 자리 = 그림.
static func round_px(p: Vector2, half: Vector2, corner: float) -> float:
	var q := p.abs() - half + Vector2(corner, corner)
	return corner - q.max(Vector2.ZERO).length() - minf(maxf(q.x, q.y), 0.0)


## 타원의 가운데 0 → 둘레 1 (half = 반지름 둘, way = 긴 쪽 방향). 그림(event_wind.gdshader의 ellipse)도 같은 식: 자리 = 그림.
static func ellipse(p: Vector2, half: Vector2, way: Vector2) -> float:
	return (Vector2(p.dot(way), p.dot(way.orthogonal())) / half).length()


## 밀 방향: 원·영역·타원은 가운데에서 바깥, 줄은 줄에서 수직으로 바깥. 가운데에 딱 서 있으면 아래로.
static func push_dir(d: BattleEventData, c: Vector2, angle: float, p: Vector2) -> Vector2:
	if d.shape == BattleEventData.Shape.LINE:
		var n := Vector2.from_angle(angle + PI * 0.5)
		return n if (p - c).dot(n) >= 0.0 else -n
	var v := p - c
	return v.normalized() if v.length_squared() > 1.0 else Vector2.DOWN
