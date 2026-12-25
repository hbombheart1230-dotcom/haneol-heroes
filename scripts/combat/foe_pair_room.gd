class_name FoePairRoom
extends RefCounted
## 예고 도형들 사이에 영웅이 걸어 나갈 자리가 있나 (FoePairSync의 셈, 상태 없음).

const SHOT_HALF := 26.0  # 쏘기 줄의 반폭으로 치는 것
const SHOT_LONG := 700.0


## 예고 a의 도형에 (px만큼 부풀려) 드나. 쏘기는 겨눈 줄.
static func inside(a: EnemyAttack, at: Vector2, px: float = 0.0) -> bool:
	if a.is_shoot():
		return at.distance_to(Geometry2D.get_closest_point_to_segment(at, a.aim_origin, a.aim_origin + a.aim_dir * SHOT_LONG)) <= SHOT_HALF + px
	if a.contains(at):
		return true
	if px > 0.0:
		for i in 8:
			if a.contains(at + Vector2.from_angle(TAU * i / 8.0) * px):
				return true
	return false


static func walkable(sp: EnemySpawner, at: Vector2) -> bool:
	return sp == null or (sp.bounded(at).distance_to(at) <= 2.0 and not LandingRead._rock(sp, at))


## from에서 dir로 곧게 걸을 수 있는 거리 (far까지).
static func open_px(sp: EnemySpawner, from: Vector2, dir: Vector2, far: float) -> float:
	var px := 0.0
	while px < far and walkable(sp, from + dir * (px + 16.0)):
		px += 16.0
	return minf(px, far)


## from에서 dir로 걸어 a의 도형을 벗어나는 거리. 못 벗어나면 INF.
static func exit_px(sp: EnemySpawner, a: EnemyAttack, from: Vector2, dir: Vector2, clear: float, far: float = 400.0) -> float:
	var px := 0.0
	while px <= far:
		var at := from + dir * px
		if px > 0.0 and not walkable(sp, at):
			return INF
		if not inside(a, at, clear):
			return px
		px += 12.0
	return INF


## 걸어서 다 피할 수 있나: tells = [[예고, 칠 때까지 남은 초], …]. 곧게 한 번 걷고, 먼저 치는 것이 지난 뒤 한 번 더 꺾어도 된다.
## 자리마다 그때 치는 도형의 밖이어야 한다.
static func can_walk(sp: EnemySpawner, from: Vector2, speed: float, tells: Array, clear: float) -> bool:
	if tells.is_empty():
		return true
	var list := tells.duplicate()
	list.sort_custom(func(x: Array, y: Array) -> bool: return x[1] < y[1])
	return _step(sp, from, speed, list, 0, 0.0, clear)


static func _step(sp: EnemySpawner, from: Vector2, speed: float, list: Array, k: int, now: float, clear: float) -> bool:
	if k >= list.size():
		return true
	var reach := maxf(float(list[k][1]) - now, 0.0) * speed
	if list.slice(k).all(func(t: Array) -> bool: return not inside(t[0], from, clear)):
		return true  # 선 채로 다 비켜난다
	for i in 16:
		var dir := Vector2.from_angle(TAU * i / 16.0)
		var px := 0.0
		while px <= reach:
			var at := from + dir * px
			if px > 0.0 and not walkable(sp, at):
				break
			if not inside(list[k][0], at, clear):
				if list.slice(k + 1).all(func(t: Array) -> bool: return not inside(t[0], at, clear)):
					return true
				if k == 0 and list.size() > 1 and i % 2 == 0 and _step(sp, at, speed, list, 1, float(list[0][1]), clear):
					return true  # 첫 것이 친 뒤 꺾는다 (한 번만)
			px += 24.0
	return false
