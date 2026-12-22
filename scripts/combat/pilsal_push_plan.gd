class_name PilsalPushPlan
extends RefCounted
## 필살 큰 밀기 자리 고르기 (순수 계산, 12-22 사용자 "사슬 반대로 크게 밀어"): 갈고리는 갑판 한쪽에 떨어지고 영웅은 사슬 반대쪽 넓은 데로.
## 예전 land_angle 고정 각은 '사슬 반대'가 대장 쪽일 수 있었다 → 둘레 24쪽을 다 보고 want px를 온전히 밀 수 있는 자리를 고른다.
## 지키는 것: 보이는 화면 안 · 걸을 수 있는 곳 · 단단한 소품(항아리·궤짝) · 대장 몸을 지나지 않음 (Space). 넓은 데가 없으면 가장 넓은 쪽으로, 끝에서 멈춘다 (튕김 없음).

const AROUND := 24
const STEP := 20.0
## 갈고리 거리 배: 온전한 거리로 밀 자리가 없을 때만 더 가까이 (대장이 갑판 끝에 붙고 영웅이 그 바깥 틈에 섰을 때). 짧아진 px마다 0.3 손해.
const REACHES: Array[float] = [1.0, 0.7, 0.45]
const SHORT_COST := 0.3
## 사슬 반대쪽에서 이만큼(도)까지 틀 수 있다 (75도 넘게는 갑판 구석에서만). 1도 = 1.5px 손해로 셈 (곧은 반대쪽이 먼저).
const TURNS: Array[float] = [0.0, 15.0, -15.0, 30.0, -30.0, 45.0, -45.0, 60.0, -60.0, 75.0, -75.0, 95.0, -95.0, 115.0, -115.0]
const TURN_COST := 1.5
const HIDDEN_COST := 160.0  ## 사슬 칠 자리가 거인 몸 뒤면 이만큼 손해
const GIANT_BOX := Vector2(0.7, 1.7)  ## 거인 그림 (반폭, 높이) ÷ look_size (영상 실측)
const FORM_GROW := 2.6  ## 거인 변신 뒤 그림이 커지는 배 (모용희)
const HOOK_GAP := 90.0  ## 갈고리 자리와 대장 몸 사이 (사슬 곁에 서도 대장 몸에 안 닿게)


## 돌아와 칠 때 선 자리(사슬에서 STAND px, 밀려난 쪽)에서 사슬이 대장보다 이만큼은 가깝게 (자동 겨눔이 대장을 골라 사슬이 안 맞던 것, 사임당 12-22).
const STAND := 180.0
const NEARER := 40.0


## 밀릴 수 있는 곳: 화면 안쪽 사각(빈 사각 = 제한 없음) · 걸을 수 있는 곳(비면 제한 없음) · 대장 몸 원.
class Space extends RefCounted:
	var inner := Rect2()
	var area := PackedVector2Array()
	var boss := Vector2.INF
	var boss_r := 0.0
	var body_r := 26.0
	var hide := Rect2()  # 거인 대장 그림이 가리는 곳 (몸 뒤 = 위쪽, 대장 기준). 빈 사각 = 없음
	var rocks := PackedVector3Array()  # 막는 소품 원 (Obstacles.circles: x, y, 반지름)

	## 거인 몸 그림 뒤에 묻히나 (소다 12-22 영상: 통도 영웅도 거인 뒤라 안 보임).
	func hidden(p: Vector2) -> bool:
		return hide.has_area() and boss.is_finite() and hide.has_point(p - boss)

	## 화면 안쪽에서 벗어난 거리 (안이면 0). HUD 밑에 서 있던 영웅도 안으로 드는 쪽은 밀린다.
	func outside(p: Vector2) -> float:
		return p.distance_to(p.clamp(inner.position, inner.end)) if inner.has_area() else 0.0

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
	var out := s.outside(from)
	while gone < want:
		var to := minf(gone + STEP, want)
		var q := from + dir * to
		if s.bumps(from + dir * gone, q):
			return gone
		var d := q.distance_to(s.boss) if s.boss.is_finite() else INF
		var o := s.outside(q)
		if (o > 0.0 and o >= out) or not WalkArea.contains(s.area, q) or (d < near and d < before):  # 이미 대장 곁이어도 멀어지는 쪽은 된다
			return gone
		before = d
		out = o
		gone = to
	return want


## 사슬 반대쪽(away)에서 가까우면서 want를 가장 온전히 미는 쪽. {dir, room, turn, score}
static func best_dir(from: Vector2, away: Vector2, want: float, s: Space) -> Dictionary:
	var best := {}
	for t in TURNS:
		if not best.is_empty() and float(best["score"]) >= want - absf(t) * TURN_COST:
			break  # 더 틀어도 나아질 수 없다 (온전히 밀리는 쪽을 찾으면 바로 끝)
		var dir := away.rotated(deg_to_rad(t))
		var r := room(from, dir, want, s)
		var score := r - absf(t) * TURN_COST
		if best.is_empty() or score > float(best["score"]):
			best = {"dir": dir, "room": r, "turn": t, "score": score}
	return best


## 갈고리 자리 + 밀 쪽. view = 갈고리가 보일 사각, frac = 사슬 칠 자리(갈고리 → 대장 쪽 비율). 알맞은 자리가 없으면 빈 표.
static func plan(hero: Vector2, land_px: float, want: float, frac: float, view: Rect2, s: Space, gap: float = HOOK_GAP) -> Dictionary:
	var best := {}
	for i in AROUND * REACHES.size():
		var far := REACHES[i / AROUND]
		var short := land_px * (1.0 - far) * SHORT_COST
		var aim := hero + Vector2.from_angle(TAU * (i % AROUND) / AROUND) * land_px * far
		if not best.is_empty() and want - short - 0.05 * aim.distance_to(s.boss) <= float(best["score"]):
			continue
		if (view.has_area() and not view.has_point(aim)) or not WalkArea.contains(s.area, aim) or s.bumps(hero, aim) \
				or aim.distance_to(s.boss) < s.boss_r + gap:
			continue
		var chain := aim.lerp(s.boss, frac)
		var c := best_dir(hero, away_from(hero, chain, Vector2.DOWN), want, s)
		var dir: Vector2 = c["dir"]
		var stand := chain + (hero + dir * float(c["room"]) - chain).normalized() * STAND
		c["score"] = float(c["score"]) - 2.0 * maxf(STAND + NEARER - stand.distance_to(s.boss), 0.0) - 0.05 * aim.distance_to(s.boss) - short  # 비슷하면 대장 가까이 (카메라가 대장 쪽으로 당겨져 밀린 뒤에도 사슬이 보임)
		if s.hidden(chain):
			c["score"] = float(c["score"]) - HIDDEN_COST
		c["aim"] = aim
		if best.is_empty() or float(c["score"]) > float(best["score"]):
			best = c
	return best


## 갈고리를 대장에게서 gap 넘게 (대장만 패는 손이 사슬에 안 닿게, 12-22). 그 자리로는 ENOUGH도 못 밀면 예전 가까운 자리까지 본다 (밀기가 먼저).
const ENOUGH := 240.0


static func plan_far(hero: Vector2, land_px: float, want: float, frac: float, view: Rect2, s: Space, gap: float) -> Dictionary:
	var best := plan(hero, land_px, want, frac, view, s, maxf(gap, HOOK_GAP))
	if gap > HOOK_GAP and (best.is_empty() or float(best["room"]) < ENOUGH):
		var near := plan(hero, land_px, want, frac, view, s)
		if best.is_empty() or (not near.is_empty() and float(near["room"]) > float(best["room"])):
			return near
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
	if e.data and GiantFrame.is_giant(e, GiantFrameData.get_default()):
		var px := e.data.look_size * (FORM_GROW if GiantForm.on(e) else 1.0)
		s.hide = Rect2(-px * GIANT_BOX.x, -px * GIANT_BOX.y, px * GIANT_BOX.x * 2.0, px * GIANT_BOX.y)
	var sp := e.get_parent() as EnemySpawner
	if sp and is_instance_valid(sp.pockets.obstacles):
		for c in sp.pockets.obstacles.circles:
			if Vector2(c.x, c.y).distance_to(p.global_position) < 700.0:  # 밀 길에 닿을 만한 것만
				s.rocks.append(c)
	return s
