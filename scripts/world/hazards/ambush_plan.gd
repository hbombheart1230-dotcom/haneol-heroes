class_name AmbushPlan
extends RefCounted
## 4군 숲 매복의 계획 (33, 순수 계산 — 시험이 직접 읽는다): 군사마다 어느 쪽 풀숲에서 나와 누구를 언제 치고 어디로 빠지는지.
## 자리는 화면 왼쪽 위 기준 px, 때는 u (큰 타 = 0).


## 군사 하나.
class Man:
	var side: float  ## 1 = 왼쪽에서 오른쪽으로, -1 = 오른쪽에서 왼쪽으로
	var from: Vector2  ## 숨은 자리 (화면 밖)
	var hit: Vector2  ## 치는 순간 발 자리
	var go_u: float  ## 튀어나오는 때
	var hit_u: float  ## 칼이 닿는 때
	var target: bool  ## 앞에 진짜 적이 있나. 없으면 찌르지 않고 그대로 가로질러 달린다 (헛찌르기 없음)


## foes = 화면 안 졸병 자리들. 군사는 양쪽에 반씩 나뉘어 제 쪽 적을 하나씩 맡고, 남으면 둘째로 거들고(적마다 하나), 그래도 남으면 빈 높이로 달려 나간다.
## leads = 화면 안 정예·중장: 양쪽에서 한 명씩 붙어 큰 타(u = 0)에 친다 (피해가 들어가는 때).
static func make(d: AmbushSceneData, sweep: SetPieceSweepData, foes: Array[Vector2], size: Vector2, leads: Array[Vector2] = []) -> Array[Man]:
	var rng := RandomNumberGenerator.new()
	rng.seed = d.seed_value
	var out: Array[Man] = []
	var rows: Array[float] = []  # 양쪽이 함께 쓴다: 마주 달려도 서로 사이로 지나가게
	var per := d.crowd.count / 2
	for g in 2:
		var side := 1.0 if g == 0 else -1.0
		var s := sweep.strokes[g]
		var mine := foes.filter(func(p: Vector2) -> bool: return (p.x < size.x * 0.5) == (g == 0))
		mine.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y < b.y)
		var strong := leads.slice(0, 3)
		while mine.size() + strong.size() > per:  # 너무 많으면 고르게 솎는다 (나머지도 판정은 획이 맡는다)
			mine.remove_at(rng.randi_range(0, mine.size() - 1))
		var first := mine.size() + strong.size()
		for k in per:
			var m := Man.new()
			m.side = side
			m.target = k < first + mine.size()
			if k >= first and m.target:  # 거드는 군사: 같은 적의 비스듬한 뒤에서 한 박 늦게
				var foe: Vector2 = mine[k - first]
				m.hit = foe + Vector2(-side * d.stand_off * 1.2, 46.0 if foe.y < size.y * 0.5 else -40.0)
				m.hit_u = sweep.land_u(foe, size) + rng.randf_range(0.06, 0.12)
			elif k >= mine.size() and m.target:
				m.hit = strong[k - mine.size()] + Vector2(-side * d.stand_off * 1.25, 6.0)
				m.hit_u = 0.0
			elif m.target:
				m.hit = mine[k] + Vector2(-side * d.stand_off, 6.0)
				m.hit_u = sweep.land_u(mine[k], size)
			else:
				var x := rng.randf_range(0.08, 0.5)
				m.hit = Vector2(size.x * (x if g == 0 else 1.0 - x), size.y * _free_row(rows, d.lane, size.y))
				m.hit_u = s.land_u(m.hit, size) + rng.randf_range(0.0, 0.3)
			rows.append(m.hit.y / size.y)
			m.from = Vector2(-d.hide_out if g == 0 else size.x + d.hide_out, m.hit.y + rng.randf_range(-46.0, 46.0))
			if not m.target:
				m.from.y = m.hit.y
			m.go_u = minf(s.from_u - 0.1 + rng.randf() * d.burst_wait * (1.0 if m.target else 3.0), m.hit_u - 0.2)
			if m.hit_u >= 0.0:  # 정예를 맡은 군사는 조금 늦게 나와 큰 타에 맞춘다
				m.go_u = -0.62 + rng.randf() * d.burst_wait
			out.append(m)
	return out


## 이미 선 높이들에서 가장 먼 높이 (화면 높이 몫).
static func _free_row(rows: Array[float], lane: Vector2, _h: float) -> float:
	var best := (lane.x + lane.y) * 0.5
	var far := -1.0
	for k in 13:
		var y := lerpf(lane.x, lane.y, k / 12.0)
		var near := INF
		for r in rows:
			near = minf(near, absf(r - y))
		if near > far:
			far = near
			best = y
	return best


## 때 u의 발 자리: 튀어나와 (처음이 가장 빠름) 적 앞에서 치고, 치는 동안 조금 파고들고, 같은 쪽으로 빠져나간다.
static func foot(d: AmbushSceneData, m: Man, u: float, pace: float) -> Vector2:
	if u <= m.hit_u:
		var p := clampf((u - m.go_u) / maxf(m.hit_u - m.go_u, 0.01), 0.0, 1.0)
		return m.from.lerp(m.hit, 1.0 - pow(1.0 - p, 1.35))
	var t := u - m.hit_u
	if not m.target:
		return m.hit + Vector2(m.side * t * d.leave_speed * pace, 0.0)
	var rest := d.cut_time * (1.0 - float(d.cut_strike) / d.cut_frames)
	var lunge := minf(t / rest, 1.0) * 34.0
	return m.hit + Vector2(m.side * (lunge + maxf(t - rest, 0.0) * d.leave_speed * pace), 0.0)


## 때 u에 찌르는 칸 (0부터), 치는 중이 아니면 -1.
static func cut_cell(d: AmbushSceneData, m: Man, u: float) -> int:
	if not m.target:
		return -1
	var one := d.cut_time / d.cut_frames
	var k := floori((u - m.hit_u) / one) + d.cut_strike
	return k if k >= 0 and k < d.cut_frames else -1
