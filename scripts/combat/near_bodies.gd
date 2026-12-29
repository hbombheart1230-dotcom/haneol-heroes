class_name NearBodies
extends RefCounted
## 큰 몸 짝마다 하는 셈을 줄인다 (37 S20 재기: 몸 수의 제곱으로 늘던 것). 값은 하나도 안 바뀐다 (tests/test_ranks_same.gd):
## 안 닿을 만큼 떨어진 짝은 가로·세로 차이만 보고 거르고, 몸 크기와 네모는 같은 크기끼리 한 번만 센다.
## 대장은 틱 안에서도 커지고 (GiantForm) 자리를 미리 보므로 거르지 않고 그때그때 센다.

## 대장이 아닌 큰 몸 가운데 가장 넓은 너비·가장 큰 키·가장 먼 발 자리 차이 (measure).
static var _most := Vector2.INF
static var _low := 0.0
## CommanderFormation.bodies와 같은 차례의 몸 크기.
static var sizes: Array[Vector3] = []


## 분신도 벌어지는 셈을 부르므로 목록에서 거르기 전의 큰 몸 모두를 본다.
static func measure(bigs: Array[Enemy]) -> void:
	_most = Vector2.ZERO
	_low = 0.0
	for e in bigs:
		if not e.data.is_boss:
			var b := DrawnApart.body_of(e)
			_most = _most.max(Vector2(b.x, b.y))
			_low = maxf(_low, absf(b.z - b.y * 0.5))


static func take(bodies: Array[Enemy]) -> void:
	sizes = []
	for e in bodies:
		sizes.append(DrawnApart.body_of(e))


## 내 몸 mine과 대장이 아닌 몸의 발 자리가 가로나 세로로 이만큼 떨어지면 DrawnApart.apart ≥ room (32비트 끝자리 여유를 더한다).
static func clear_of(mine: Vector3, room: float) -> Vector2:
	return Vector2(maxf(_most.x, mine.x) * room, maxf(_most.y, mine.y) * room + _low + maxf(_low, absf(mine.z - mine.y * 0.5))) * 1.02


## 다른 큰 몸 그림까지 가장 가까운 정도 (DrawnApart.apart, 1 이상 = 안 덮임). limit보다 먼 것은 얼마나 먼지 안 잰다 (INF일 수 있다).
static func nearest(e: Enemy, limit: float) -> float:
	var least := INF
	var mine := DrawnApart.body_of(e)
	var me := e.global_position
	var far := Vector2.INF if e.data.is_boss else clear_of(mine, limit)
	var bodies := CommanderFormation.bodies
	var last := Vector3.INF
	var low := Vector2.ZERO
	var gap := Vector2.ONE
	for i in bodies.size():
		var o := bodies[i]
		if not is_instance_valid(o) or o == e or not o.is_inside_tree():
			continue
		var off := me - o.global_position
		var boss := o.data.is_boss
		if not boss and (absf(off.x) > far.x or absf(off.y) > far.y):
			continue
		var body := DrawnApart.body_of(o) if boss else sizes[i]
		if body != last:
			last = body
			low = DrawnApart.foot(mine, body)
			gap = DrawnApart.box(mine, body)
		var q := (off + low) / gap
		least = minf(least, maxf(absf(q.x), absf(q.y)))
	return least


## 대장이 아닌 다른 큰 몸들에게서 벌어지는 쪽 (BossRanks.parting의 몫).
static func push(e: Enemy, mine: Vector3, room: float) -> Vector2:
	var out := Vector2.ZERO
	var me := e.global_position
	var far := clear_of(mine, room)
	var bodies := CommanderFormation.bodies
	for i in bodies.size():
		var o := bodies[i]
		if not is_instance_valid(o) or o == e or not o.is_inside_tree() or o.data.is_boss:
			continue
		var off := me - o.global_position
		if absf(off.x) <= far.x and absf(off.y) <= far.y:
			out += DrawnApart.push(off, mine, sizes[i], e._seed_id() < o._seed_id(), room)
	return out


## 대장전이 아닐 때 벌어지는 쪽 (CommanderFormation.parting): 발 자리 타원으로.
static func oval_push(e: Enemy) -> Vector2:
	var out := Vector2.ZERO
	var d := CommanderSpacing.data()
	var me := e.global_position
	var mine := DrawnApart.body_of(e)
	var far := Vector2.INF if e.data.is_boss else Vector2(maxf(_most.x, mine.x) * d.gap_x, maxf(_most.y, mine.y) * d.gap_y) * 1.02
	var bodies := CommanderFormation.bodies
	for i in bodies.size():
		var o := bodies[i]
		if not is_instance_valid(o) or o == e or not o.is_inside_tree():
			continue
		if o.data.is_boss:
			out += CommanderFormation.part_push(me - CommanderFormation.ahead(o), CommanderFormation.gap_of(e, o), e._seed_id() < o._seed_id())
			continue
		var off := me - o.global_position
		if absf(off.x) <= far.x and absf(off.y) <= far.y:
			out += CommanderFormation.part_push(off, CommanderFormation.gap_of(e, o), e._seed_id() < o._seed_id())
	return out
