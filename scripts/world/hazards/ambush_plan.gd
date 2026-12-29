class_name AmbushPlan
extends RefCounted
## 4군 숲 매복의 계획 (33, 순수 계산 — 시험이 직접 읽는다): 군사마다 어느 쪽 풀숲에서 나와 누구를 언제 치고 어디로 빠지는지.
## 자리는 화면 왼쪽 위 기준 px, 때는 u (큰 타 = 0).


const EDGE := 40.0  ## 화면 끝에서 이보다 가까운 적은 앞에 설 자리가 없다 (판정은 획이 맡는다)

## 군사 하나.
class Man:
	var side: float  ## 1 = 왼쪽에서 오른쪽으로, -1 = 오른쪽에서 왼쪽으로
	var from: Vector2  ## 숨은 자리 (화면 밖)
	var hit: Vector2  ## 치는 순간 발 자리
	var go_u: float  ## 튀어나오는 때
	var foe: Vector2  ## 맡은 적의 처음 자리 (장면이 살아 있는 적을 따라 hit을 고친다)
	var drift: float  ## 빠져나가며 위아래로 벌어지는 빠르기 (px/초): 한 덩어리로 뭉쳐 나가지 않게
	var need: float  ## 끝나기 전에 화면을 벗어나려면 필요한 빠르기 (px/초)
	var hit_u: float  ## 칼이 닿는 때
	var body: int  ## 시트의 줄: 어느 군사인가 (칼 · 창 · 큰 칼). 위아래로 이웃한 둘은 늘 다르다
	var target: bool  ## 앞에 진짜 적이 있나. 없으면 가장자리에서 칼을 들고 받치다 물러난다 (헛찌르기 없음)
	var strong: bool  ## 정예·중장을 맡았다: 큰 타(u = 0)에 친다
	var wait: float  ## 멈춘 뒤 칼을 들고 기다리는 시간


## foes = 화면 안 졸병 자리들. 군사는 양쪽에서 제 쪽 적을 하나씩 맡고(몸이 안 겹칠 만큼 떨어진 적만, 나머지도 판정은 획이 맡는다), 한쪽이 least보다 적으면 받치는 군사를 더한다.
## leads = 화면 안 정예·중장: 양쪽에서 한 명씩 붙어 큰 타(u = 0)에 친다 (피해가 들어가는 때).
static func make(d: AmbushSceneData, sweep: SetPieceSweepData, foes: Array[Vector2], size: Vector2, leads: Array[Vector2] = [], props: Array[Rect2] = []) -> Array[Man]:
	var rng := RandomNumberGenerator.new()
	rng.seed = d.seed_value
	var out: Array[Man] = []
	var rows: Array[float] = []  # 양쪽이 함께 쓴다: 마주 달려도 서로 사이로 지나가게
	var per := d.crowd.count / 2
	for g in 2:
		var side := 1.0 if g == 0 else -1.0
		var s := sweep.strokes[g]
		var mine: Array[Vector2] = foes.filter(func(p: Vector2) -> bool: return (p.x < size.x * 0.5) == (g == 0) and minf(p.x, size.x - p.x) > EDGE)
		mine = spaced(mine, d.gap, leads)
		var strong := leads.slice(0, 3)
		while mine.size() + strong.size() > per:  # 너무 많으면 고르게 솎는다 (나머지도 판정은 획이 맡는다)
			mine.remove_at(rng.randi_range(0, mine.size() - 1))
		var first := mine.size() + strong.size()
		for k in maxi(first, d.least):
			var m := Man.new()
			m.side = side
			m.target = k < first
			if k >= mine.size() and m.target:
				m.strong = true
				m.foe = strong[k - mine.size()]
				m.hit = m.foe + Vector2(-side * d.stand_off * 1.25, 6.0)
				m.hit_u = 0.0
			elif m.target:
				m.foe = mine[k]
				m.hit = m.foe + Vector2(-side * d.stand_off, 6.0)
				m.hit_u = sweep.land_u(m.foe, size)
			else:
				var x := rng.randf_range(0.08, 0.2)
				m.hit = Vector2(size.x * (x if g == 0 else 1.0 - x), size.y * _free_row(rows, d.lane, size.y))
				m.hit_u = s.land_u(m.hit, size) + rng.randf_range(0.3, 0.6)
			clear_top(m, props, size.x)
			rows.append(m.hit.y / size.y)
			m.from = Vector2(-d.hide_out if g == 0 else size.x + d.hide_out, m.hit.y)  # 옆모습이라 곧게 나온다
			m.from.y += rng.randf_range(-0.14, 0.14) * maxf(absf(m.hit.x - m.from.x) - d.skid, 0.0) if m.target else 0.0
			var early := d.wind + d.crouch + absf(m.hit.x - m.from.x) / d.top_speed  # 다리가 따라갈 빠르기로 닿게
			var soon := s.from_u - 0.34 + rng.randf() * 0.12  # 숨 멈춤 뒤에야 나선다
			m.wait = 0.0 if m.target and k >= mine.size() else clampf(m.hit_u - early - soon, 0.0, lerpf(d.wait.x, d.wait.y, rng.randf()))  # 정예는 움직이니 기다리지 않고 바로
			m.go_u = m.hit_u - early - m.wait
			retime(d, m, m.hit_u, size.x)
			out.append(m)
	_fan(d, out, size)
	return out


## 큰 소품 꼭대기에 설 군사는 옆으로 비켜 선다. 맡은 적에게 칼이 닿는 거리 안에 설 곳이 없으면 false: 치지 않고 받치기만 한다.
static func clear_top(m: Man, props: Array[Rect2], width: float) -> bool:
	if m.target:
		var a := m.foe.x - m.side * 85.0
		var b := m.foe.x - m.side * 150.0  # 칼이 닿는 거리
		var dx := PropOccluders.side_step(m.hit, props, minf(a, b), maxf(a, b))
		if dx != INF:
			m.hit.x += dx
			return true
	var away := PropOccluders.side_step(m.hit, props, EDGE, width - EDGE)
	if away == INF:  # 화면 안에 설 곳이 없으면 밖으로라도
		away = PropOccluders.side_step(m.hit, props)
	if away != INF:
		m.hit.x += away
	var could := not m.target
	m.target = false
	return could


## 적이 쓰러질 때가 바뀌면(영웅이 달려 화면이 움직임) 칼 닿는 때도 맞춘다. 멈추는 때는 그대로라 달리던 발이 튀지 않고, 기다리는 시간만 바뀐다.
static func retime(d: AmbushSceneData, m: Man, hit_u: float, width: float) -> void:
	var stop := stop_u(d, m)
	m.hit_u = maxf(hit_u, stop + d.wind)
	m.wait = m.hit_u - d.wind - stop
	var left := (m.hit.x if m.side > 0.0 else width - m.hit.x) + (d.step_in if m.target else 0.0)
	m.need = (left + 110.0) / maxf(d.after - 0.15 - m.hit_u - d.rest, 0.2)


## 누가 누구인지는 위아래 차례로 (이웃은 늘 다른 사람). 물러나는 길은 쪽마다 높이 차례대로 고르게 벌린다.
static func _fan(d: AmbushSceneData, men: Array[Man], size: Vector2) -> void:
	var row := men.duplicate()
	row.sort_custom(func(a: Man, b: Man) -> bool: return a.hit.y < b.hit.y)
	for k in row.size():
		row[k].body = k % 3
	for side: float in [1.0, -1.0]:
		var own := row.filter(func(m: Man) -> bool: return m.side == side)
		for k in own.size():
			var y := lerpf(d.lane.x, d.lane.y, (k + 0.5) / own.size()) * size.y
			own[k].drift = clampf((y - own[k].hit.y) / 0.45, -160.0, 160.0)  # 완만하게: 비스듬할수록 다리가 짧아 보인다


## 몸이 겹치지 않을 만큼(폭 gap.x·높이 gap.y의 타원) 떨어진 적만 위에서부터 고른다.
static func spaced(foes: Array[Vector2], gap: Vector2, leads: Array[Vector2] = []) -> Array[Vector2]:
	var row := foes.duplicate()
	row.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y < b.y)
	var out: Array[Vector2] = []
	for p: Vector2 in row:
		if not (out + leads).any(func(q: Vector2) -> bool: return ((p - q) / gap).length() < 1.0):
			out.append(p)
	return out


## 폭 gap.x 안에 든 둘은 높이가 gap.y 가까이 떨어지게 위아래로 벌릴 양 (낱마다, 타원). 앞뒤 차례는 그대로. fixed = 멈춰 디딘 군사: 안 비키고, 달리는 쪽이 다 비킨다.
static func apart(at: PackedVector2Array, gap: Vector2, fixed: Array[bool] = []) -> PackedFloat32Array:
	var push := PackedFloat32Array()
	push.resize(at.size())
	for pass_i in 20:
		var moved := false
		for i in at.size():
			for k in range(i + 1, at.size()):
				var dx := at[k].x - at[i].x
				if absf(dx) >= gap.x:
					continue
				var dy := (at[k].y + push[k]) - (at[i].y + push[i])
				var short := gap.y * sqrt(1.0 - dx * dx / (gap.x * gap.x)) - absf(dy)
				if short <= 0.01:
					continue
				var way := 1.0 if at[k].y >= at[i].y else -1.0
				if dy * way < 0.0:
					short += absf(dy) * 2.0
				var share := 0.5
				if not fixed.is_empty() and (fixed[i] or fixed[k]):
					if fixed[i] and fixed[k]:
						continue
					share = 1.0 if fixed[i] else 0.0
				push[k] += way * short * share
				push[i] -= way * short * (1.0 - share)
				moved = true
		if not moved:
			break
	return push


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


## 때 u의 발 자리: 몸을 낮췄다가(crouch) 튀어나와 적 앞에서 한 발 미끄러지며 서고(wind·skid), 칼을 들고 기다렸다(wait) 한 발 내디디며 베고(step_in), 겨눈 채 섰다가(rest) 나온 쪽으로 물러난다.
## lag = 장면이 열린 뒤 화면이 움직인 거리: 숨은 자리는 지금 화면 옆 끝에 붙어 있다 (적 앞자리는 땅에). 위아래로는 땅에 남는다 (안 그러면 달리며 미끄러진다).
static func foot(d: AmbushSceneData, m: Man, u: float, pace: float, lag: Vector2 = Vector2.ZERO) -> Vector2:
	var stop := stop_u(d, m)
	if u <= stop:
		return _run_in(d, m, u, m.hit - Vector2(m.side * d.skid, 0.0), stop, lag)
	if u < m.hit_u:
		var left := maxf(1.0 - (u - stop) / d.wind, 0.0)
		return m.hit - Vector2(m.side * d.skid * left * left, 0.0)
	var t := maxf(u - m.hit_u - d.rest, 0.0)
	return m.hit + Vector2(m.side * ((d.step_in if m.target else 0.0) - t * maxf(d.leave_speed * pace, m.need)), minf(t, 0.45) * m.drift)


## 적 앞에 멈추기 시작하는 때.
static func stop_u(d: AmbushSceneData, m: Man) -> float:
	return m.hit_u - d.wind - m.wait


static func _run_in(d: AmbushSceneData, m: Man, u: float, to: Vector2, till: float, lag: Vector2) -> Vector2:
	var p := clampf((u - m.go_u - d.crouch) / maxf(till - m.go_u - d.crouch, 0.01), 0.0, 1.0)
	return (m.from + Vector2(lag.x, 0.0)).lerp(to, 1.0 - pow(1.0 - p, 1.12))


## 때 u에 베는 칸 (0부터), 달리는 중이면 -1. 0 = 칼을 들고 기다림, 1 = 내려옴, 2 = 닿음, 3 = 겨눈 채 섬. 받치는 군사는 0에 머문다.
static func cut_cell(d: AmbushSceneData, m: Man, u: float) -> int:
	var t := u - m.hit_u
	if u < stop_u(d, m) or t >= d.rest:
		return -1
	if not m.target or t < -d.swing:
		return 0
	if t < 0.0:
		return d.cut_strike - 1
	return d.cut_strike if t < d.cut_hold else d.cut_frames - 1
