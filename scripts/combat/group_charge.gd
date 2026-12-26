class_name GroupCharge
extends Node
## 떼 함성 돌격 (GroupChargeData): 고참의 자식. 영웅이 trigger_px 안이면 외치고(shout 몸짓), shout_time초 뒤 둘레 졸병과 함께
## 돌진 하나씩을 바꿔 끼워(AttackSwap) 같은 순간 예고를 시작한다. 돌진이 끝나 다시 쉬면 원래 공격으로 되돌린다.
## 예고 중·숨음·기절인 졸병은 빼고, 돌진 피해는 그 졸병의 원래 공격 피해.
## 무리 뛰기 (대마도 왜구, 사용자 12-08 '뛰어 들어오는 애들이 안 보임'): shared면 전장 하나에 박자 하나 (누가 먼저 영웅 곁에 오면 그가 무리를 이끔),
## 바꿔 끼운 공격이 뛰기면 떨어질 자리를 영웅 둘레 고리(spread_px)에 나눠 두고 무리 = 위험 예고 한 종류로 센다 (EnemyLeap.GROUP).
## 물결이 바뀐 뒤 첫 박자에는 entry_count명이 가까운 표지(왜구 배) 쪽에서 새로 나와 같이 뛰어내린다.

const NODE := &"GroupCharge"
## 전장(EnemySpawner) meta: 공유 박자 다음 시각, 표지에서 뛰어내린 물결 번호.
const NEXT := &"group_charge_next"
const ENTRY_WAVE := &"group_charge_entry_wave"

var enemy: Enemy
var data: GroupChargeData
var _wait := 0.0
var _shout := -1.0
var charges: int = 0


static func setup(e: Enemy) -> void:
	if e.data == null or e.data.group_charge == null or e.data.group_charge.charge == null:
		return
	var n := GroupCharge.new()
	n.name = String(NODE)
	n.enemy = e
	n.data = e.data.group_charge
	n._wait = n.data.first
	e.add_child(n)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(enemy) or enemy.health == null or enemy.health.is_dead() or enemy.has_meta(EnemyDeathPose.META):
		if _shout >= 0.0:  # 외치다 쓰러짐: 맡은 박자를 돌려준다 (다른 이가 곧 이끔, 독립 검토)
			_shout = -1.0
			_release()
		return
	var hero := MetaRef.valid(enemy.target) as Player
	if hero == null:
		return
	if _shout >= 0.0:
		_shout -= delta
		if _shout < 0.0:
			charge_now(hero)
		return
	_wait -= delta
	if _wait > 0.0 or enemy.global_position.distance_to(hero.global_position) > data.trigger_px or BossHush.holds(enemy):  # 우두머리 큰 한 방 숨죽임 동안은 안 외침 (독립 검토)
		return
	var host := enemy.get_parent()
	var now := EnemyAttack.now_sec()
	if data.shared and host:  # 전장 하나에 박자 하나 (먼저 온 이가 맡음)
		if float(host.get_meta(NEXT, -INF)) > now:
			_wait = 0.25
			return
		host.set_meta(NEXT, now + data.every)
	_shout = data.shout_time
	_wait = data.every
	EnemySprite.show_pose(enemy, &"shout", data.shout_time)  # 외치는 몸짓 (칸이 없는 적은 그대로 — 대마도 왜구가 없는 동작을 부르던 것, 12-24)


## 공유 박자를 곧 다시 열어 둔다 (맡았는데 아무도 못 뛰었을 때).
func _release() -> void:
	var host := enemy.get_parent() if is_instance_valid(enemy) else null
	if data.shared and host:
		host.set_meta(NEXT, EnemyAttack.now_sec() + 1.0)


## 둘레 졸병(고참 포함) count명이 한꺼번에 돌진 예고를 시작한다.
func charge_now(hero: Player) -> void:
	var before := charges
	var group: Array[Enemy] = [enemy]
	var host := enemy.get_parent()
	if host:
		for c in host.get_children():
			if group.size() >= data.count:
				break
			if c is Enemy and c != enemy and c.data and data.ally_ids.has(String(c.data.id)) \
					and (c as Enemy).global_position.distance_to(enemy.global_position) <= data.ally_radius:
				group.append(c)
	group.append_array(_entry(hero))
	var lane := (hero.global_position - enemy.global_position).normalized()
	var ring := 0
	var turn := float(posmod(enemy._seed_id(), 628)) * 0.01  # 고리 돌림은 무리에 하나 (졸병마다 따로 돌리면 고리 칸이 겹침, 통합 18.8)
	for e in group:
		var a := e.attack
		if a == null or a.state != EnemyAttack.State.READY or EnemyLeap.is_hidden(e) or e.is_stunned() or e.is_frozen() \
				or (e.reaction and e.reaction.is_down()) or e.has_node(String(Back.NODE)) or TroopFlinch.flinching(e):  # 넘어진 졸병·다른 고참이 이미 바꾼 졸병은 빼고 (독립 검토)
			continue
		var d := data.charge.duplicate() as EnemyAttackData
		d.damage = a.data.damage if a.data else d.damage
		if d.leap:
			d.set_meta(EnemyLeap.GROUP, true)
		var was := a.data
		if not AttackSwap.to(a, d):
			continue
		a.hold_left = 0.0
		a._cooldown = 0.0
		if a.begin_windup(e.global_position, hero):
			if data.parallel and lane != Vector2.ZERO:  # 나란한 띠 (영웅 쪽으로 모이지 않게) — 띠 시작도 새 방향으로 (독립 검토)
				a.aim_dir = lane
				a.aim_origin = e.global_position + lane * a.walkup_px
				a.target_point = e.global_position + lane * d.length
			if d.leap and data.spread_px > 0.0:  # 떨어질 자리를 영웅 둘레 고리에 나눠 둠 (원이 한데 겹치지 않게, 사이로 빠질 틈)
				var ang := TAU * ring / float(maxi(data.count + data.entry_count, 1)) + turn
				var goal := hero.global_position + Vector2.from_angle(ang) * data.spread_px
				goal = WalkArea.clamp_point(hero.walk_area, goal) if hero.walk_area.size() >= 3 else goal  # 걸을 수 있는 곳 안 (벽·물가 밖에 떨어지지 않게, 독립 검토)
				e.set_meta(EnemyLeap.LEAP_GOAL, goal)
				ring += 1
			EnemyActions.on_windup(e)
			var back := Back.new()  # 되돌리기는 졸병이 맡는다 (고참이 먼저 사라져도 돌진이 끝난 뒤 되돌림)
			back.name = String(Back.NODE)
			back.charge = d
			back.orig = was
			e.add_child(back)
			charges += 1
		else:
			AttackSwap.restore(a, was)
	if charges == before:
		_release()


## 물결이 바뀐 뒤 첫 박자: 영웅에게서 entry_range 안의 가장 가까운 구역 표지(왜구 배) 자리에 entry_count명을 새로 낸다 (같이 뛰어내림).
func _entry(hero: Player) -> Array[Enemy]:
	var out: Array[Enemy] = []
	var sp := enemy.get_parent() as EnemySpawner
	if data.entry_count <= 0 or sp == null or sp.waves == null:
		return out
	var wave := sp.waves.index
	if int(sp.get_meta(ENTRY_WAVE, -1000)) == wave:  # 아직 물결 전(-1)도 한 번
		return out
	var at := _landmark_near(sp, hero.global_position)
	if at == Vector2.INF:
		return out
	for i in data.entry_count:
		var e := sp.spawn_at(enemy.data, at + Vector2(-50.0 + 50.0 * i, data.entry_ahead_px), Callable(), true)  # 표지 앞 (배 몸통 막는 원 밖)
		if e:
			out.append(e)
	if not out.is_empty():  # 하나도 못 냈으면(살아 있는 수 상한) 다음 박자에 다시 (독립 검토)
		sp.set_meta(ENTRY_WAVE, wave)
	return out


## 영웅에게서 entry_range 안 가장 가까운 구역 표지 자리 (없으면 INF). 표지는 전장 옆 Arena의 표지 층 (LandmarkLayer).
func _landmark_near(sp: EnemySpawner, from: Vector2) -> Vector2:
	var arena := sp.get_parent().get_node_or_null("Arena") if sp.get_parent() else null
	var layer: LandmarkLayer = arena.get("landmarks") if arena else null
	var best := Vector2.INF
	if layer == null:
		return best
	for l in layer.items:
		var p := layer.to_global(l.position)
		if p.distance_to(from) <= data.entry_range and (best == Vector2.INF or p.distance_to(from) < best.distance_to(from)):
			best = p
	return best


## 바꿔 낀 졸병의 자식: 돌진이 끝나 다시 쉬면(READY) 원래 공격으로 되돌리고 사라진다. 그새 다른 공격으로 바뀌었으면 그냥 사라진다.
class Back extends Node:
	const NODE := &"GroupChargeBack"
	var charge: EnemyAttackData
	var orig: EnemyAttackData

	func _physics_process(_delta: float) -> void:
		var e := get_parent() as Enemy
		if e == null or e.attack == null or e.attack.data != charge:
			queue_free()
			return
		if e.attack.state == EnemyAttack.State.READY:
			AttackSwap.restore(e.attack, orig)
			queue_free()
