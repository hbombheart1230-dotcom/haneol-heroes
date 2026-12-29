extends RefCounted
## 대장전 자리 셈의 처음 꼴 (d701e544, 풀어 쓴 그대로). test_ranks_same이 빨라진 셈과 똑같은 값을 내는지 견준다. 고치지 않는다: 셈의 뜻을 바꿀 때만 함께 바꾼다.

const HERO := 75.0


static func apart(off: Vector2, a: Vector3, b: Vector3) -> float:
	var q := (off + Vector2(0.0, (a.z - a.y * 0.5) - (b.z - b.y * 0.5))) / box(a, b)
	return maxf(absf(q.x), absf(q.y))


static func box(a: Vector3, b: Vector3) -> Vector2:
	var d := CommanderSpacing.data()
	return Vector2((a.x + b.x) * 0.5 - minf(a.x, b.x) * d.over_x, (a.y + b.y) * 0.5 - minf(a.y, b.y) * d.over_y)


static func push(off: Vector2, a: Vector3, b: Vector3, tie: bool, room: float = CommanderSpacing.data().rank_push) -> Vector2:
	var k := apart(off, a, b) / room
	if k >= 1.0:
		return Vector2.ZERO
	var gap := box(a, b) * room
	var c := off + Vector2(0.0, (a.z - a.y * 0.5) - (b.z - b.y * 0.5))
	var side := signf(c.x) if absf(c.x) > 4.0 else (1.0 if tie else -1.0)
	var out := Vector2(side, 0.0) if gap.x - absf(c.x) <= gap.y - absf(c.y) else Vector2(0.0, 1.0 if c.y >= 0.0 else -1.0)
	return out * minf(clampf(1.6 - k, 0.3, 1.0), (1.0 - k) * 10.0)  # 끝에서는 0부터 (밀렸다 들어왔다 떨지 않게)


static func around(off: Vector2, to: Vector2, v: Vector2, a: Vector3, b: Vector3, look: float, room: float = CommanderSpacing.data().rank_push) -> Vector2:
	if apart(off, a, b) < 1.0 or apart(off + v * look, a, b) >= room or apart(off + v * look, a, b) >= apart(off, a, b):
		return v
	var foot := Vector2(0.0, (a.z - a.y * 0.5) - (b.z - b.y * 0.5))
	var gap := box(a, b)
	var me := off + foot
	var at := to + foot
	var q := me / gap
	if absf(q.x) >= absf(q.y):  # 옆에 있다: 위아래로 돌아간다
		return Vector2(0.0, v.length() * _short(me.y, at.y, gap.y))
	return Vector2(v.length() * _short(me.x, at.x, gap.x), 0.0)


static func _short(from: float, to: float, edge: float) -> float:
	var more := absf(edge + from) + absf(edge + to) - absf(edge - from) - absf(edge - to)
	return signf(more) if absf(more) > 1.0 else (1.0 if to >= from else -1.0)


static func meets(off: Vector2, rel: Vector2, a: Vector3, b: Vector3, look: float) -> bool:
	return apart(off, a, b) >= 1.0 and (apart(off + rel * look, a, b) < 1.0 or apart(off + rel * look * 0.5, a, b) < 1.0)


static func reach_deg(boss: Vector3, d: CommanderSpacingData) -> float:
	return d.rank_reach + clampf((boss.x - d.big_from) * d.big_deg, 0.0, d.big_max)


static func place(axis: Vector2, a: Array, taken: Array, half: Vector2, d: CommanderSpacingData, open: Callable, room: float) -> Vector2:
	var q := _find(axis, a, float(a[1]), taken, half, d, open, room)
	if q[1] < room:
		var r := _find(axis, a, -float(a[1]), taken, half, d, open, room)  # 이쪽에는 설 곳이 없다: 반대쪽
		q = r if r[1] > q[1] else q  # 어디에도 없으면 가장 덜 덮이는 자리
	if q[0] != Vector2.INF:
		taken.append([q[0], a[0]])
	return q[0]


static func _find(axis: Vector2, a: Array, side: float, taken: Array, half: Vector2, d: CommanderSpacingData, open: Callable, room: float) -> Array:
	var best := [Vector2.INF, -1.0]
	for far in (1 if a.size() > 4 and float(a[4]) <= float(a[3]) else 3):  # 더 물러설 수 없으면 한 번만
		var r := minf(float(a[3]) + far * d.rank_far, float(a[4]) if a.size() > 4 else INF)
		var deg := float(a[2])
		while deg <= reach_deg((taken[0] as Array)[1], d):
			var q := CommanderFormation.fit(axis.rotated(deg_to_rad(deg) * side) * r, half, d.view_pad)
			var k := room if taken.is_empty() else INF
			for t: Array in taken:
				k = minf(k, apart(q - (t[0] as Vector2), a[0], t[1]))
				if k <= float(best[1]):
					break
			if k > float(best[1]) and open.call(q):
				best = [q, k]
				if k >= room:
					return best
			deg += 6.0
	return best


static func spot(me: Vector2, boss: Vector2, axis: Vector2, mine: Vector3, body: Vector3, reach: float, others: Array, open: Callable, old: Vector2, d: CommanderSpacingData) -> Vector2:
	var best := Vector2.INF
	var least := INF
	var wide := minf(reach_deg(body, d) + d.rank_lean, d.rank_reach + d.big_max)
	var step := wide * 2.0 / ceilf(wide / 3.0)
	for k: float in [d.rank_in, d.rank_tip]:
		var deg := -wide
		while deg <= wide + 0.01:
			var q := axis.rotated(deg_to_rad(deg)) * reach * k
			deg += step
			if apart(q - boss, mine, body) < d.rank_strike:
				continue
			var cost := me.distance_to(q) + absf(me.angle_to(q)) * 60.0  # 영웅을 돌아가는 길은 더 멀다
			if cost < least:
				cost += 0.0 if clear(me, q, center(boss, mine, body), box(mine, body)) else 150.0
			if old != Vector2.INF:
				cost += minf(old.distance_to(q), 60.0)
			if cost >= least:
				continue
			for o: Array in others:
				if apart(q - (o[0] as Vector2), mine, o[1]) < 1.0:
					cost += 200.0
			if cost < least and open.call(q):
				least = cost
				best = q
	return best


static func center(boss: Vector2, mine: Vector3, body: Vector3) -> Vector2:
	return boss - Vector2(0.0, (mine.z - mine.y * 0.5) - (body.z - body.y * 0.5))


static func find(me: Vector2, at: Vector2, mid: Vector2, half: Vector2, open: Callable) -> Vector2:
	var nodes: Array[Vector2] = [at]  # 이미 와 있는 모서리는 뺀다 (거기 멈춰 서지 않게)
	for s: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		for q: Vector2 in [mid + s * (half + Vector2.ONE * 6.0), s * (HERO + 6.0)]:
			if me.distance_to(q) > 6.0 and not _inside(q, mid, half) and not _inside(q, Vector2.ZERO, Vector2.ONE * HERO) and open.call(q):
				nodes.append(q)
	var far: Array[float] = [0.0]  # 길목에서 at까지 남은 길 (at에서 거꾸로 센다)
	far.resize(nodes.size())
	far.fill(INF)
	far[0] = 0.0
	var done := {}
	var best := at
	var least := INF
	while done.size() < nodes.size():
		var k := -1
		for i in nodes.size():
			if not done.has(i) and (k < 0 or far[i] < far[k]):
				k = i
		if far[k] >= least:
			break
		done[k] = true
		if far[k] + me.distance_to(nodes[k]) < least and _free(me, nodes[k], mid, half, me, at):
			least = far[k] + me.distance_to(nodes[k])
			best = nodes[k]
		for i in nodes.size():
			var way := far[k] + nodes[k].distance_to(nodes[i])
			if not done.has(i) and way < far[i] and _free(nodes[k], nodes[i], mid, half, me, at):
				far[i] = way
	return best


static func _free(a: Vector2, b: Vector2, mid: Vector2, half: Vector2, me: Vector2, at: Vector2) -> bool:
	return (_inside(me, mid, half) or _inside(at, mid, half) or clear(a, b, mid, half)) \
		and (_inside(me, Vector2.ZERO, Vector2.ONE * HERO) or _inside(at, Vector2.ZERO, Vector2.ONE * HERO) or clear(a, b, Vector2.ZERO, Vector2.ONE * HERO))


static func _inside(q: Vector2, mid: Vector2, half: Vector2) -> bool:
	return absf(q.x - mid.x) < half.x and absf(q.y - mid.y) < half.y


static func clear(a: Vector2, b: Vector2, mid: Vector2, half: Vector2) -> bool:
	var t0 := 0.0
	var t1 := 1.0
	var u := a - mid
	var v := b - a
	for i in 2:
		if absf(v[i]) < 0.001:
			if absf(u[i]) >= half[i]:
				return true
			continue
		var x := (-half[i] - u[i]) / v[i]
		var y := (half[i] - u[i]) / v[i]
		t0 = maxf(t0, minf(x, y))
		t1 = minf(t1, maxf(x, y))
	return t1 - t0 <= 0.0001
