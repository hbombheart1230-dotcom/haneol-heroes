class_name FoePairs
extends Node
## 적장의 협공 (사용자 12-24, 첫 무대 = 적장 사냥): 겹쳐 나온 적장 둘이 짝이 되어 '몰고 기다렸다 치기'를 한다.
## 차례: 쉼 → 외침 (몰이, 짝은 제자리에서 조준) → 몰이의 넓은 쓸기 → 떨어진 순간 짝의 좁은 찌르기 → 쉼.
## 깨짐: 짝 하나가 쓰러지면 짝이 풀리고, 협공 중에 하나가 휘청이면 그 협공이 끊긴다 — 둘 다 "협공이 깨졌다" + 남은 쪽이 머뭇거린다.
## 생성기의 자식 노드 하나가 한 번에 한 짝만 돌린다. 보이기는 FoePairLook (시뮬에서는 안 그림). 수치는 FoePairData.

enum Step { REST, CALL, HERD, AMBUSH }

const NODE_NAME := "FoePairs"
const DATA: FoePairData = preload("res://data/pairs/herd_ambush.tres")

var data: FoePairData = DATA
var sp: EnemySpawner
var herder: Enemy
var waiter: Enemy
var step := Step.REST
var left := 0.0
## 이번 협공에서 깨졌다고 알린 수 (시험·촬영이 읽는다).
var broken := 0
var done := 0
var _was_herd: EnemyAttackData
var _was_wait: EnemyAttackData
var _strikes := 0
var _dazed: Enemy
var _daze_left := 0.0


static func attach(spawner: EnemySpawner) -> FoePairs:
	if spawner == null:
		return null
	var p := spawner.get_node_or_null(NODE_NAME) as FoePairs
	if p == null:
		p = FoePairs.new()
		p.name = NODE_NAME
		p.sp = spawner
		spawner.add_child(p)
	return p


static func of(spawner: Node) -> FoePairs:
	return spawner.get_node_or_null(NODE_NAME) as FoePairs if spawner else null


## 이 적이 지금 짝인가 (FoePairLook·시험).
func paired(e: Enemy) -> bool:
	return e != null and _both() and (e == herder or e == waiter)


func live() -> bool:
	return step != Step.REST


func _physics_process(delta: float) -> void:
	tick(delta)


func tick(delta: float) -> void:
	if sp == null or not is_instance_valid(sp):
		return
	if _dazed:  # 깨진 뒤 머뭇거림이 끝나면 다시 걷는다
		_daze_left -= delta
		if _daze_left <= 0.0:
			if _alive(_dazed):
				_dazed.remove_meta(BossPilsalAnswer.STAND)
			_dazed = null
	if not _both():
		_lost()
		_find()
		return
	var hero := sp.target as Node2D
	if hero == null:
		return
	if step != Step.REST and (_shaken(herder) or _shaken(waiter)):  # 협공 중에 하나가 휘청임: 끊긴다
		_break(waiter if _shaken(herder) else herder)
		return
	left -= delta
	match step:
		Step.REST:
			if left <= 0.0 and _ready_for(herder) and _ready_for(waiter) and herder.global_position.distance_to(hero.global_position) <= data.start_range:
				_call(hero)
		Step.CALL:
			waiter.attack.hold(0.3)
			herder.attack.hold(0.1)
			if left <= 0.0:
				_was_herd = herder.attack.data
				if _start(herder, data.herd, hero):
					_strikes = herder.attack.strikes
					step = Step.HERD
				elif left <= -data.give_up:
					_rest(data.every * 0.5)
		Step.HERD:
			waiter.attack.hold(0.3)
			if herder.attack.strikes != _strikes:  # 몰이의 공격이 떨어졌다 → 짝의 차례 (예고는 이제부터: 둘이 겹치지 않는다)
				_restore(herder, _was_herd)
				_was_wait = waiter.attack.data
				waiter.remove_meta(BossPilsalAnswer.STAND)
				if _start(waiter, data.ambush, hero):
					_strikes = waiter.attack.strikes
					step = Step.AMBUSH
				else:
					_rest(data.every)
			elif herder.attack.state == EnemyAttack.State.READY:  # 예고가 끊겼다 (갑옷이 깨져 풀림 등): 협공이 깨졌다
				_break(waiter)
		Step.AMBUSH:
			if waiter.attack.strikes != _strikes:
				_restore(waiter, _was_wait)
				done += 1
				_rest(data.every)
			elif waiter.attack.state == EnemyAttack.State.READY:  # 짝의 예고가 끊겼다
				_break(herder)
	FoePairLook.tick(self, hero)


## 순수: 짝이 될 수 있는 적장 — 정예·중장 (대장 아님), 혼자 싸울 줄 아는 쪽 (북·깃발로 돕는 정예는 아님).
static func fits(d: EnemyData) -> bool:
	return d != null and not d.is_boss and (d.is_elite or d.boss_feel != null) and not FoeHuntPlan.helper(d) and d.move_speed > 0.0


func _both() -> bool:
	return _alive(herder) and _alive(waiter)


## e는 이미 지워진 적일 수 있어 형을 적지 않는다 (지워진 것을 Enemy 칸에 넘기면 오류).
static func _alive(e) -> bool:
	return e != null and is_instance_valid(e) and e.health != null and not e.health.is_dead() and not e.is_queued_for_deletion()


static func _shaken(e: Enemy) -> bool:
	return e.is_stunned() or e.is_frozen() or (e.reaction != null and e.reaction.is_staggered())


static func _ready_for(e: Enemy) -> bool:
	return e.attack != null and e.attack.state == EnemyAttack.State.READY and not _shaken(e) and not SpawnEntry.rising(e)


## 짝 찾기: 사냥의 from_round 바퀴부터, 짝 없는 적장 둘 (먼저 나온 차례대로). 영웅에게 가까운 쪽이 몰이.
func _find() -> void:
	if not FoeHunt.on() or FoeHunt.round_index() < data.from_round:
		return
	var free: Array[Enemy] = []
	for c in sp.get_children():
		var e := c as Enemy
		if e and _alive(e) and fits(e.data) and not e.has_meta(EnemyDeathPose.META) and not SpawnEntry.rising(e):
			free.append(e)
	if free.size() < 2:
		return
	pair(free[0], free[1])


## 둘을 짝으로 (시험·촬영도 부른다).
func pair(a: Enemy, b: Enemy) -> void:
	var hero := sp.target as Node2D
	var swap := hero != null and b.global_position.distance_squared_to(hero.global_position) < a.global_position.distance_squared_to(hero.global_position)
	herder = b if swap else a
	waiter = a if swap else b
	_rest(data.first_wait)


## 짝 하나가 쓰러졌다: 남은 쪽이 있으면 깨졌다고 알리고 머뭇거린다.
func _lost() -> void:
	if herder == null and waiter == null:
		return
	var alone: Enemy = herder if _alive(herder) else waiter if _alive(waiter) else null
	if alone:
		_break(alone, true)
	herder = null
	waiter = null
	step = Step.REST


## 협공이 깨졌다: 예고를 거두고, 남은 쪽 who가 머뭇거린다. apart = 짝이 풀림 (하나가 쓰러짐).
func _break(who: Enemy, apart: bool = false) -> void:
	for one in [herder, waiter]:
		if _alive(one):
			var e: Enemy = one
			e.remove_meta(BossPilsalAnswer.STAND)
			if e.attack and e.attack.state == EnemyAttack.State.WINDUP and (e.attack.data == data.herd or e.attack.data == data.ambush):
				e.attack.cancel()
			_restore(e, _was_herd if e == herder else _was_wait)
	_was_herd = null
	_was_wait = null
	if _alive(who):
		who.attack.hold(data.hesitate)
		who.set_meta(BossPilsalAnswer.STAND, true)
		_dazed = who
		_daze_left = data.hesitate
	broken += 1
	FoePairLook.broke(self, who)
	if not apart:
		_rest(data.every)


func _call(hero: Node2D) -> void:
	step = Step.CALL
	left = data.call_time
	waiter.set_meta(BossPilsalAnswer.STAND, true)  # 기다리는 쪽은 제자리에서 겨눈다
	FoePairLook.called(self, hero)


func _rest(secs: float) -> void:
	step = Step.REST
	left = secs
	if _alive(waiter) and waiter != _dazed:
		waiter.remove_meta(BossPilsalAnswer.STAND)


## 협공 공격 d를 지금 예고부터 시작한다 (GroupCharge와 같은 길). 못 하면 원래 공격으로 되돌리고 false.
func _start(e: Enemy, d: EnemyAttackData, hero: Node2D) -> bool:
	var a := e.attack
	var was := a.data
	if a.state != EnemyAttack.State.READY or not AttackSwap.pair(a, d):
		return false
	a.hold_left = 0.0
	a._cooldown = 0.0
	if a.begin_windup(e.global_position, hero):
		EnemyActions.on_windup(e)
		return true
	AttackSwap.restore(a, was)
	return false


static func _restore(e, was: EnemyAttackData) -> void:
	if was and _alive(e) and e.attack and e.attack.state != EnemyAttack.State.WINDUP:
		AttackSwap.restore(e.attack, was)
