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
	var me := e.global_position - p.global_position
	var mine := DrawnApart.body_of(e)
	var body := DrawnApart.body_of(boss)
	var mid := center(CommanderFormation.ahead(boss) - p.global_position, mine, body)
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
