class_name RanksPath
extends RefCounted
## 대장전에서 자리까지 가는 길 (BossRanks._way, 37 독립 읽기): 대장 그림과 영웅을 함께 비켜 가는 가장 짧은 길.
## 까닭: 영웅을 도는 쪽과 대장을 도는 쪽을 따로 정하니 서로 반대로 당겨 그 자리에서 떨거나 멀어졌다 (해적 두목·다람쥐 곁).
## 길목은 두 네모 (대장 그림·영웅 둘레)의 모서리뿐이라 셈이 짧고, 막혔을 때만 KEEP초마다 몸마다 한 번 찾는다.

const WAY := &"rank_way"  ## [찾은 시각, 자리, 다음 길목 (영웅에서)]
const KEEP := 0.1
const HERO := 75.0  ## 영웅 둘레 네모의 반 (px): 칼 자리보다 안쪽


## 다음 길목 (영웅에서). 곧장 갈 수 있으면 at.
static func next(e: Enemy, p: Node2D, boss: Enemy, at: Vector2, room: float) -> Vector2:
	return along(e, p, at, room, DrawnApart.body_of(e), DrawnApart.body_of(boss), CommanderFormation.ahead(boss))


## next와 같다: 몸 크기와 대장이 설 자리를 이미 아는 쪽이 부른다 (BossRanks._way).
static func along(e: Enemy, p: Node2D, at: Vector2, room: float, mine: Vector3, body: Vector3, ahead: Vector2) -> Vector2:
	var me := e.global_position - p.global_position
	var mid := center(ahead - p.global_position, mine, body)
	var half := DrawnApart.box(mine, body) * room
	if _free(me, at, mid, half, me, at):
		e.remove_meta(WAY)
		return at
	var now := FightSense.now()
	var m: Array = e.get_meta(WAY, [])
	if m.size() == 3 and now - float(m[0]) < KEEP and now >= float(m[0]) and at.distance_to(m[1]) < 30.0 and me.distance_to(m[2]) > 6.0:
		return m[2]
	var sp := e.get_parent() as EnemySpawner
	var from := p.global_position
	var to := find(me, at, mid, half, func(q: Vector2) -> bool: return sp == null or sp.bounded(from + q).distance_to(from + q) < 20.0)
	e.set_meta(WAY, [now, at, to])
	return to


## 대장 그림의 가운데 (내 발 자리로 옮긴 것, DrawnApart.apart와 같은 셈).
static func center(boss: Vector2, mine: Vector3, body: Vector3) -> Vector2:
	return boss - Vector2(0.0, (mine.z - mine.y * 0.5) - (body.z - body.y * 0.5))


## 순수: me에서 at까지 두 네모 (mid ± half, 영웅 ± HERO)의 모서리를 거치는 가장 짧은 길의 첫 길목. 길이 없으면 at.
static func find(me: Vector2, at: Vector2, mid: Vector2, half: Vector2, open: Callable) -> Vector2:
	var hero := Vector2.ONE * HERO
	var no_mid := _inside(me, mid, half) or _inside(at, mid, half)
	var no_hero := _inside(me, Vector2.ZERO, hero) or _inside(at, Vector2.ZERO, hero)
	var nodes := PackedVector2Array([at])  # 이미 와 있는 모서리는 뺀다 (거기 멈춰 서지 않게)
	for s: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		for q: Vector2 in [mid + s * (half + Vector2.ONE * 6.0), s * (HERO + 6.0)]:
			if me.distance_to(q) > 6.0 and not _inside(q, mid, half) and not _inside(q, Vector2.ZERO, hero):
				nodes.append(q)
	var n := nodes.size()
	var far := PackedFloat64Array()  # 길목에서 at까지 남은 길 (at에서 거꾸로 센다)
	far.resize(n)
	far.fill(INF)
	far[0] = 0.0
	var state := PackedByteArray()  # 1 열린 길목 (벽은 닿을 수 있게 됐을 때 한 번만 묻는다) · 2 끝났거나 벽
	state.resize(n)
	state[0] = 1
	var best := at
	var least := INF
	while true:
		var k := -1
		for i in n:
			if state[i] != 2 and (k < 0 or far[i] < far[k]):
				k = i
		if k < 0 or far[k] >= least:
			break
		state[k] = 2
		var from := nodes[k]
		var whole := far[k] + me.distance_to(from)
		if whole < least and (no_mid or clear(me, from, mid, half)) and (no_hero or clear(me, from, Vector2.ZERO, hero)):
			least = whole
			best = from
		for i in n:
			if state[i] == 2:
				continue
			var way := far[k] + from.distance_to(nodes[i])
			if way >= far[i] or way >= least or not (no_mid or clear(from, nodes[i], mid, half)) or not (no_hero or clear(from, nodes[i], Vector2.ZERO, hero)):
				continue
			if state[i] == 0:
				state[i] = 1 if open.call(nodes[i]) else 2
			if state[i] == 1:
				far[i] = way
	return best


## 순수: a에서 b로 곧장 가도 두 네모에 안 걸리나. 이미 안에 서 있거나 자리가 안이면 그 네모는 안 본다.
static func _free(a: Vector2, b: Vector2, mid: Vector2, half: Vector2, me: Vector2, at: Vector2) -> bool:
	return (_inside(me, mid, half) or _inside(at, mid, half) or clear(a, b, mid, half)) \
		and (_inside(me, Vector2.ZERO, Vector2.ONE * HERO) or _inside(at, Vector2.ZERO, Vector2.ONE * HERO) or clear(a, b, Vector2.ZERO, Vector2.ONE * HERO))


static func _inside(q: Vector2, mid: Vector2, half: Vector2) -> bool:
	return absf(q.x - mid.x) < half.x and absf(q.y - mid.y) < half.y


## 순수: a–b 선이 네모 (mid ± half) 안을 지나지 않나 (변을 스치는 것은 괜찮다).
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
