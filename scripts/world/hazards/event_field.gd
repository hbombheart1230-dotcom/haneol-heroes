class_name EventField
extends RefCounted
## 전장 사건의 남는 자리 (BattleEventData.linger_*): 친 뒤 남은 동안 안에 선 적·영웅을 움직인다 — 끌림·바람·미끄러짐.
## 순수 계산 drift()와, 그것을 몸에 입히는 apply() (영웅은 move_and_collide + 걸을 곳, 적은 같은 걸음 + WalkArea.keep_enemy).


## 점 p가 자리 c 안일 때 이번 틱 흘러갈 속도(px/s). own_vel = 자기 움직임 (미끄러짐), angle = 사건 방향.
static func drift(d: BattleEventData, c: Vector2, angle: float, p: Vector2, own_vel: Vector2) -> Vector2:
	var v := Vector2.ZERO
	if d.linger_pull != 0.0:
		var to := c - p
		if to.length_squared() > 16.0:
			v += to.normalized() * d.linger_pull
	if d.linger_wind != Vector2.ZERO:
		v += d.linger_wind.rotated(angle)
	if d.linger_slide > 0.0 and own_vel.length_squared() > 25.0:
		v += own_vel.normalized() * d.linger_slide
	return v


## 남은 자리 spots 안의 몸들을 delta초만큼 흘린다. 움직인 적 수, 영웅을 움직였는지.
static func apply(d: BattleEventData, spots: PackedVector2Array, angle: float, host: StageHazards, delta: float) -> Vector2i:
	var moved := Vector2i.ZERO
	if d.hits_enemies():
		for e in host.enemies():
			var en := e as Enemy
			if en == null or not is_instance_valid(en) or en.health == null or not en.health.is_alive() or (en.data and en.data.is_boss):
				continue
			var c := _spot(d, spots, angle, en.global_position, en.body_radius * en.size_mult)
			if c == Vector2.INF:
				continue
			var v := drift(d, c, angle, en.global_position, en.velocity)
			if v != Vector2.ZERO:
				en.move_and_collide(v * delta)
				WalkArea.keep_enemy(en)
				moved.x += 1
	var p := host.player
	if d.hits_hero() and p and is_instance_valid(p) and not p.is_dashing():
		var c := _spot(d, spots, angle, p.global_position, 0.0)
		if c != Vector2.INF:
			var v := drift(d, c, angle, p.global_position, p.velocity)
			if v != Vector2.ZERO:
				p.move_and_collide(v * delta)
				if p.walk_area.size() >= 3:
					p.global_position = WalkArea.clamp_point(p.walk_area, p.global_position)
				moved.y = 1
	return moved


static func _spot(d: BattleEventData, spots: PackedVector2Array, angle: float, p: Vector2, r: float) -> Vector2:
	for s in spots:
		if EventPlan.covers(d, s, angle, p, r):
			return s
	return Vector2.INF
