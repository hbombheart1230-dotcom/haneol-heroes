class_name GiantSide
extends RefCounted
## 거대한 대장 곁 (사용자 12-29 "아직도 중장들 너무 뭉치고", CommanderSpacingData "거대한 대장 곁"): giants에 든 대장이 나와 있을 때만. 나머지 대장은 BossRanks 그대로.
## 까닭 (12-29 자취): 겹침의 94%는 큰 몸 하나였다 — 여럿이 드는 것이 아니라, 대장이 곁의 적장 위로 내려앉고 적장이 못 나왔다.
##   1. 대장이 내려앉거나 (뛰어내리기) 몸으로 밀고 온 (내닫기·옆걸음) 자리의 큰 몸은 그림 밖으로 밀려난다: push_time초 한 번, 맞은 자세, 피해 없음. 예고 중인 몸은 그대로.
##   2. 걷는 길이 대장 그림을 지나면 둘러 간다. 나가던 쪽은 나갈 때까지 지킨다.
##      치고 쉬는 몸도 덮였으면 giant_from 뒤부터 걸어 나간다 (이어치기 사이는 그대로).
##   3. 덮인 채 맞아 멎으면 때린 쪽과 바깥쪽을 섞어 밀린다 (RanksShove). 영웅 쪽으로는 안 보낸다.

const WAY := &"giant_way"
const WAY_KEEP := 0.3  ## 나가던 쪽을 기억하는 때 (초, 나가는 동안 이어진다)
const KEEP_PX := 400.0
const PUSHED := &"giant_push"  ## 큰 몸의 밀림 [시작, 쪽, 첫 빠르기]
const STEP_MAX := 0.05  ## 한 번에 밀 가장 긴 틱 (초): 멈췄다 이어져도 건너뛰지 않게

static var _leaping := false
static var _moving := false


static func reset() -> void:
	_leaping = false
	_moving = false


## 거대한 대장인가.
static func is_giant(boss: Enemy) -> bool:
	return boss != null and boss.data != null and boss.data.id in CommanderSpacing.data().giants


## 지금 대장전의 거대한 대장, 없으면 null.
static func now_giant() -> Enemy:
	var boss := BossRanks.boss_of(CommanderFormation.members)
	return boss if is_giant(boss) and CommanderSpacing.data().rank_on else null


## 판 시각마다 한 번 (CommanderFormation.refresh): 대장이 내려앉은 때를 보고 덮인 몸을 밀어낸다.
static func watch(hero: Node2D, gap: float) -> void:
	var boss := now_giant()
	if boss == null:
		reset()
		return
	var a := boss.attack
	var leaping := a != null and a.data != null and a.data.leap and a.state == EnemyAttack.State.WINDUP
	var moving := boss.has_meta(BossFrameStep.STEP) or BossChaseDash.velocity_of(boss) != Vector2.INF
	var landed := (_leaping and not leaping) or (_moving and not moving)  # 내려앉은 틱: 오는 동안 이미 밀린 몸도 다시
	var d := CommanderSpacing.data()
	_leaping = leaping
	_moving = moving
	for e in CommanderFormation.bodies:
		if e == boss or not is_instance_valid(e) or not e.is_inside_tree() or e.health.is_dead():
			continue
		if landed or moving:
			_start(e, boss, hero, d.push_time + 0.05 if landed else d.push_rest)
		_slide(e, clampf(gap, 0.0, STEP_MAX))


static func _start(e: Enemy, boss: Enemy, hero: Node2D, rest: float) -> void:
	var d := CommanderSpacing.data()
	var m: Array = e.get_meta(PUSHED, [])
	if not BossRanks.takes(e) or e.launch.active() or e.attack.state == EnemyAttack.State.WINDUP or (not m.is_empty() and absf(FightSense.now() - float(m[0])) < rest):
		return
	var off := e.global_position - boss.global_position
	var body := DrawnApart.body_of(boss)
	if DrawnApart.apart(off, DrawnApart.body_of(e), body) >= 1.0:
		return
	var way := DrawnApart.way_out(e, off, body, hero.global_position)
	var px := DrawnApart.far_out(off, DrawnApart.body_of(e), body, way)
	if px > d.push_px:
		return  # 한 번에 못 나간다 (벽 곁이라 대장 너머로 가야 함): 그림을 가로질러 밀리느니 걸어서
	e.set_meta(PUSHED, [FightSense.now(), way, px * 2.0 / d.push_time])
	EnemySprite.show_pose(e, &"hit", d.push_time + 0.05)


static func _slide(e: Enemy, dt: float) -> void:
	var m: Array = e.get_meta(PUSHED, [])
	if m.is_empty():
		return
	var v := float(m[2]) * maxf(1.0 - (FightSense.now() - float(m[0])) / CommanderSpacing.data().push_time, 0.0)
	if v > 0.0 and e.attack.state != EnemyAttack.State.WINDUP:
		e.move_and_collide((m[1] as Vector2) * v * dt)
		WalkArea.keep_enemy(e)


## 순수: 덮인 채 맞은 몸이 밀릴 쪽 — 때린 쪽과 바깥쪽을 섞고, 영웅 (to_hero) 쪽 몫은 뺀다. 안 덮였으면 ZERO.
static func mixed(hit: Vector2, out: Vector2, to_hero: Vector2) -> Vector2:
	if out == Vector2.ZERO:
		return Vector2.ZERO
	var v := out.normalized() + hit.normalized() * 0.6
	var n := to_hero.normalized()
	v -= n * maxf(v.dot(n), 0.0)
	return v.normalized() if v.length() > 0.2 else Vector2.ZERO


## 걷는 길이 대장 그림을 지나면 둘러 간다 (CommanderFormation.part, 모든 걸음). 치러 파고드는 중·제 내닫기는 그대로.
static func round_way(e: Enemy, v: Vector2) -> Vector2:
	var boss := now_giant()
	if boss == null or e == boss or e.attack == null or e.attack.state != EnemyAttack.State.READY or v.length() < 1.0:
		return v
	if FightSense.now() < float(e.get_meta(BossRanks.PRESS, 0.0)) or e.is_charging() or e.has_meta(BossFrameStep.STEP) or BossChaseDash.velocity_of(e) != Vector2.INF:
		return v
	var off := e.global_position - boss.global_position
	return DrawnApart.around(off, off + v, v, DrawnApart.body_of(e), DrawnApart.body_of(boss), CommanderSpacing.data().rank_look)


## 치고 쉬는 동안 그림에서 걸어 나가는 걸음 (CommanderFormation.settle), 안 덮였거나 아직이면 ZERO.
static func leave(e: Enemy) -> Vector2:
	var boss := now_giant()
	if boss == null or boss == e or e.attack.is_chaining() or e.attack.recover_ratio() < CommanderSpacing.data().giant_from:
		return Vector2.ZERO
	var off := e.global_position - boss.global_position
	var body := DrawnApart.body_of(boss)
	if DrawnApart.apart(off, DrawnApart.body_of(e), body) >= 1.0:
		return Vector2.ZERO
	return DrawnApart.way_out(e, off, body, e.target.global_position if is_instance_valid(e.target) else Vector2.INF) * CommanderSpacing.data().giant_leave


## 나가던 쪽: 큰 그림 밖으로 나가는 데 1초쯤 걸려, 그새 가까운 쪽이 바뀌면 그림 안에서 좌우로 오가기만 했다 (12-29 자취). 없으면 ZERO.
static func kept_way(e: Enemy) -> Vector2:
	var m: Array = e.get_meta(WAY, [])
	return m[1] if not m.is_empty() and absf(FightSense.now() - float(m[0])) < WAY_KEEP else Vector2.ZERO


static func keep_way(e: Enemy, way: Vector2) -> void:
	if now_giant():
		e.set_meta(WAY, [FightSense.now(), way])
