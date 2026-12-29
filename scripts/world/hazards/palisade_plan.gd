class_name PalisadePlan
extends RefCounted
## 대마도 목책의 셈 (37, 순수 계산 — 시험이 직접 읽는다): 토막마다 어디에 언제 솟고 스러지나, 군사마다 누구를 언제 치나.
## 자리는 화면 왼쪽 위 기준 px, 때는 u (큰 타 = 0).


class Piece:
	var id: int  ## 처음 정한 번호: 뒤에 토막이 늘어도 먼지·흙·예고 비킴이 바뀌지 않는다
	var at: Vector2  ## 밑동
	var row: int  ## 몇째 줄 (획)
	var up_u: float  ## 솟는 때
	var sink_u: float
	var cell: int
	var side := 1.0  ## 기운 쪽 (±1)
	var size := 1.0
	var lean := Vector2.ZERO  ## 졸병 발에서 밑동까지
	var held := false  ## 받치는 군사 앞의 낮은 토막: 그림을 안 바꾼다
	var kept: Array = []  ## 다 서서 가만히 있는 그림 [나무·흙, 그림자] (떠 둔 점들)
	var kept_see := -1.0  ## 떠 둘 때의 진하기
	var foe := -1  ## 밑에서 솟을 졸병 번호 (-1 = 줄을 잇는 토막)


## 졸병 p를 맡은 획 (어느 획도 안 맡으면 가장 가까운 높이의 줄).
static func row_of(sweep: SetPieceSweepData, p: Vector2, size: Vector2) -> int:
	var best := 0
	var least := INF
	for r in sweep.strokes.size():
		var s := sweep.strokes[r]
		var u := s.land_u(p, size)
		var far := absf(s.at(p.x / size.x if s.points[0].x < 0.5 else 1.0 - p.x / size.x, size).y - p.y)
		var cost := far + (0.0 if u != INF else 10000.0)
		if cost < least:
			least = cost
			best = r
	return best


## 토막 모두. props = 큰 소품 그림 칸 (아래 = 밑동), foes = 화면 안 졸병, face = 자리마다 적 쪽(±1)을 주는 셈.
static func pieces(d: PalisadeLineData, sweep: SetPieceSweepData, foes: Array[Vector2], size: Vector2, hero: Vector2, face: Callable, props: Array[Rect2] = []) -> Array[Piece]:
	var out: Array[Piece] = []
	var cols := maxi(ceili(size.x / d.step), 3)
	var wide := size.x / cols
	var used := {}
	for r in sweep.strokes.size():
		var s := sweep.strokes[r]
		var own: Array[int] = []
		own.resize(cols)
		own.fill(-1)
		var mine: Array[int] = []
		for i in foes.size():
			if row_of(sweep, foes[i], size) == r:
				mine.append(i)
		var line := _line(d, s, foes, mine, size)
		for i in mine:  # 칸마다 줄에서 가장 가까운 졸병 하나 밑에. 줄에서 먼 졸병은 제 발밑에 따로
			var c := clampi(floori(foes[i].x / wide), 0, cols - 1)
			var off := absf(foes[i].y - line)
			if off < d.bend and (own[c] < 0 or off < absf(foes[own[c]].y - line)):
				own[c] = i
		for c in cols:
			var p := Piece.new()
			p.row = r
			p.foe = own[c]
			var x := (c + 0.5) * wide
			if p.foe >= 0:
				used[p.foe] = true
				p.at = Vector2(clampf(foes[p.foe].x, x - wide * 0.2, x + wide * 0.2), foes[p.foe].y + 10.0)
				p.lean = p.at - foes[p.foe]
				p.up_u = sweep.land_u(foes[p.foe], size)
			else:
				p.at = Vector2(x + wide * 0.08 * sin(c * 2.4 + r), _between(own, foes, c, line + 10.0) + 7.0 * sin(c * 1.7 + r * 2.0))
				p.up_u = _spread(d, s, sweep, own, foes, c, wide, size)
			p.cell = (c + r * 2) % (d.wood.cells.x * d.wood.cells.y)
			p.size = 0.97 + 0.06 * fposmod(c * 0.618 + r * 0.37, 1.0)
			p.sink_u = d.sink.x + d.sink.y * r + d.sink.z * (c + 0.5) / cols
			out.append(p)
	var clear := func(p: Piece) -> bool: return not near(d, p.at, hero) and not blocked(d, p.at, props)
	out = out.filter(clear)
	for i in foes.size():  # 같은 칸에 더 선 졸병: 발밑에 토막 하나
		if not used.has(i) and out.size() < d.most:
			var p := stray(d, sweep, foes[i], size, i)
			p.foe = i
			if clear.call(p) and not out.any(func(q: Piece) -> bool: return absf(q.at.x - p.at.x) < wide and absf(q.at.y - p.at.y) < 74.0):
				out.append(p)
	for i in out.size():
		out[i].id = i
		out[i].side = face.call(out[i].at)
	return out


## 줄에서 떨어진 졸병 밑에 홀로 서는 온전한 한 토막 (말뚝 셋짜리와 넷짜리를 번갈아, 크기는 줄과 같다).
static func stray(d: PalisadeLineData, sweep: SetPieceSweepData, foe: Vector2, size: Vector2, n: int) -> Piece:
	var p := Piece.new()
	p.row = row_of(sweep, foe, size)
	p.lean = Vector2(0.0, 10.0)
	p.at = foe + p.lean
	p.up_u = sweep.land_u(foe, size)
	p.cell = d.low_cell if n % 2 == 0 else 2
	p.sink_u = d.sink.x + d.sink.y * p.row + d.sink.z * foe.x / size.x
	return p


## 영웅 곁이라 세우지 않는 자리인가.
static func near(d: PalisadeLineData, at: Vector2, hero: Vector2) -> bool:
	var off := at - hero
	return absf(off.x) < d.hero_room.x and off.y > -d.hero_room.y and off.y < d.hero_room.z


## 큰 소품 그림을 가로지르는 자리인가 (소품 밑동보다 앞이면 아니다). 그림 칸 가장자리는 비어 있어 조금 좁게 본다.
static func blocked(d: PalisadeLineData, at: Vector2, props: Array[Rect2]) -> bool:
	var mine := Rect2(at - d.prop_room, Vector2(d.prop_room.x * 2.0, d.prop_room.y))
	return props.any(func(r: Rect2) -> bool:
		return at.y < r.end.y + 6.0 and mine.intersects(r.grow_individual(-r.size.x * 0.08, -r.size.y * 0.08, -r.size.x * 0.08, 0.0)))


## 줄의 높이: 그 줄 졸병이 가장 많이 걸리는 높이 (졸병이 없으면 획의 높이). 화면 위아래 끝에 너무 붙지 않게.
static func _line(d: PalisadeLineData, s: SetPieceStroke, foes: Array[Vector2], mine: Array[int], size: Vector2) -> float:
	var best := s.at(0.5, size).y
	var most := 0
	for i in mine:
		var n := mine.filter(func(k: int) -> bool: return absf(foes[k].y - foes[i].y) < d.bend).size()
		if n > most:
			most = n
			best = foes[i].y
	return clampf(best, d.wood.size.y * 1.2, size.y - 30.0)


## 잇는 토막의 높이: 양옆 졸병 밑 토막 사이를 곧게 잇고, 끝 너머로는 줄 높이로 돌아온다.
static func _between(own: Array[int], foes: Array[Vector2], c: int, line: float) -> float:
	var a := c - 1
	while a >= 0 and own[a] < 0:
		a -= 1
	var b := c + 1
	while b < own.size() and own[b] < 0:
		b += 1
	var left := foes[own[a]].y + 10.0 if a >= 0 else line
	var right := foes[own[b]].y + 10.0 if b < own.size() else line
	return lerpf(left, right, float(c - a) / (b - a))


## 잇는 토막이 솟는 때: 가장 먼저 솟은 졸병 밑 토막에서 한 칸씩 번진다 (늦어도 큰 타에). 줄에 졸병이 없으면 획이 지나는 때.
static func _spread(d: PalisadeLineData, s: SetPieceStroke, sweep: SetPieceSweepData, own: Array[int], foes: Array[Vector2], c: int, wide: float, size: Vector2) -> float:
	var u := INF
	for k in own.size():
		if own[k] >= 0:
			u = minf(u, sweep.land_u(foes[own[k]], size) + d.ripple * absi(k - c))
	return minf(u, 0.0) if u != INF else s.land_u(s.at((c + 0.5) * wide / size.x if s.points[0].x < 0.5 else 1.0 - (c + 0.5) * wide / size.x, size), size)


## 틈의 군사: 먼저 튕기는 졸병부터 고르게 골라 한 사람씩 (몸이 안 겹치게, 제때 닿을 수 있는 적만). 튕긴 몸이 떨어지는 때(late)에 친다.
## 남는 군사는 목책 뒤에서 받친다. 돌려줌 = 군사 차례대로 [군사, 맡은 졸병 번호 (-1 = 받침), 앞에 선 토막 (받침만)].
static func men(d: PalisadeLineData, sweep: SetPieceSweepData, foes: Array[Vector2], size: Vector2, hero: Vector2, warn: float, wall: Array[Piece], props: Array[Rect2] = []) -> Array:
	var g := d.guard
	var free: Array[Array] = []
	for i in foes.size():
		var p := foes[i]
		for side: float in ([1.0, -1.0] if p.x < size.x * 0.5 else [-1.0, 1.0]):  # 가까운 옆에서 먼저
			var m := _man(g, side, p + Vector2(-side * g.stand_off, -4.0), size)
			m.target = true
			m.foe = p
			m.hit_u = sweep.land_u(p, size) + d.late
			if not AmbushPlan.clear_top(m, props, size.x):
				continue
			var early := g.wind + g.crouch + absf(m.hit.x - m.from.x) / g.top_speed
			if m.hit.x < 40.0 or m.hit.x > size.x - 40.0 or absf(m.hit.x - m.from.x) > size.x * 0.6 or near(d, m.hit, hero) or shoved(g, m.hit, hero) > 56.0 or m.hit_u - early < -warn + 0.05:
				continue
			m.wait = clampf(m.hit_u - early + warn - 0.05, 0.0, g.wait.y)
			m.go_u = m.hit_u - early - m.wait
			free.append([m, i, null])
			break
	free.sort_custom(func(a: Array, b: Array) -> bool: return a[0].hit_u < b[0].hit_u)
	var out: Array = []
	for one in free:  # 소품 앞이라 목책이 못 서는 자리의 졸병은 군사가 먼저 맡는다
		if out.size() < d.blades / 2 and blocked(d, foes[one[1]] + Vector2(0.0, 10.0), props) and _room(g, out, one[0]):
			out.append(one)
	for k in range(out.size(), d.blades):  # 때를 넷으로 나눠, 조각마다 이미 고른 이와 떨어진 첫 사람
		for i in range(free.size() * k / d.blades, free.size()):
			if _room(g, out, free[i][0]):
				out.append(free[i])
				break
	var line := wall.filter(func(p: Piece) -> bool: return p.foe < 0 and p.at.x > 60.0 and p.at.x < size.x - 60.0)
	while out.size() < d.blades + d.backs and not line.is_empty():  # 이미 선 군사에게서 가장 먼 토막 뒤에
		var best: Piece = line[0]
		var far := -1.0
		for p: Piece in line:
			var room := absf(p.at.x - hero.x) * 0.5 + 200.0
			for o: Array in out:
				room = minf(room, (o[0].hit - p.at).length())
			if room > far:
				far = room
				best = p
		line.erase(best)
		if far < g.gap.x:
			break
		var m := _man(g, 1.0 if best.at.x < size.x * 0.5 else -1.0, best.at - Vector2(0.0, d.behind), size)
		AmbushPlan.clear_top(m, props, size.x)
		if m.hit.x != best.at.x and out.any(func(o: Array) -> bool: return (o[0].hit - m.hit).length() < g.gap.x):
			continue
		m.hit_u = 0.2 + 0.08 * out.size()
		m.go_u = maxf(best.up_u - 0.1, -warn + 0.05)
		m.wait = maxf(m.hit_u - g.wind - g.crouch - absf(m.hit.x - m.from.x) / g.top_speed - m.go_u, 0.0)
		m.go_u = m.hit_u - g.wind - m.wait - g.crouch - absf(m.hit.x - m.from.x) / g.top_speed
		out.append([m, -1, best])
	for k in out.size():
		out[k][0].body = k % 3
		AmbushPlan.retime(g, out[k][0], out[k][0].hit_u, size.x)
	return out


## 영웅을 비키느라 그 자리에서 위아래로 밀려날 거리 (ambush_painter._around_hero와 같은 셈): 크면 칼이 안 닿아 받치기만 하게 된다.
static func shoved(g: AmbushSceneData, at: Vector2, hero: Vector2) -> float:
	var off := (at - hero - Vector2(0.0, 16.0)).abs()
	return g.hero_clear * (1.0 - smoothstep(0.25, 1.0, clampf(off.x / (g.hero_clear * 2.8), 0.0, 1.0))) - off.y


## 이미 고른 군사들과 몸도 때도 안 겹치나.
static func _room(g: AmbushSceneData, out: Array, m: AmbushPlan.Man) -> bool:
	return out.all(func(o: Array) -> bool: return ((o[0].hit - m.hit) / g.gap).length() > 1.0 and absf(o[0].hit_u - m.hit_u) > 0.03)


static func _man(g: AmbushSceneData, side: float, hit: Vector2, size: Vector2) -> AmbushPlan.Man:
	var m := AmbushPlan.Man.new()
	m.side = side
	m.hit = hit
	m.from = Vector2(-g.hide_out if side > 0.0 else size.x + g.hide_out, hit.y)
	return m


## 군사가 설 틈을 낸다: 맡은 적 밑이 아닌 토막 가운데 군사 자리에 걸친 것을 뺀다. 받치는 군사 앞 토막은 낮은 것으로.
static func open_gaps(d: PalisadeLineData, wall: Array[Piece], men_: Array) -> Array[Piece]:
	for o: Array in men_:
		if o[2]:
			(o[2] as Piece).cell = d.low_cell
			(o[2] as Piece).held = true
	wall = wall.filter(func(p: Piece) -> bool:
		return p.foe >= 0 or not men_.any(func(o: Array) -> bool:
			return o[1] >= 0 and absf(p.at.x - o[0].hit.x) < d.step * 0.62 and absf(p.at.y - o[0].hit.y) < 62.0))
	for p in wall:
		unlike(d, wall, p)
	return wall


## 같은 그림이 나란히 두 번 서지 않게: 가장 가까운 이웃 다섯과 겹치면 다른 칸으로.
static func unlike(d: PalisadeLineData, wall: Array[Piece], p: Piece) -> void:
	if p.held:
		return
	var by := wall.filter(func(q: Piece) -> bool: return q != p and absf(q.at.x - p.at.x) < d.step * 1.6 and absf(q.at.y - p.at.y) < 90.0)
	by.sort_custom(func(a: Piece, b: Piece) -> bool: return a.at.distance_squared_to(p.at) < b.at.distance_squared_to(p.at))
	var taken := by.slice(0, 5).map(func(q: Piece) -> int: return q.cell)
	var n := d.wood.cells.x * d.wood.cells.y
	for k in n:
		if not taken.has((p.cell + k) % n):
			p.cell = (p.cell + k) % n
			return


## 토막 안 k번째 말뚝이 늦는 시간: 첫 말뚝은 제때, 나머지는 차례를 섞어 하나씩.
static func wait(d: PalisadeLineData, p: Piece, k: int) -> float:
	var n: int = d.cuts[p.cell].size() + 1 if p.cell < d.cuts.size() else 1
	return d.stagger * ((k * 2 + p.id) % n if n % 2 else (k + p.id) % n)


## 말뚝이 모두 자리 잡고 아직 스러지지 않아 그림이 한 틀도 안 바뀌는가 (큰 타에 들썩이는 동안은 아니다).
static func still(d: PalisadeLineData, p: Piece, u: float) -> bool:
	return u > p.up_u + d.stagger * d.cuts[p.cell].size() + d.rise + d.settle + 0.001 and u < p.sink_u and (u < 0.0 or u > d.lunge.y)


## 나무가 땅 위로 나온 몫 (0 = 땅속, 1 = 다 섬, 넘치면 튀어 오름). late = 이 말뚝이 늦는 시간.
static func out_of_ground(d: PalisadeLineData, p: Piece, u: float, late: float = 0.0) -> float:
	var age := u - p.up_u - late
	if age <= 0.0:
		return 0.0
	var up := minf(age / d.rise, 1.0)
	up += d.overshoot * maxf(1.0 - absf(age - d.rise) / (d.settle if age > d.rise else d.rise), 0.0)
	if u >= 0.0:
		up += d.lunge.x * maxf(1.0 - u / d.lunge.y, 0.0)
	return up * (1.0 - smoothstep(p.sink_u + late, p.sink_u + late + d.sink_time, u))
