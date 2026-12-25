class_name MidEntrance
extends RefCounted
## 중장 무리의 등장 자리 (enemy_group_rules 12-23 5장): 막이 앞 · 몰이 옆 · 쏘기 뒤, 셋 다 화면의 한쪽 반에. 되도록 위쪽 (아래는 엄지·단추가 가린다).
## 벽·전장 밖이면 아래쪽, 그래도 안 되면 그 하나만 예전 길 (SpawnPlace.near_point). 값은 CommanderSpacingData. 난수를 안 쓴다.


## group 차례대로의 자리. 못 쓰는 자리는 Vector2.INF (부르는 쪽이 예전 길로).
static func places(sp: EnemySpawner, center: Vector2, group: Array) -> Array[Vector2]:
	var d := CommanderSpacing.data()
	var best: Array[Vector2] = []
	var most := -1
	if not d.form_on or group.size() < 2:
		best.resize(group.size())
		best.fill(Vector2.INF)
		return best
	for up: Vector2 in [Vector2.UP, Vector2.DOWN]:
		var out: Array[Vector2] = []
		var ok := 0
		for off in offsets(group, up, d):
			var at := center + CommanderFormation.fit(off, SpawnPlace.view_half(sp), d.view_pad)
			var p := sp.bounded(at)
			var bad := p.distance_to(at) > 30.0 or (sp.blocked_check.is_valid() and bool(sp.blocked_check.call(p, sp.spawn_clearance))) \
				or sp.pockets.out(p) != p or out.any(func(q: Vector2) -> bool: return q != Vector2.INF and q.distance_to(p) < d.enter_apart)
			out.append(Vector2.INF if bad else p)
			ok += int(not bad)
		if ok > most:
			most = ok
			best = out
		if ok == group.size():
			break
	return best


## 순수: 영웅에서 자리 (막이·몰이·쏘기). up = 열린 쪽.
static func offsets(group: Array, up: Vector2, d: CommanderSpacingData) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var front := 0
	var back := 0
	for x in group:
		var e := x as EnemyData
		if e == null or e.preferred_range <= 0.0:  # 막이 하나, 다음 근접은 몰이 (옆, 번갈아)
			var side := 1.0 if front % 2 == 1 else -1.0
			out.append(up * d.enter_front if front == 0 else up.rotated(deg_to_rad(d.enter_side_deg) * side) * d.enter_side)
			front += 1
		else:
			var s := -1.0 if back % 2 == 0 else 1.0
			out.append(up.rotated(deg_to_rad(d.enter_back_deg) * s) * (d.enter_back if e.preferred_range >= 300.0 else d.enter_help))
			back += 1
	return out
