class_name FoePairs
extends Node
## 적장의 협공 (사용자 12-24, 본편과 적장 사냥): 함께 있는 적장 (정예·중장) 둘이 짝이 되어 '몰고 기다렸다 치기'를 한다.
## 차례: 쉼 → 외침 (몰이, 짝은 제자리에 멈춤) → 몰이의 넓은 쓸기 (내달아 자리를 뺏음) → 떨어진 순간 짝의 다른 공격 (제자리 찌르기, 쏘는 적이면 쏘기) → 쉼.
## 짝은 되도록 다른 종류의 적끼리, 쏘는 적이 기다리는 쪽 (검객 + 조총).
## 깨짐: 짝 하나가 쓰러지면 짝이 풀리고, 협공 중에 하나가 휘청이면 그 협공이 끊긴다 — 둘 다 "협공이 깨졌다" + 남은 쪽이 머뭇거린다.
## 생성기의 자식 노드 하나가 한 번에 한 짝만 돌린다. 보이기는 FoePairLook (시뮬에서는 안 그림). 수치는 FoePairData.

enum Step { REST, CALL, HERD, AMBUSH }

const NODE_NAME := "FoePairs"
const MINE := &"foe_pair_attack"  # 협공 공격의 사본 (피해를 그 적의 배율로)
const DATA_PATH := "res://data/pairs/herd_ambush.tres"

var data: FoePairData = table()
var sp: EnemySpawner
var herder: Enemy
var waiter: Enemy
var step := Step.REST
## 짝을 세우지 않는 판 (시험이 켠다. 끝없는 싸움은 생성기를 보고 안다).
var side := false
var with_boss := false  # 지금 짝이 옆 적장 + 본편의 대장인가 (FoePairBoss)
var calm := false  # 이 판은 협공을 쉰다 (첫 전장의 보통, FoePairData.calm)
static var sim_off := false  # 봇 전후 재기용 (HH_AP_NO_PAIR): 협공 끔
var left := 0.0
## 영웅이 묶임·끌림·날아감에서 풀린 뒤 지난 초 (묶인 동안 0): 묶어 놓고 협공으로 때리지 않는다 (HeroBound, 메인 12-27).
var free_for := 99.0
## 이번 협공에서 깨졌다고 알린 수 (시험·촬영이 읽는다).
var broken := 0
var done := 0
## 묶임·예고 끊김으로 조용히 미뤄진 수.
var delayed := 0
var _was_herd: EnemyAttackData
var _was_wait: EnemyAttackData
var _strikes := 0
var _fly := -1.0  # 몰이의 화살이 날아가는 동안 남은 초 (본편 대장전, -1 = 아직 안 쳤다)
## 이 짝이 한 번이라도 외쳤나 (외친 적 없는 짝이 쓰러진 것은 깨진 협공이 아니다 — 글은 귀하게).
var _called := false
## 깨짐 글을 띄운 칸 (물결 차례).
var _text_wave := -99
var _dazed: Enemy
var _made := {}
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
func paired(e) -> bool:
	return _alive(e) and _both() and (e == herder or e == waiter)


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
	FoePairBoss.arrange(self, delta)
	if not _both():
		_lost()
		_find()
		return
	var hero := MetaRef.valid(sp.target) as Node2D
	if hero == null:
		return
	free_for = 0.0 if HeroBound.now(hero as Player) else free_for + delta
	if step != Step.REST and (free_for <= 0.0 or (with_boss and _shaken(waiter))) and _landed():  # 협공이 맞아서 날아간 것: 여기서 끝난 협공이다 (쉼을 다 쉰다 — 미룸으로 치면 2초 만에 또 온다)
		_drop()
		done += int(step == Step.AMBUSH)
		_rest(_every())
		return
	if step != Step.REST and (free_for <= 0.0 or _shaken(herder) or _shaken(waiter)):  # 협공 중에 하나나 영웅이 묶임: 조용히 미뤄지고 풀린 뒤 다시 온다
		_delay()
		return
	if with_boss and step in [Step.CALL, Step.HERD] and FoePairBoss.shut(waiter):  # 필살·광폭·무력화가 끼어들었다: 거둔다
		_delay()
		left = _every() if _fly >= 0.0 else left  # 몰이는 이미 쳤다: 쉼을 다 쉰다
		return
	left -= delta
	if step != Step.REST:  # 외침부터 짝의 공격까지 다른 적은 새 공격을 시작하지 않는다 (큰 예고는 한 번에 하나, 차례로 — 진짜 싸움 촬영에서 협공이 다른 예고에 묻혔다)
		for c in sp.get_children():
			var o := c as Enemy
			if o and o != herder and o != waiter and o.attack and not (o.data and o.data.is_boss):
				o.attack.hold(data.hush)
	match step:
		Step.REST:
			if left <= 0.0 and _boss_ok() and _ready_for(herder) and _ready_for(waiter) and free_for >= data.after_bound and not FoeHuntControl.pincer_waits(herder, waiter) and herder.global_position.distance_to(hero.global_position) <= data.start_range \
					and FightSense.on_screen(sp, herder.global_position) != 0 and FightSense.on_screen(sp, waiter.global_position) != 0:  # 둘 다 화면 안일 때만 (외침이 보이게)
				_call(hero)
		Step.CALL:
			waiter.attack.hold(0.3)
			herder.attack.hold(0.1)
			if left <= 0.0:
				_was_herd = herder.attack.data
				if _start(herder, FoePairBoss.herd_for(self), hero):
					_strikes = herder.attack.strikes
					step = Step.HERD
				elif left <= -data.give_up:
					_rest(_every() * 0.5)
		Step.HERD:
			waiter.attack.hold(0.3)
			if _fly < 0.0 and _struck(herder):
				_fly = FoePairBoss.flight(self)
			elif _fly > 0.0:
				_fly = maxf(_fly - delta, 0.0)
			if _fly == 0.0:  # 몰이의 공격이 떨어졌다 → 짝의 차례 (예고는 이제부터: 둘이 겹치지 않는다)
				_restore(herder, _was_herd)
				var hit := FoePairBoss.thrust_for(self) if with_boss else ambush_for(waiter)
				_was_wait = waiter.attack.data if hit == data.ambush or with_boss else null  # 제 쏘기는 제 공격 차례 그대로 (되돌릴 것 없음)
				_unstand(waiter)
				if _start(waiter, _sized(hit, waiter) if hit == data.ambush else hit, hero):
					_strikes = waiter.attack.strikes
					step = Step.AMBUSH
				else:
					_rest(_every())
			elif _fly < 0.0 and herder.attack.state == EnemyAttack.State.READY:  # 예고가 끊겼다 (받아치기 등): 조용히 미룸
				_delay()
		Step.AMBUSH:
			if _struck(waiter):  # 쳤다·쐈다
				_restore(waiter, _was_wait)
				done += 1
				_rest(_every())
			elif waiter.attack.state == EnemyAttack.State.READY:  # 짝의 예고가 끊겼다
				_delay()


## 지금 차례인 쪽 (몰이 · 짝)의 공격이 이미 떨어졌나.
func _landed() -> bool:
	var e := herder if step == Step.HERD else waiter if step == Step.AMBUSH else null
	return e != null and _struck(e)


## 친 뒤인가. 돌진 몸이 아직 달리는 중이면 아니다 (ChargeRun: 닿거나 끝나야 친 것).
func _struck(e: Enemy) -> bool:
	return e.charge_run == null and (e.attack.strikes != _strikes or e.attack.state == EnemyAttack.State.RECOVER)


## 이 적이 가진 쏘기 (없으면 null).
static func shot_of(e: Enemy) -> EnemyAttackData:
	if e == null or e.attack == null:
		return null
	for d: EnemyAttackData in e.attack.patterns:
		if d and d.kind == EnemyAttackData.Kind.SHOOT:
			return d
	return e.attack.data if e.attack.data and e.attack.data.kind == EnemyAttackData.Kind.SHOOT else null


## 기다리던 짝 e가 칠 공격: 쏘는 적이면 제 쏘기, 아니면 협공의 찌르기.
func ambush_for(e: Enemy) -> EnemyAttackData:
	var shot := shot_of(e)
	return shot if shot else data.ambush


## 협공 외침부터 짝의 공격까지 이 적이 묶이지 않는가 (맞기는 함 — FoePairData.steady, EnemyStatus.stun·갑옷 깨짐이 묻는다).
static func steady(e: Enemy) -> bool:
	var p := of(e.get_parent()) if e else null
	return p != null and p.data.steady and p.step != Step.REST and (e == p.herder or (e == p.waiter and not p.with_boss))  # 본편 대장의 무력화는 막지 않는다


## 순수: 짝이 될 수 있는 적장 — 정예·중장 (대장 아님), 혼자 싸울 줄 아는 쪽 (북·깃발로 돕는 정예는 아님).
## bosses: 대장도 짝이 되는 판 (적장 사냥, 필살이 없어 겹칠 큰 예고가 없다).
static func fits(d: EnemyData, bosses: bool = false) -> bool:
	return d != null and (bosses or not d.is_boss) and (d.is_elite or d.boss_feel != null) and not helper(d) and d.move_speed > 0.0


## 북·깃발로 돕기만 하는 정예 (제 손으로는 안 싸운다).
static func helper(d: EnemyData) -> bool:
	return d.aura != null and d.contact_damage <= 0


## 판이 설 때 (Main): 본편과 적장 사냥에 붙인다 (대장 바로도: 대장전 협공이 진짜 판과 같게, 12-29). 조작 안내에는 없다. 끝없는 싸움은 open이 막는다.
static func begin(m: Node) -> FoePairs:
	if m == null or m.spawner == null or m.tutorial_director != null:
		return null
	var p := attach(m.spawner)
	var rc: Object = m.get("run_config")
	var st := (rc.get("stage") if rc else null) as StageTheme
	p.calm = p.data.calm(st.id if st else &"", BossDraw.level_of(m))
	return p


## 지금 판에서 짝이 서나: 적장 사냥 in_hunt · 본편 in_story · 다른 곁 모드 (끝없는 싸움)는 아님.
func open() -> bool:
	if FoeHunt.on():
		return data.in_hunt
	return data.in_story and not side and not calm and not sim_off and sp.survival == null


func _every() -> float:
	return data.boss_every(sp.difficulty_mode) if with_boss else data.every(sp.difficulty_mode)


## 대장도 짝이 되나 (적장 사냥에서만).
func _bosses() -> bool:
	return FoeHunt.on() and data.hunt_bosses


## 대장이 살아 있어도 협공을 시작하나: 사냥은 됨 (필살이 없다), 본편은 with_boss.
func _boss_ok() -> bool:
	return data.with_boss or _bosses() or BossTurns.others(herder).is_empty() or (with_boss and FoePairBoss.may_start(self))


## 협공 공격을 그 적의 피해 배율로 (난이도·사냥 칸: StatBands가 그 적의 공격에 적어 둔 배율 — 다른 공격과 같은 길).
func _sized(src: EnemyAttackData, e: Enemy) -> EnemyAttackData:
	var own: EnemyAttackData = e.attack.patterns[0] if not e.attack.patterns.is_empty() else e.attack.data
	var k := float(own.get_meta(StatBands.BAND, 1.0)) if own else 1.0
	var key := [src, k]
	if not _made.has(key):
		var c := src.duplicate() as EnemyAttackData
		c.damage = roundi(src.damage * k)
		c.set_meta(MINE, true)
		_made[key] = c
	return _made[key]


func _both() -> bool:
	return _alive(herder) and _alive(waiter)


## e는 이미 지워진 적일 수 있어 형을 적지 않는다 (지워진 것을 Enemy 칸에 넘기면 오류).
static func _alive(e) -> bool:
	return e != null and is_instance_valid(e) and e.health != null and not e.health.is_dead() and not e.is_queued_for_deletion()


## 협공을 끊는 휘청임: 묶임 (갑옷 깨짐·기절·띄움)만. 맞을 때마다 오는 짧은 멈칫·움찔은 아니다
## (봇 48판에서 협공 10번에 깨짐 583번 — 영웅이 때리기만 해도 깨져 협공이 거의 안 나왔다, 12-24).
static func _shaken(e: Enemy) -> bool:
	return e.is_stunned()


static func _ready_for(e: Enemy) -> bool:
	return e.attack != null and e.attack.state == EnemyAttack.State.READY and not _shaken(e) and not e.is_frozen() and not SpawnEntry.rising(e)


## 짝 찾기: 짝이 서는 판 (open)에서, 짝 없는 적장 둘 (먼저 나온 차례대로). 영웅에게 가까운 쪽이 몰이.
func _find() -> void:
	if not open() or with_boss:  # 본편 대장전의 짝은 FoePairBoss가 정한다
		return
	var free: Array[Enemy] = []
	for c in sp.get_children():
		var e := c as Enemy
		if e and _alive(e) and fits(e.data, _bosses()) and not e.has_meta(EnemyDeathPose.META) and not SpawnEntry.rising(e):
			free.append(e)
	if free.size() < 2:
		return
	var other := free[1]
	for e in free:  # 되도록 다른 종류의 적끼리 (검객 + 조총 등)
		if e.data.id != free[0].data.id:
			other = e
			break
	pair(free[0], other)


## 둘을 짝으로 (시험·촬영도 부른다).
func pair(a: Enemy, b: Enemy) -> void:
	var hero := MetaRef.valid(sp.target) as Node2D
	var swap := hero != null and b.global_position.distance_squared_to(hero.global_position) < a.global_position.distance_squared_to(hero.global_position)
	if (shot_of(a) != null) != (shot_of(b) != null):  # 쏘는 적은 기다리는 쪽, 칼 든 적이 몬다 (둘 다 쏘면 가까운 쪽이 몬다)
		swap = shot_of(a) != null
	_called = false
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
	if with_boss:
		_rest(_every())  # 깨뜨린 값: 다음 옆 적장과 곧바로 다시 하지 않는다
	herder = null
	waiter = null
	step = Step.REST


## 협공이 이번엔 못 나갔다 (묶임·예고 끊김): 글도 머뭇거림도 없이 예고만 거두고, retry초 뒤 둘 다 풀려 있으면 다시 온다.
func _delay() -> void:
	_drop()
	delayed += 1
	_rest(data.retry)


## 걸어 둔 협공 예고·멈춤을 거두고 제 공격으로 되돌린다.
func _drop() -> void:
	for one in [herder, waiter]:
		if _alive(one):
			var e: Enemy = one
			_unstand(e)
			if e.attack and e.attack.state == EnemyAttack.State.WINDUP and step != Step.REST and (e.attack.data.has_meta(MINE) or (e == waiter and not with_boss)):
				e.attack.cancel()
			_restore(e, _was_herd if e == herder else _was_wait)
	_was_herd = null
	_was_wait = null


## 협공이 깨졌다 (짝 하나가 쓰러짐 — 글은 이때만, 메인 12-24 "글은 귀해야"): 예고를 거두고, 남은 쪽 who가 머뭇거린다.
func _break(who: Enemy, apart: bool = false) -> void:
	_drop()
	if _alive(who):
		who.attack.hold(data.hesitate)
		if not with_boss:
			who.set_meta(BossPilsalAnswer.STAND, true)
			_dazed = who
			_daze_left = data.hesitate
	var wave := sp.waves.index if sp.waves else -1
	if _called and wave != _text_wave:  # 글은 한 칸에 한 번만
		_text_wave = wave
		broken += 1
		FoePairLook.broke(self, MetaRef.valid(sp.target) as Node2D)
	if not apart:
		_rest(_every())


func _call(hero: Node2D) -> void:
	step = Step.CALL
	_fly = -1.0
	_was_herd = null  # 앞 협공 (다른 짝일 수 있다)의 공격을 이 짝에게 되돌리지 않게
	_was_wait = null
	left = data.call_time
	_called = true
	if not with_boss:  # 대장은 제 걸음 (STAND는 필살 답도 써서 서로 지울 수 있다)
		waiter.set_meta(BossPilsalAnswer.STAND, true)  # 기다리는 쪽은 제자리에서 겨눈다
	FoePairLook.called(self, hero)


func _rest(secs: float) -> void:
	step = Step.REST
	left = secs
	if _alive(waiter) and waiter != _dazed:
		_unstand(waiter)


func _unstand(e: Enemy) -> void:
	if not (with_boss and e == waiter):
		e.remove_meta(BossPilsalAnswer.STAND)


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


func _restore(e, was: EnemyAttackData) -> void:
	if was and _alive(e) and e.attack and e.attack.state != EnemyAttack.State.WINDUP:
		AttackSwap.restore(e.attack, was)
		if with_boss and e.attack.state == EnemyAttack.State.RECOVER:
			e.attack._skip_follow = true  # 되돌린 공격은 아직 안 쳤다: 그 이어치기부터 나가지 않게 (LandingRead와 같음)


## 처음 쓸 때 읽는다 (preload면 자료 → 그 스크립트 → … → 여기로 도는 읽기 고리: 편집기 가져오기 오류 133줄, 12-24. tools/ci/preload_cycles.py)
static var _table: FoePairData


static func table() -> FoePairData:
	if _table == null:
		_table = load(DATA_PATH)
	return _table
