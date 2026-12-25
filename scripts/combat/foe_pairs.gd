class_name FoePairs
extends Node
## 적장의 협공 (사용자 12-24, 본편과 적장 사냥): 함께 있는 적장 (정예·중장) 둘이 짝이 되어 '몰고 기다렸다 치기'를 한다.
## 차례: 쉼 → 외침 (몰이, 짝은 제자리에 멈춤) → 몰이의 넓은 쓸기 (내달아 자리를 뺏음) → 떨어진 순간 짝의 다른 공격 (제자리 찌르기, 쏘는 적이면 쏘기) → 쉼.
## 깨짐: 짝 하나가 쓰러지면 짝이 풀리고, 협공 중에 하나가 휘청이면 그 협공이 끊긴다 — 둘 다 "협공이 깨졌다" + 남은 쪽이 머뭇거린다.
## 종류 (12-25): 앞뒤 가위·방패와 활·번갈아 돌진은 FoePairData.moves, 자리와 차례는 FoePairMoves — 두 적의 종류로 고르고 잇달아 같은 것을 안 한다.
## 생성기의 자식 노드 하나가 한 번에 한 짝만 돌린다. 보이기는 FoePairLook (시뮬에서는 안 그림). 수치는 FoePairData.

## HERD = 먼저 치는 쪽의 예고, AMBUSH = 뒤에 치는 쪽의 예고. PLACE (자리로 뜀)·GAP (두 돌진 사이)은 FoePairMoves만, TURN (내린 자리 보기·다가서기)·THIRD (지옥의 세 번째)은 FoePairLadder만.
enum Step { REST, CALL, HERD, AMBUSH, PLACE, GAP, TURN, THIRD }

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
var calm := false  # 첫 전장의 보통 (FoePairData.calm): 한 판에 calm_times번, 가장 쉬운 것만
static var sim_off := false  # 봇 전후 재기용 (HH_AP_NO_PAIR): 협공 끔
var left := 0.0
var broken := 0  # 이번 협공에서 깨졌다고 알린 수 (시험·촬영이 읽는다)
var done := 0
var kinds := {}  # 차례 번호 → 끝난 수 (재기용)
var delayed := 0  # 묶임·예고 끊김으로 조용히 미뤄진 수
var waited := 0.0  # 다른 예고가 끝나기를 기다린 초 (FoePairHerd.clear_to_call)
var calls := {}  # 차례 번호 → 외친 수 (재기용)
var _was_herd: EnemyAttackData
var _was_wait: EnemyAttackData
var _strikes := 0
## 이 짝이 한 번이라도 외쳤나 (외친 적 없는 짝이 쓰러진 것은 깨진 협공이 아니다 — 글은 귀하게).
var _called := false
var _text_wave := -99  # 깨짐 글을 띄운 칸 (물결 차례)
var dazed: Array = []  # 깨진 뒤 머뭇거리는 적 (FoePairLadder.daze)
var beat := 0  # 박자 (1 첫 공격 · 2 다시 겨눔 · 3 지옥의 세 번째) · 세 번째에 때린 수·그때 체력
var cuts := 0; var shove_px := 0.0; var stumble := 0  # 다시 겨누는 동안 방패가 밀린 거리 (FoePairLadder.shoved) · 첫 겨눔의 휘청임을 넘긴 차례 (stumbled)
var cut_hp := 0
var open_side := Vector2.ZERO  # 지옥의 졸병 줄이 비워 둔 쪽 (없으면 0)
var made := {}  # 협공 공격의 사본들 (배율·한 발 쏘기)
## 이번 협공의 종류 (null = 몰고 기다렸다 치기) · 지난 차례 번호 · 시험·촬영용으로 하나만 (-1 = 모두) · 앞뒤 축 · 겨눈 자리나 방패가 선 자리.
var move: FoePairMoveData
var last := -1
var pick_wave := -99  # 지난 외침의 물결 (새 물결의 첫 협공은 덜 나온 종류로)
var only := -1
var axis := Vector2.UP
var spot := Vector2.ZERO
var daze_left := 0.0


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


func _physics_process(delta: float) -> void:
	tick(delta)


func tick(delta: float) -> void:
	if sp == null or not is_instance_valid(sp):
		return
	FoePairLadder.daze_tick(self, delta)  # 깨진 뒤 머뭇거림이 끝나면 다시 걷는다
	if not _both():
		_lost()
		_find()
		return
	var hero := MetaRef.valid(sp.target) as Node2D
	if hero == null:
		return
	if step != Step.REST and (_shaken(herder) or _shaken(waiter)) and not FoePairLadder.stumbled(self):  # 협공 중에 하나가 묶임: 조용히 미뤄지고 풀린 뒤 다시 온다
		if move and step in [Step.AMBUSH, Step.TURN, Step.THIRD] and FoePairMoves.open_to_stun(self, herder) and _shaken(herder):
			break_by_hero()
		else:
			delay()
		return
	left -= delta
	if step != Step.REST:  # 외침부터 짝의 공격까지 다른 적은 새 공격을 시작하지 않는다 (큰 예고는 한 번에 하나, 차례로 — 진짜 싸움 촬영에서 협공이 다른 예고에 묻혔다)
		FoePairHush.tick(self)
	if step == Step.REST:
		FoePairHerd.get_ready(self, hero)
		if left <= 0.0 and not FoePairLadder.spent(self) and _boss_ok() and _ready_for(herder) and _ready_for(waiter) and herder.global_position.distance_to(hero.global_position) <= data.start_range \
				and FightSense.on_screen(sp, herder.global_position) != 0 and FightSense.on_screen(sp, waiter.global_position) != 0 \
				and FoePairHerd.clear_to_call(self, delta):  # 둘 다 화면 안일 때만 (외침이 보이게), 다른 적장의 예고가 끝난 뒤
			_choose()
			_call(hero)
	elif move:
		FoePairMoves.tick(self, hero, delta)
	else:
		FoePairHerd.tick(self, hero)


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
	return p != null and p.data.steady and p.step != Step.REST and (e == p.herder or e == p.waiter) and not FoePairMoves.open_to_stun(p, e)


## 순수: 짝이 될 수 있는 적장 — 정예·중장 (대장 아님), 혼자 싸울 줄 아는 쪽 (북·깃발로 돕는 정예는 아님).
## bosses: 대장도 짝이 되는 판 (적장 사냥, 필살이 없어 겹칠 큰 예고가 없다).
static func fits(d: EnemyData, bosses: bool = false) -> bool:
	return d != null and (bosses or not d.is_boss) and (d.is_elite or d.boss_feel != null) and not helper(d) and d.move_speed > 0.0


## 북·깃발로 돕기만 하는 정예 (제 손으로는 안 싸운다).
static func helper(d: EnemyData) -> bool:
	return d.aura != null and d.contact_damage <= 0


## 판이 설 때 (Main): 본편과 적장 사냥에 붙인다. 조작 안내·대장 바로에는 없다. 끝없는 싸움은 open이 막는다.
static func begin(m: Node) -> FoePairs:
	if m == null or m.spawner == null or m.tutorial_director != null or BossRush.on():
		return null
	var p := attach(m.spawner)
	var rc: Object = m.get("run_config")
	var st := (rc.get("stage") if rc else null) as StageTheme
	p.calm = p.data.calm(st.id if st else &"", BossDraw.level_of(m))
	return p


## 지금 판에서 짝이 서나: 적장 사냥 in_hunt · 본편 in_story · 다른 곁 모드 (끝없는 싸움)는 아님.
func open() -> bool:
	if FoeHunt.on():
		return data.in_hunt and not FoePairSync.on()
	return data.in_story and not side and not FoePairLadder.spent(self) and not sim_off and not FoePairSync.on() and sp.survival == null


## 대장도 짝이 되나 (적장 사냥에서만).
func _bosses() -> bool:
	return FoeHunt.on() and data.hunt_bosses


## 대장이 살아 있어도 협공을 시작하나: 사냥은 됨 (필살이 없다), 본편은 with_boss.
func _boss_ok() -> bool:
	return data.with_boss or _bosses() or BossTurns.others(herder).is_empty()


## 다음 협공의 종류를 고른다 (FoePairMoves.pick). 방패·쏘는 쪽에 맞춰 몰이와 짝을 바꾸기도 한다.
func _choose() -> void:
	var c := FoePairMoves.pick(self)
	move = c[0]
	last = c[2]
	if c[1]:
		var was := herder
		herder = waiter
		waiter = was


func call_text() -> String:
	return move.call_text if move else data.call_text


## e의 협공 공격이 떨어졌나.
func struck(e: Enemy) -> bool:
	return e.attack.strikes != _strikes or e.attack.state == EnemyAttack.State.RECOVER


## FoePairMoves의 차례: 먼저 치는 쪽 예고 → 되돌리기 → 뒤에 치는 쪽 예고 → 끝.
func start_first(d: EnemyAttackData, hero: Node2D) -> bool:
	_was_herd = herder.attack.data
	if not _start(herder, d, hero):
		return false
	_strikes = herder.attack.strikes
	step = Step.HERD
	return true


func restore_first() -> void:
	_restore(herder, _was_herd)
	_was_herd = null


## put_back: 끝나면 원래 공격으로 되돌리나 (제 쏘기는 제 공격 차례 그대로라 되돌릴 것 없음).
func start_second(d: EnemyAttackData, hero: Node2D, at: Vector2 = Vector2.INF, put_back: bool = true) -> bool:
	_was_wait = waiter.attack.data if put_back else null
	if not _start(waiter, d, hero, at):
		return false
	_strikes = waiter.attack.strikes
	step = Step.AMBUSH
	return true


func restore_second() -> void:
	_restore(waiter, _was_wait)
	_was_wait = null


func finish() -> void:
	restore_second()
	done += 1
	kinds[last] = int(kinds.get(last, 0)) + 1
	rest(data.every)


## 영웅이 끊었다 (방패를 휘청이게 함, 보통은 돌아가도): 쏘던 쪽이 머뭇거린다.
func break_by_hero() -> void:
	_break(waiter)


## 협공 공격을 그 적의 피해 배율로 (난이도·사냥 칸: StatBands가 그 적의 공격에 적어 둔 배율 — 다른 공격과 같은 길).
func sized(src: EnemyAttackData, e: Enemy) -> EnemyAttackData:
	var own: EnemyAttackData = e.attack.patterns[0] if not e.attack.patterns.is_empty() else e.attack.data
	var k := float(own.get_meta(StatBands.BAND, 1.0)) if own else 1.0
	var key := [src, k]
	if not made.has(key):
		var c := src.duplicate() as EnemyAttackData
		c.damage = roundi(src.damage * k)
		c.set_meta(MINE, true)
		made[key] = c
	return made[key]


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
	if not open():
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
	rest(data.first_wait)


## 짝 하나가 쓰러졌다: 남은 쪽이 있으면 깨졌다고 알리고 머뭇거린다.
func _lost() -> void:
	if herder == null and waiter == null:
		return
	var alone: Enemy = herder if _alive(herder) else waiter if _alive(waiter) else null
	if alone:
		_break(alone, true)
	FoePairLadder.release(self)
	herder = null
	waiter = null
	step = Step.REST


## 협공이 이번엔 못 나갔다 (묶임·예고 끊김): 글도 머뭇거림도 없이 예고만 거두고, retry초 뒤 둘 다 풀려 있으면 다시 온다.
func delay() -> void:
	_drop()
	delayed += 1
	rest(data.retry)


## 걸어 둔 협공 예고·멈춤을 거두고 제 공격으로 되돌린다.
func _drop() -> void:
	for one in [herder, waiter]:
		if _alive(one):
			var e: Enemy = one
			FoePairMoves.clear(e)
			if e.attack and e.attack.state == EnemyAttack.State.WINDUP and step != Step.REST and (e.attack.data.has_meta(MINE) or e == waiter):
				e.attack.cancel()
			_restore(e, _was_herd if e == herder else _was_wait)
	_was_herd = null
	_was_wait = null


## 협공이 깨졌다 (짝 하나가 쓰러짐 — 글은 이때만, 메인 12-24 "글은 귀해야"): 예고를 거두고, 남은 쪽 who가 머뭇거린다.
func _break(who: Enemy, apart: bool = false) -> void:
	_drop()
	FoePairLadder.daze(self, who)
	var wave := sp.waves.index if sp.waves else -1
	if _called and wave != _text_wave:  # 글은 한 칸에 한 번만
		_text_wave = wave
		broken += 1
		FoePairLook.broke(self, MetaRef.valid(sp.target) as Node2D)
	if not apart:
		rest(data.every)


func _call(hero: Node2D) -> void:
	step = Step.CALL
	left = data.call_time
	_called = true
	calls[last] = int(calls.get(last, 0)) + 1
	for e: Enemy in [herder, waiter]: e.attack.hold(0.2)  # 외친 그 틱에 제 공격을 시작해 협공이 미뤄지던 것 (12-25 촬영)
	waiter.set_meta(BossPilsalAnswer.STAND, true)  # 기다리는 쪽은 제자리에서 겨눈다
	if move:
		FoePairMoves.begin(self, hero)
	FoePairLook.called(self, hero)


func rest(secs: float) -> void:
	FoePairLadder.release(self)
	step = Step.REST
	left = secs
	move = null
	_was_herd = null
	_was_wait = null
	for one in [herder, waiter]:
		if _alive(one) and not dazed.has(one):
			FoePairMoves.clear(one)


## 협공 공격 d를 지금 예고부터 시작한다 (GroupCharge와 같은 길). at = 영웅 대신 겨눌 자리. 못 하면 원래 공격으로 되돌리고 false.
func _start(e: Enemy, d: EnemyAttackData, hero: Node2D, at: Vector2 = Vector2.INF) -> bool:
	var a := e.attack
	var was := a.data
	if a.state != EnemyAttack.State.READY or not AttackSwap.pair(a, d):
		return false
	a.hold_left = 0.0
	a._cooldown = 0.0
	if a.begin_windup(e.global_position, hero):
		if at != Vector2.INF:
			a.target_point = at
			a.aim_dir = e.global_position.direction_to(at)
			a._was_inside = a.contains(hero.global_position)
		EnemyActions.on_windup(e)
		return true
	AttackSwap.restore(a, was)
	return false


static func _restore(e, was: EnemyAttackData) -> void:
	if was and _alive(e) and e.attack and e.attack.state != EnemyAttack.State.WINDUP:
		e.attack._skip_follow = e.attack.state == EnemyAttack.State.RECOVER  # 되돌린 공격의 이어치기가 첫 타 없이 나오지 않게
		AttackSwap.restore(e.attack, was)


## 처음 쓸 때 읽는다 (preload면 자료 → 그 스크립트 → … → 여기로 도는 읽기 고리: 편집기 가져오기 오류 133줄, 12-24. tools/ci/preload_cycles.py)
static var _table: FoePairData


static func table() -> FoePairData:
	if _table == null:
		_table = load(DATA_PATH)
	return _table
