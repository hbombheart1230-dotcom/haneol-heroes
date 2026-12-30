class_name FormationSpawn
extends RefCounted
## 대형 내보내기·돌리기 (EnemySpawner에서 나눔): 물결 차례에 FormationData가 오면 자리마다 먹 번짐 예고 뒤 구성원이 서고,
## 생성기 tick마다 살아 있는 대형의 머리(FormationBrain)를 돌린다 (헤드리스 시뮬도 같은 길).


## 대형 하나: 가운데는 영웅 위나 아래 spawn_dist (화면 세로가 길어 가로 줄이 화면 안에 든다), RING은 영웅 둘레.
static func spawn(sp: EnemySpawner, d: FormationData) -> FormationBrain:
	if d == null or d.member == null or sp.target == null:
		return null
	var t := sp.target.global_position
	var anchor := t
	var facing := Vector2.DOWN
	var wall := ShieldScreen.behind(sp, d)  # 방패 벽이 있으면 그 바로 뒤에 두 줄로
	if not wall.is_empty() and d.shape != FormationData.Shape.RING:
		facing = wall[1]
		anchor = sp.bounded(wall[0] - facing * ShieldMarch.DATA.wall_back)
	elif d.shape != FormationData.Shape.RING:
		var up := -1.0 if sp.rng.randf() < 0.5 else 1.0
		var other := _live_anchor(sp)
		if other != Vector2.INF:  # 이미 대형이 있으면 영웅 반대쪽에 (두 묶음이 겹쳐 서지 않게)
			up = -1.0 if other.y > t.y else 1.0
		var dir := Vector2(0.0, up).rotated(sp.rng.randf_range(-0.35, 0.35))
		anchor = sp.bounded(t + dir * d.spawn_dist)
		if anchor.distance_to(t) < d.spawn_dist * 0.6:  # 벽에 막혀 너무 가까우면 반대쪽
			anchor = sp.bounded(t - dir * d.spawn_dist)
		facing = (t - anchor).normalized()
	var b := FormationBrain.new(d, sp, anchor, facing)
	sp.formations.append(b)
	var placed := 0
	var hid := 0  # 벽 뒤에 세운 수
	for i in d.count:
		var slot := i
		var want := b.slot_point(i)
		if not wall.is_empty() and hid < int(wall[4]) and ShieldScreen.on_side(d, want - anchor, wall[1]):
			want = ShieldScreen.spot(wall[0], wall[1], wall[2], wall[3], wall[4], hid)
			hid += 1
		var at: Variant = free_point(sp, want)  # 바위·가림막 속 자리면 그 자리 가까이 빈 곳 (모양 유지)
		if at == null:  # 둘레가 다 막혔다: 이 구성원은 내지 않는다 (바위 속에 서지 않게; 대형은 빈자리로 센다)
			b.skip()
			continue
		sp.warn_spawn(d.member, at, false, i * sp.group_spread, func(e: Enemy) -> void: b.join(e, slot))
		placed += 1
	if placed == 0:  # 한 명도 못 세웠으면 대형이 아니다 (부른 쪽이 '나옴'으로 세지 않게, Codex 2026-12-01)
		sp.formations.erase(b)
		return null
	return b


## 살아 있는 마지막 대형의 가운데 (없으면 INF).
static func _live_anchor(sp: EnemySpawner) -> Vector2:
	for i in range(sp.formations.size() - 1, -1, -1):
		if not sp.formations[i].is_over():
			return sp.formations[i].anchor
	return Vector2.INF


## p가 장애물(바위·가림막) 속이면 그 둘레를 가까운 고리부터 (30px씩, 8방향) 훑어 첫 빈 자리 (걸을 곳 안).
## 생성기 난수를 쓰지 않는다 (다시 뽑아도 다른 적 등장 자리가 그대로). 다 막히면 null (그 구성원은 내지 않는다).
static func free_point(sp: EnemySpawner, p: Vector2) -> Variant:
	var at := sp.bounded(p)
	if not sp.blocked_check.is_valid() or not bool(sp.blocked_check.call(at, sp.spawn_clearance)):
		return sp.pockets.out(at)  # 주머니면 가까운 열린 곳 (난수 안 씀)
	for ring in range(1, 9):
		for k in 8:
			var q := sp.bounded(p + Vector2.from_angle(TAU * k / 8.0) * 30.0 * ring)
			if not bool(sp.blocked_check.call(q, sp.spawn_clearance)):
				return sp.pockets.out(q)
	return null


static func tick_all(sp: EnemySpawner, delta: float) -> void:
	for b: FormationBrain in sp.formations:
		b.tick(delta)
	sp.formations = sp.formations.filter(func(b: FormationBrain) -> bool: return not b.is_over())
