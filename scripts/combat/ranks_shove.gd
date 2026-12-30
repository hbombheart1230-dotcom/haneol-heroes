class_name RanksShove
extends RefCounted
## 대장전 (BossRanks): 대장이나 다른 큰 몸 그림에 덮인 채 맞은 큰 몸은 때린 쪽으로 짧게 밀린다 — 넉백 한 번 (shove_time초, 끝으로 갈수록 느려짐, 많아야 shove_rest초에 한 번).
## 계속 미끄러지지 않는다: 그래도 덮여 있으면 멎음이 풀린 뒤 걸어서 비킨다 (CommanderFormation.part). 때린 쪽이 벌어지는 쪽과 반대면 안 민다.

const AT := &"rank_shove"


## 맞아 멎은 동안의 한 틱 (EnemyHalt).
static func tick(e: Enemy, delta: float) -> void:
	if e.data == null or e.data.is_boss or e.launch.active() or not CommanderSpacing.data().rank_on or not CommanderFormation.bodies.has(e) or not BossRanks.on(CommanderFormation.members) or not BossRanks.takes(e):
		return
	if e.attack.state == EnemyAttack.State.WINDUP or GiantSide.pushing(e):
		return  # 예고 중인 몸은 안 민다 (예고 자리와 몸이 어긋나지 않게)
	var d := CommanderSpacing.data()
	var now := FightSense.now()
	var m: Array = e.get_meta(AT, [])
	if m.is_empty() or now - float(m[0]) > d.shove_rest or now < float(m[0]):
		var big := GiantSide.now_giant() != null
		var to_hero := (e.target.global_position - e.global_position) if is_instance_valid(e.target) else Vector2.ZERO
		var dir := GiantSide.mixed(e.last_hit_dir(), out_of(e), to_hero) if big else turned(e.last_hit_dir(), out_of(e))
		if dir == Vector2.ZERO:
			return
		m = [now, dir, d.giant_shove if big else 1.0]
		e.set_meta(AT, m)
	var px := speed_at(now - float(m[0]), d) * float(m[2])
	if px > 0.0:
		e.move_and_collide((m[1] as Vector2) * px * delta)
		WalkArea.keep_enemy(e)


## 순수: 밀리기 시작한 지 t초의 빠르기 (px/초): 세게 시작해 shove_time초에 0.
static func speed_at(t: float, d: CommanderSpacingData) -> float:
	return d.rank_shove * maxf(1.0 - t / maxf(d.shove_time, 0.01), 0.0)


## 순수: 때린 쪽을 벌어지는 쪽으로 45도까지만 튼다. 반대로 때렸거나 겹치지 않았으면 ZERO.
static func turned(hit: Vector2, out: Vector2) -> Vector2:
	if out == Vector2.ZERO or hit == Vector2.ZERO or hit.normalized().dot(out.normalized()) <= 0.0:
		return Vector2.ZERO
	return hit.normalized().rotated(clampf(hit.angle_to(out), -PI * 0.25, PI * 0.25))


## 벌어지는 쪽: 대장 그림에서 먼저, 아니면 다른 큰 몸에게서. 안 겹쳤으면 ZERO.
static func out_of(e: Enemy) -> Vector2:
	var me := DrawnApart.body_of(e)
	var boss := BossRanks.boss_of(CommanderFormation.members)
	var off := e.global_position - boss.global_position
	if DrawnApart.apart(off, me, DrawnApart.body_of(boss)) < 1.0:
		return DrawnApart.way_out(e, off, DrawnApart.body_of(boss))
	var out := Vector2.ZERO
	for o in CommanderFormation.bodies:
		if is_instance_valid(o) and o != e and o != boss and DrawnApart.apart(e.global_position - o.global_position, me, DrawnApart.body_of(o)) < 1.0:
			out += DrawnApart.push(e.global_position - o.global_position, me, DrawnApart.body_of(o), e._seed_id() < o._seed_id())
	return out
