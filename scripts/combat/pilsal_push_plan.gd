class_name PilsalPushPlan
extends RefCounted
## 필살 큰 밀기 자리 고르기 (순수 계산, 12-22 사용자 "사슬 반대로 크게 밀어"): 갈고리는 갑판 한쪽에 떨어지고 영웅은 사슬 반대쪽 넓은 데로.
## 예전 land_angle 고정 각은 '사슬 반대'가 대장 쪽일 수 있었다 → 둘레 24쪽을 다 보고 want px를 온전히 밀 수 있는 자리를 고른다.
## 지키는 것: 보이는 화면 안 · 걸을 수 있는 곳 · 단단한 소품(항아리·궤짝) · 대장 몸을 지나지 않음 (Space). 넓은 데가 없으면 가장 넓은 쪽으로, 끝에서 멈춘다 (튕김 없음).

const AROUND := 24
const STEP := 10.0
## 사슬 반대쪽에서 이만큼(도)까지 틀 수 있다. 1도 = 1.5px 손해로 셈 (곧은 반대쪽이 먼저).
const TURNS: Array[float] = [0.0, 15.0, -15.0, 30.0, -30.0, 45.0, -45.0, 60.0, -60.0, 75.0, -75.0]
const TURN_COST := 1.5
const HOOK_GAP := 90.0  ## 갈고리 자리와 대장 몸 사이 (사슬 곁에 서도 대장 몸에 안 닿게)


## 밀릴 수 있는 곳: 화면 안쪽 사각(빈 사각 = 제한 없음) · 걸을 수 있는 곳(비면 제한 없음) · 대장 몸 원.
class Space extends RefCounted:
	var inner := Rect2()
	var area := PackedVector2Array()
	var boss := Vector2.INF
	var boss_r := 0.0
	var body_r := 26.0
	var rocks := PackedVector3Array()  # 막는 소품 원 (Obstacles.circles: x, y, 반지름)

	func holds(p: Vector2) -> bool:
		return (not inner.has_area() or inner.has_point(p)) and WalkArea.contains(area, p)

	## from → to 걸음이 소품에 부딪히나 (이미 닿아 있어도 멀어지는 걸음은 된다).
	func bumps(from: Vector2, to: Vector2) -> bool:
		for c in rocks:
			var o := Vector2(c.x, c.y)
			var d := to.distance_to(o)
			if d < c.z + body_r and d < from.distance_to(o):
				return true
		return false


## from에서 dir로 want px까지 실제로 갈 수 있는 거리.
static func room(from: Vector2, dir: Vector2, want: float, s: Space) -> float:
	var gone := 0.0
	var near := s.boss_r + s.body_r + STEP
	var before := from.distance_to(s.boss) if s.boss.is_finite() else INF
	while gone < want:
		var to := minf(gone + STEP, want)
		var q := from + dir * to
		if s.bumps(from + dir * gone, q):
			return gone
		var d := q.distance_to(s.boss) if s.boss.is_finite() else INF
		if not s.holds(q) or (d < near and d < before):  # 이미 대장 곁이어도 멀어지는 쪽은 된다
			return gone
		before = d
		gone = to
	return want


## 사슬 반대쪽(away)에서 가까우면서 want를 가장 온전히 미는 쪽. {dir, room, turn, score}
static func best_dir(from: Vector2, away: Vector2, want: float, s: Space) -> Dictionary:
	var best := {}
	for t in TURNS:
		var dir := away.rotated(deg_to_rad(t))
		var r := room(from, dir, want, s)
		var score := r - absf(t) * TURN_COST
		if best.is_empty() or score > float(best["score"]):
			best = {"dir": dir, "room": r, "turn": t, "score": score}
	return best


## 갈고리 자리 + 밀 쪽. view = 갈고리가 보일 사각, frac = 사슬 칠 자리(갈고리 → 대장 쪽 비율). 알맞은 자리가 없으면 빈 표.
static func plan(hero: Vector2, land_px: float, want: float, frac: float, view: Rect2, s: Space) -> Dictionary:
	var best := {}
	for i in AROUND:
		var aim := hero + Vector2.from_angle(TAU * i / AROUND) * land_px
		if (view.has_area() and not view.has_point(aim)) or not WalkArea.contains(s.area, aim) or s.bumps(hero, aim) \
				or aim.distance_to(s.boss) < s.boss_r + HOOK_GAP:
			continue
		var c := best_dir(hero, away_from(hero, aim.lerp(s.boss, frac), Vector2.DOWN), want, s)
		c["score"] = float(c["score"]) - 0.05 * aim.distance_to(s.boss)  # 비슷하면 대장 가까이 (카메라가 대장 쪽으로 당겨져 밀린 뒤에도 사슬이 보임)
		c["aim"] = aim
		if best.is_empty() or float(c["score"]) > float(best["score"]):
			best = c
	return best


## 사슬 → 영웅 단위 벡터. 사슬 바로 위면 fallback.
static func away_from(hero: Vector2, chain: Vector2, fallback: Vector2) -> Vector2:
	return (hero - chain).normalized() if hero.distance_to(chain) > 24.0 else fallback


## 지금 판의 밀릴 수 있는 곳.
static func space_of(e: Enemy, p: Player) -> Space:
	var s := Space.new()
	s.inner = HeroKnockRun.inner_view(p, HeroKnockData.get_default())
	s.area = p.walk_area
	s.boss = e.global_position
	s.boss_r = e.body_radius * e.size_mult
	s.body_r = p.body_radius
	var sp := e.get_parent() as EnemySpawner
	if sp and is_instance_valid(sp.pockets.obstacles):
		s.rocks = sp.pockets.obstacles.circles
	return s
