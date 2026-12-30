class_name DrawnApart
extends RefCounted
## 그려진 그림끼리 얼마나 떨어졌나 (대장전 대형 BossRanks의 셈, 12-29). 몸 = Vector3 (너비, 키, 발 자리 = 중심 아래). 값은 CommanderSpacingData.


## 그려진 몸 (너비, 키, 발 자리).
static func body_of(e: Enemy) -> Vector3:
	return CommanderSpacing.drawn(e)


## 순수: 두 그림이 떨어진 정도 (1 이상 = 작은 쪽이 거의 안 덮임). 그림의 가운데끼리, 네모로 잰다:
## 발 자리 타원으로는 큰 대장 (쓰시마 해적 두목 398×696)의 머리 뒤나 비스듬한 옆에 선 작은 몸이 통째로 가려지는데도 떨어진 것으로 셌다 (12-29 재기).
static func apart(off: Vector2, a: Vector3, b: Vector3) -> float:
	return worst((off + foot(a, b)) / box(a, b))


## 그림의 가운데끼리로 옮기는 몫 (발 자리 차이).
static func foot(a: Vector3, b: Vector3) -> Vector2:
	return Vector2(0.0, (a.z - a.y * 0.5) - (b.z - b.y * 0.5))


static func worst(q: Vector2) -> float:
	return maxf(absf(q.x), absf(q.y))


## 가운데끼리 이만큼 떨어지면 된다: 반 너비·반 키 합에서 작은 몸의 조금 (over_x·over_y)은 겹쳐도 봐준다.
static func box(a: Vector3, b: Vector3) -> Vector2:
	var d := CommanderSpacing.data()
	return Vector2((a.x + b.x) * 0.5 - minf(a.x, b.x) * d.over_x, (a.y + b.y) * 0.5 - minf(a.y, b.y) * d.over_y)


## 순수: 겹쳤으면 가장 짧게 빠지는 쪽 (0~1), 아니면 ZERO.
static func push(off: Vector2, a: Vector3, b: Vector3, tie: bool, room: float = CommanderSpacing.data().rank_push) -> Vector2:
	var gap := box(a, b)
	var c := off + foot(a, b)
	var k := worst(c / gap) / room
	if k >= 1.0:
		return Vector2.ZERO
	gap *= room
	var side := signf(c.x) if absf(c.x) > 4.0 else (1.0 if tie else -1.0)
	var out := Vector2(side, 0.0) if gap.x - absf(c.x) <= gap.y - absf(c.y) else Vector2(0.0, 1.0 if c.y >= 0.0 else -1.0)
	return out * minf(clampf(1.6 - k, 0.3, 1.0), (1.0 - k) * 10.0)  # 끝에서는 0부터 (밀렸다 들어왔다 떨지 않게)


## 대장 그림에서 빠지는 네 쪽 가운데 가장 가까운 열린 쪽. 벽에 막힌 쪽은 버리고 화면 밖으로 나가는 쪽은 꺼린다
## shun = 영웅 자리: 그를 지나가는 쪽도 꺼린다
## (대장이 전장 가장자리에 서면 벽 쪽으로 밀려 끼어 있던 것, 12-29 재기).
static func way_out(e: Enemy, off: Vector2, boss: Vector3, shun: Vector2 = Vector2.INF, keep: bool = true) -> Vector2:
	var a := body_of(e)
	var gap := box(a, boss) * CommanderSpacing.data().rank_push
	var c := off + Vector2(0.0, (a.z - a.y * 0.5) - (boss.z - boss.y * 0.5))
	var kept := GiantSide.kept_way(e) if keep else Vector2.ZERO
	var sp := e.get_parent() as EnemySpawner
	var best := Vector2(signf(c.x) if c.x != 0.0 else 1.0, 0.0)
	var least := INF
	for u: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
		var far := maxf(gap.x - u.x * c.x if u.y == 0.0 else gap.y - u.y * c.y, 0.0)
		var to := e.global_position + u * far
		if sp and sp.bounded(to).distance_to(to) > 15.0:
			continue
		var cost := far + (150.0 if FightSense.on_screen(sp, to, 20.0) == 0 else 0.0) - (GiantSide.KEEP_PX if u == kept else 0.0)
		if shun != Vector2.INF and Geometry2D.get_closest_point_to_segment(shun, e.global_position, to).distance_to(shun) < 70.0:
			cost += 1000.0
		if cost < least:
			least = cost
			best = u
	GiantSide.keep_way(e, best)
	return best


## 순수: way 쪽으로 이만큼 (px) 가면 그림 밖이다.
static func far_out(off: Vector2, a: Vector3, b: Vector3, way: Vector2) -> float:
	var gap := box(a, b) * CommanderSpacing.data().rank_push
	var c := off + Vector2(0.0, (a.z - a.y * 0.5) - (b.z - b.y * 0.5))
	return maxf(gap.x - way.x * c.x if way.y == 0.0 else gap.y - way.y * c.y, 0.0)


## 순수: 다른 그림을 뚫지 않고 둘러 가는 걸음. off = 내 자리 (그 몸에서), to = 갈 곳 (그 몸에서). 곧장 가면 그림에 들어가게 될 때만 그 변을 따라, 돌아가는 길이 짧은 모서리로 돈다 (제가 있는 쪽으로 돌아 멀어지지 않게, 37).
static func around(off: Vector2, to: Vector2, v: Vector2, a: Vector3, b: Vector3, look: float, room: float = CommanderSpacing.data().rank_push) -> Vector2:
	var low := foot(a, b)
	var gap := box(a, b)
	var now := worst((off + low) / gap)
	if now < 1.0:
		return v
	var next := worst((off + v * look + low) / gap)
	if next >= room or next >= now:
		return v
	var me := off + low
	var at := to + low
	var q := me / gap
	if absf(q.x) >= absf(q.y):  # 옆에 있다: 위아래로 돌아간다
		return Vector2(0.0, v.length() * _short(me.y, at.y, gap.y))
	return Vector2(v.length() * _short(me.x, at.x, gap.x), 0.0)


## 순수: from에서 +edge·-edge 어느 모서리로 돌아야 to까지 짧은가 (같으면 to 쪽).
static func _short(from: float, to: float, edge: float) -> float:
	var more := absf(edge + from) + absf(edge + to) - absf(edge - from) - absf(edge - to)
	return signf(more) if absf(more) > 1.0 else (1.0 if to >= from else -1.0)


## 순수: 자리들 (영웅에서, asks 차례). boss·axis = 대장 자리·방향, body = 그려진 몸 (너비, 키, 발 자리), asks = [몸, 쪽, 시작 각(도), 거리]. 다 막히면 가장 덜 덮이는 자리, 화면 안에 하나도 없으면 INF.
static func places(boss: Vector2, axis: Vector2, boss_body: Vector3, asks: Array, half: Vector2, d: CommanderSpacingData, open: Callable, room: float = d.rank_room) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var taken: Array = [[boss, boss_body]]
	for a: Array in asks:
		out.append(place(axis, a, taken, half, d, open, room))
	return out


## 순수: 한 마리의 자리 (정하면 taken에 넣는다).
static func place(axis: Vector2, a: Array, taken: Array, half: Vector2, d: CommanderSpacingData, open: Callable, room: float) -> Vector2:
	var lows := PackedVector2Array()  # 앞에 정한 자리마다 발 자리 차이·네모 (각마다 다시 셈하지 않게)
	var gaps := PackedVector2Array()
	for t: Array in taken:
		lows.append(foot(a[0], t[1]))
		gaps.append(box(a[0], t[1]))
	var q := _find(axis, a, float(a[1]), taken, lows, gaps, half, d, open, room)
	if q[1] < room:
		var r := _find(axis, a, -float(a[1]), taken, lows, gaps, half, d, open, room)  # 이쪽에는 설 곳이 없다: 반대쪽
		q = r if r[1] > q[1] else q  # 어디에도 없으면 가장 덜 덮이는 자리
	if q[0] != Vector2.INF:
		taken.append([q[0], a[0]])
	return q[0]


## 순수: 지금은 떨어져 있는데 이대로 (서로의 빠르기 차 rel) look초 가면 그림이 겹치나.
static func meets(off: Vector2, rel: Vector2, a: Vector3, b: Vector3, look: float) -> bool:
	var low := foot(a, b)
	var gap := box(a, b)
	return worst((off + low) / gap) >= 1.0 and (worst((off + rel * look + low) / gap) < 1.0 or worst((off + rel * look * 0.5 + low) / gap) < 1.0)


## 순수: 대장 쪽에서 이 각 (도) 안에만 선다. 그림이 넓은 대장일수록 넓게.
static func reach_deg(boss: Vector3, d: CommanderSpacingData) -> float:
	return d.rank_reach + clampf((boss.x - d.big_from) * d.big_deg, 0.0, d.big_max)


static func _find(axis: Vector2, a: Array, side: float, taken: Array, lows: PackedVector2Array, gaps: PackedVector2Array, half: Vector2, d: CommanderSpacingData, open: Callable, room: float) -> Array:
	var best := Vector2.INF
	var most := -1.0
	var ats := PackedVector2Array()
	for t: Array in taken:
		ats.append(t[0])
	var hot := 0
	var wide := reach_deg((taken[0] as Array)[1], d)
	for back in (1 if a.size() > 4 and float(a[4]) <= float(a[3]) else 3):  # 더 물러설 수 없으면 한 번만
		var r := minf(float(a[3]) + back * d.rank_far, float(a[4]) if a.size() > 4 else INF)
		var deg := float(a[2])
		while deg <= wide:
			var q := CommanderFormation.fit(axis.rotated(deg_to_rad(deg) * side) * r, half, d.view_pad)
			var k := room if taken.is_empty() else INF
			for j in lows.size():  # 방금 막은 몸부터 (가장 작은 값이라 차례는 상관없다)
				var i := (hot + j) % lows.size()
				var u := (q - ats[i] + lows[i]) / gaps[i]
				k = minf(k, maxf(absf(u.x), absf(u.y)))
				if k <= most:
					hot = i
					break
			if k > most and open.call(q):
				best = q
				most = k
				if k >= room:
					return [best, most]
			deg += 6.0
	return [best, most]
