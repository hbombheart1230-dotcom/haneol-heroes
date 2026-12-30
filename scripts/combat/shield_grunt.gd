class_name ShieldGrunt
extends RefCounted
## 방패병 '길막이' (EnemyBehaviourData turn_rate_deg·guard_break_*·blocks_dash, 2026-12-04 사용자 "길막하는 애들").
## 앞면은 천천히 돌고(옆·뒤로 돌아가면 열림), 앞으로 여러 번·무겁게 맞으면 방패를 내리고, 앞면에 닿은 내닫기를 멈춘다(긴 내닫기는 깨고 지나감).
## 앞면 메타는 ShieldBlock.FACE를 같이 쓴다 (받는 배율·'막힘'). 수치(체력·피해)는 그대로. 설계: 노트 shield_block_and_shield_grunt.md.

const DOWN_UNTIL := &"shield_down_until"
const HITS := &"shield_front_hits"
const DASH_AT := &"shield_dash_block_at"
const LAST_HIT := &"shield_last_front_hit"


static func active(e: Enemy) -> bool:
	var b := e.data.behaviour if e and e.data else null
	return b != null and (b.turn_rate_deg > 0.0 or b.guard_break_hits > 0 or b.blocks_dash)


static func is_down(e: Enemy, now: float) -> bool:
	return now < float(e.get_meta(DOWN_UNTIL, -1.0))


static func drop(e: Enemy, now: float, seconds: float) -> void:
	if seconds > 0.0:
		e.set_meta(DOWN_UNTIL, maxf(float(e.get_meta(DOWN_UNTIL, -1.0)), now + seconds))
		e.set_meta(HITS, 0)
		var sheet := e.data.sprite_sheet if e.data else null
		if sheet and sheet.has_anim("break"):  # 무너지는 동작(굽힌 그림에 있으면): 내린 동안 그 칸 (EnemySprite.pose_anim)
			e.set_meta(&"pose", ["break", now + seconds])


## 앞면을 to 쪽으로 rate(도/초)만큼만 돌린 것. cur가 비면 바로 to.
static func turn(cur: Vector2, to: Vector2, rate_deg: float, delta: float) -> Vector2:
	if to.length_squared() < 0.0001:
		return cur
	if cur.length_squared() < 0.0001 or rate_deg <= 0.0:
		return to.normalized()
	var ang := cur.angle_to(to)
	var step := deg_to_rad(rate_deg) * delta
	return cur.normalized().rotated(clampf(ang, -step, step))


## 매 틀 (Enemy._physics_process, 받는 배율 바꾸기 전에).
static func tick(e: Enemy, delta: float, now: float) -> void:
	if not active(e):
		return
	var b := e.data.behaviour
	var to := EnemySteer.dir_to_target(e)
	if b.turn_rate_deg > 0.0:
		e.set_meta(ShieldBlock.FACE, turn(e.get_meta(ShieldBlock.FACE, Vector2.ZERO), ShieldWall.facing(e, to), b.turn_rate_deg, delta))
	ShieldMarch.tick(e, now)
	if ShieldWall.stands(e, now):
		e.knockback = Vector2.ZERO  # 벽에 선 방패는 막은 타에 밀리지 않는다 (움찔은 그림만)
	if b.blocks_dash and MoveTier.reads(e):  # 정면 내닫기 막기는 어려움부터 (영웅 탈출 수단, 메인 12-04)
		_block_dash(e, b, now)
	if e.attack and e.attack.state != EnemyAttack.State.READY and e.has_meta(&"pose") and String((e.get_meta(&"pose") as Array)[0]) in ["break", ShieldMarch.GUARD]:
		e.remove_meta(&"pose")  # 방패 내린 채 밀치기를 시작하면 무너짐 동작보다 공격 예고 동작이 먼저


static func _block_dash(e: Enemy, b: EnemyBehaviourData, now: float) -> void:
	var p := MetaRef.valid(e.target) as Player
	if p == null or p.is_dead() or not p.is_dashing() or is_down(e, now) or now - float(e.get_meta(DASH_AT, -9.0)) < 0.4:
		return
	var off := p.global_position - e.global_position
	if off.length() > e.body_radius * e.size_mult + p.body_radius + 6.0 or not ShieldBlock.blocking(e):
		return
	if p.velocity.dot(-off) <= 0.0:  # 방패 쪽으로 내닫을 때만 (붙어 있다가 옆·뒤로 빠지는 내닫기는 그대로, 검토 104425b7)
		return
	e.set_meta(DASH_AT, now)
	var c := p.get_node_or_null("SkillCaster") as SkillCaster
	if c and c.dash_auto and c.dash_auto.walk.long_dash:  # 긴 내닫기(성장): 방패를 깨고 지나간다
		drop(e, now, b.heavy_break_time)
		return
	DashAutoSkill.stop_long(p)
	p.apply_control(e, off.normalized() * b.dash_bounce, 0.12)


## 살아 있는 채 맞았을 때 (ShieldBlock.on_hit에서). heavy = 영웅 3타째 강타.
static func on_hit(e: Enemy, now: float, heavy: bool) -> void:
	var b := e.data.behaviour
	if b.guard_break_hits <= 0 or is_down(e, now):
		return
	var leads := ShieldBand.leads(e)
	if leads and BossSkillBreak.pending(e) != BossSkillBreak.Kind.NONE:  # 무리의 앞: 기술 네 가지(4타·내닫아 치기·반격·꾹)는 어느 쪽에서든 한 번에
		ShieldWall.fall(e, now)
	elif leads and ShieldBlock.blocking(e):  # 평타(3타째 포함)로는 앞에서 안 내려간다
		clink(e, now)
	elif heavy:
		drop(e, now, b.heavy_break_time)
	elif ShieldBlock.blocking(e):
		if now - float(e.get_meta(LAST_HIT, -99.0)) > b.guard_break_time:
			e.set_meta(HITS, 0)  # 한동안 안 맞았으면 처음부터 (띄엄띄엄 맞은 것까지 쌓이지 않게)
		e.set_meta(LAST_HIT, now)
		var n := int(e.get_meta(HITS, 0)) + 1
		e.set_meta(HITS, n)
		if n >= b.guard_break_hits:
			drop(e, now, b.guard_break_time)


## 막힌 타: 방패가 뒤로 밀리듯 움찔하고 둔탁한 소리 (머리 위 방패는 GuardIcon이 뛰게 한다). 잇단 타에 소리가 겹치지 않게 사이를 둔다.
static func clink(e: Enemy, now: float) -> void:
	if now - float(e.get_meta(LAST_HIT, -99.0)) < 0.12:
		return
	e.set_meta(LAST_HIT, now)
	if e.reaction:
		e.reaction.jolt(-(e.get_meta(ShieldBlock.FACE, Vector2.DOWN) as Vector2), 1.0)
	ShieldPose.sparks(e, 1.0)
	if Feedback.instance:
		Feedback.instance.play(&"mat_blunt", 0.05, 1.3)
