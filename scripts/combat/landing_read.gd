class_name LandingRead
extends Node
## 내린 자리 이어 노리기 (메인 12-25: 어려움은 숫자가 아니라 똑똑함으로): 한 적장의 근접 공격을 내닫기로 피하면 다른 적장 하나가 내린 자리를 이어서 노린다.
## 차례: 피함 → 내림 → 노려봄 (제자리에서 몸을 낮추고 영웅을 본다) → 온전한 예고 (그 순간 영웅 자리에 못 박힘) → 침 → 빈틈.
## 정답: 노려보면 한 걸음 더 걷거나 되돌아 내닫는다. 빗나가면 노린 적장이 open_time초 빈틈을 보인다.
## 지키는 것: 걸어서 나갈 여유가 있는 공격만 (내닫기 칸이 비어도 됨), 한 번에 하나·이어서 셋 없음, 묶기·끌기·쏘기·뛰기는 안 씀, 글자·새 도형 없음.
## 협공 (FoePairs)이 먼저: 협공 중이면 시작하지 않고, 노려보던 것도 접는다 (이미 뜬 예고는 끝까지). 대장의 공격과 대장은 끼지 않는다.
## 생성기의 자식 노드 하나. 난수 없음. 수치는 LandingReadData.

enum Step { IDLE, WATCH, LOOK, TELL, AFTER }

const NODE_NAME := "LandingRead"
const PATH := "res://data/combat/landing_read.tres"
const MINE := &"landing_read_attack"
const FAR := 9999.0

static var _table: LandingReadData
static var sim_off := false  # 봇 전후 재기용 (HH_AP_NO_LAND)

var data: LandingReadData = table()
var sp: EnemySpawner
var step := Step.IDLE
var left := 0.0
var rest := 0.0
var author: Enemy
var reader: Enemy
## 셈 (시험·재기): 피함을 봄 · 노려봄 · 예고 · 맞힘 · 접음. 못 고른 까닭 = 혼자 · 다 바쁨 · 안 닿음 (또는 걸어 나갈 여유 없음).
var counts := {"seen": 0, "look": 0, "tell": 0, "hit": 0, "drop": 0, "alone": 0, "busy": 0, "far": 0}  # l_* = 노려보다 접은 까닭 (LandingReadWhy)
var _plan: EnemyAttackData
var _was: EnemyAttackData
var _strikes := 0
var _age := 0.0  # 피한 뒤 지난 초
var _hero: Player


static func table() -> LandingReadData:
	if _table == null:
		_table = load(PATH)  # 처음 쓸 때 (preload 고리 피하기, FoePairs와 같음)
	return _table


static func of(spawner: Node) -> LandingRead:
	return spawner.get_node_or_null(NODE_NAME) as LandingRead if spawner else null


static func attach(spawner: EnemySpawner) -> LandingRead:
	var n := spawner.get_node_or_null(NODE_NAME) as LandingRead
	if n == null:
		n = LandingRead.new()
		n.name = NODE_NAME
		n.sp = spawner
		spawner.add_child(n)
	return n


## 판이 설 때 (Main). 조작 안내와 대장 바로에는 없다.
static func begin(m: Node) -> LandingRead:
	if m == null or m.spawner == null or m.tutorial_director != null or BossRush.on():
		return null
	return attach(m.spawner)


func _physics_process(delta: float) -> void:
	tick(delta)


func tick(delta: float) -> void:
	_listen()
	rest = maxf(rest - delta, 0.0)
	if step == Step.IDLE:
		return
	if _hero == null or _hero.is_dead() or (_pairs_busy() and step < Step.TELL):  # 이미 뜬 예고는 끝까지 친다 (떴다 사라지면 못 읽음)
		drop("pair" if _pairs_busy() else "")
		return
	left -= delta
	_age += delta
	match step:
		Step.WATCH:
			_hush()  # 찾는 동안 새 공격은 없다 (이미 뜬 예고는 그대로 치고, 그러면 그것이 둘째다)
			var why := LandingReadAuthor.taken(self, _age)
			if why != "":
				drop("w_" + why)
			elif not _hero.is_dashing():
				_pick()
			elif left <= -data.pick_wait:
				drop()
		Step.LOOK:
			_look()
		Step.TELL:
			_tell()
		Step.AFTER:
			if left > 0.0:
				_hush()
			elif not _alive(reader) or reader.attack.state != EnemyAttack.State.RECOVER:  # 빈틈이 끝난 뒤 되돌린다 (친 자세 그대로)
				_restore()
				_end(false)


## 영웅의 피함 신호를 듣는다 (영웅이 바뀌면 다시).
func _listen() -> void:
	var p := MetaRef.valid(sp.target) as Player
	if p == _hero:
		return
	if _hero != null and is_instance_valid(_hero) and _hero.evaded.is_connected(_on_evaded):
		_hero.evaded.disconnect(_on_evaded)
	_hero = p
	if p:
		p.evaded.connect(_on_evaded)


func _on_evaded() -> void:
	if step != Step.IDLE or rest > 0.0 or sim_off or _hero.last_evade_ranged or _pairs_busy():
		return
	author = _dodged()
	if author == null or not on_for(author):
		return
	counts["seen"] += 1
	step = Step.WATCH
	left = 0.0
	_age = 0.0


func on_for(e: Enemy) -> bool:
	var m := e.difficulty_mode
	return m >= 0 and m < data.on_by_mode.size() and data.on_by_mode[m] != 0


## 방금 내닫기로 벗어난 예고의 주인 (대장 아닌 적장의 근접 공격).
func _dodged() -> Enemy:
	var from := _hero.dash_start_position()
	for c in sp.get_children():
		var e := c as Enemy
		if e and _alive(e) and CommanderSpacing.yields(e) and e.attack and (e.attack.state == EnemyAttack.State.WINDUP or ChargeRun.just_evaded(e, from) or _hero.late.gave(e)) \
				and not e.attack.is_shoot() and not e.attack.is_chain_hit() \
				and (e.attack._evaded or _hero.late.gave(e) or e.charge_run != null or (e.attack.windup_left() <= 0.0 and e.attack.contains(from))):  # 이어 친 타를 피한 것은 안 센다 (셋이 됨)
			return e
	return null


## 내린 순간: 가까운 적장부터 쓸 공격이 있나 본다. 없으면 이번은 없다.
func _pick() -> void:
	var at := _hero.global_position
	var best := INF
	for c in sp.get_children():
		var e := c as Enemy
		if e == null or not can_read(e) or e.has_meta(BossPilsalAnswer.STAND) or e.attack.hold_left > 0.1:  # 머뭇거리는 적장 (협공이 깨진 뒤의 틈)은 안 고른다
			continue
		var d := e.global_position.distance_to(at)
		if d >= best:
			continue
		var a := attack_for(e, at)
		if a:
			best = d
			reader = e
			_plan = a
	if reader == null:  # 적장이 채비하거나 다가오는 틈: pick_wait까지 다시 본다
		var why := LandingReadWhy.none(self)
		if why == "alone" or left <= -data.pick_wait:  # 다른 적장이 없으면 바로 접는다 (주인이 다시 친다)
			LandingReadWhy.add(self, why)
			drop()
		return
	counts["look"] += 1
	step = Step.LOOK
	left = data.look_time
	reader.set_meta(BossPilsalAnswer.STAND, true)
	reader.attack.hold(0.1)  # 이 틱 안에 제 공격을 시작하지 않게 (다음 틱부터는 _look이)
	var now := FightSense.now()  # 몸을 낮춤: 적장 행동의 티와 같은 길 (CommanderMoves.tell_squash)
	reader.set_meta(CommanderMoves.TELL_FROM, now)
	reader.set_meta(CommanderMoves.TELL_UNTIL, now + data.look_time)


## 이어 노릴 수 있는 적장인가 (맞아서 짧게 멈칫한 것은 괜찮다 — 예고는 풀린 뒤에): 피한 공격의 주인도 대장도 아니고, 지금 칠 채비가 되어 있고, 화면에 보인다.
func can_read(e: Enemy) -> bool:
	return e != author and _alive(e) and CommanderSpacing.yields(e) and not FoePairs.helper(e.data) and e.formation == null and on_for(e) \
		and e.attack != null and e.attack.state == EnemyAttack.State.READY and not e.attack.is_chaining() and not e.is_stunned() \
		and not e.is_charging() and not SpawnEntry.rising(e) and not EnemyClones.is_decoy(e) and not BossEscort.waiting(e) \
		and FightSense.on_screen(sp, e.global_position) != 0


## e의 제 공격 가운데 at을 노려 쓸 것 (닿고, 걸어서 나갈 여유가 있는 첫 공격). 없으면 null.
func attack_for(e: Enemy, at: Vector2) -> EnemyAttackData:
	var list: Array = e.attack.patterns if not e.attack.patterns.is_empty() else [e.attack.data]
	var dist := e.global_position.distance_to(at)
	for d: EnemyAttackData in list:
		if fits(d) and reaches(e, d, at) and dist >= d.min_range and spare(e, d, at) >= data.spare \
				and not (d.kind == EnemyAttackData.Kind.CHARGE and CommanderTurn.rush_busy(e, FightSense.now())):
			return d
	return null


## 순수: 이어 노리기에 쓰는 꼴인가. 묶기·끌기·밀기, 쏘기, 뛰기, 둘레 표시, 부르기, 차례를 따로 기다리는 큰 수는 아님.
static func fits(d: EnemyAttackData) -> bool:
	return d != null and d.damage > 0 and d.kind != EnemyAttackData.Kind.SHOOT and d.kind != EnemyAttackData.Kind.PULL \
		and d.pull_distance <= 0.0 and d.push_distance <= 0.0 and d.root_time <= 0.0 and d.wall_slam_root <= 0.0 and d.hit_slow >= 1.0 \
		and d.debuff == null and d.marks == null and d.patch == null and d.path_walls == null and d.spawn_on_strike == null \
		and not d.leap and not d.land_behind and d.reuse_after <= 0.0 and not d.has_meta(FoePairs.MINE)


## at에 선 영웅에게 닿는가 (줄 꼴은 줄 길이까지, 나머지는 제 시작 거리까지).
func reaches(e: Enemy, d: EnemyAttackData, at: Vector2) -> bool:
	var line := d.kind == EnemyAttackData.Kind.THRUST or d.kind == EnemyAttackData.Kind.CHARGE
	if e.global_position.distance_to(at) > (maxf(d.trigger_range, d.length) if line else d.trigger_range):
		return false
	var a := EnemyAttack.new(d)
	_nail(a, e.global_position, at)
	return a.contains(at) and (not line or a.contains(at + a.aim_dir * data.reach_spare))  # 줄 끝에 발끝만 걸리는 자리는 안 노린다


## 반응하고 걸어 나가고도 남는 초 (못 나가면 아주 작은 수). 영웅은 at에 서 있다.
func spare(e: Enemy, d: EnemyAttackData, at: Vector2) -> float:
	var a := EnemyAttack.new(d)
	_nail(a, e.global_position, at)
	var px := walk_out(a, at, sp)
	if _hero.cc_guard.rooted() or _hero.cc_guard.pulling() or _hero.hinder.walk_blocked():
		return -FAR
	var speed := _hero.move_speed * minf(data.walk_k, PlayerMove.slow_factor(_hero))
	return TellShowData.get_default().windup_for(d, e.attack.tell_level) - data.react - px / maxf(speed, 1.0)


## 겨눈 도형에서 걸어 나가는 가장 짧은 거리 (px, 16방향, 전장 안으로만). 길이 없으면 FAR.
static func walk_out(a: EnemyAttack, at: Vector2, spawner: EnemySpawner) -> float:
	var best := FAR
	for i in 16:
		var dir := Vector2.from_angle(TAU * i / 16.0)
		var px := 0.0
		while px < minf(best, 400.0):
			var to := at + dir * px
			if spawner and (spawner.bounded(to).distance_to(to) > 2.0 or (px > 0.0 and _rock(spawner, to))):
				break
			if not a.contains(to):
				best = px
				break
			px += 8.0
	return best


## 막는 소품에 걸리나 (4 = 소품에 붙어 선 영웅이 옆으로 도는 길은 연다).
static func _rock(spawner: EnemySpawner, to: Vector2) -> bool:
	var o := spawner.pockets.obstacles if spawner.pockets else null
	return o != null and is_instance_valid(o) and o.blocks(to, Enemy.ai_data().pocket_hero_r - 4.0)


## 자리를 at에 못 박는다 (앞질러 겨누기·걸어 들어가기 없이).
static func _nail(a: EnemyAttack, from: Vector2, at: Vector2) -> void:
	a.walkup_px = 0.0
	a.aim_origin = from
	a.target_point = at
	a.aim_dir = from.direction_to(at) if from.distance_squared_to(at) > 1.0 else Vector2.DOWN


func _look() -> void:
	var why := LandingReadWhy.lost(reader) if not _alive(reader) or not can_read(reader) else "l_held" if reader.attack.hold_left > 0.1 else LandingReadAuthor.taken(self, _age)
	if why != "":  # 0.1 = 아래 제 멈춤, 더 길면 남의 것 (협공이 깨진 틈·단계 외침)
		drop(why)
		return
	_hush()
	reader.attack.hold(0.1)
	if left > 0.0:
		return
	if _hero.is_dashing() or _telling() or reader.is_frozen() or BossHush.holds(reader):  # 앞 예고가 끝난 뒤, 내닫는 중도 맞아 멈칫한 중도 아닐 때만 시작
		if left <= -data.wait_max:
			drop("l_wait")
		return
	var at := _hero.global_position
	if not reaches(reader, _plan, at) or spare(reader, _plan, at) < data.spare:
		drop("l_walk" if reaches(reader, _plan, at) else "l_reach")
		return
	_start(at)


func _start(at: Vector2) -> void:
	var a := reader.attack
	_was = a.data
	var d := once(_plan)
	if not AttackSwap.pair(a, d):
		_was = null
		drop()
		return
	a.hold_left = 0.0
	a._cooldown = 0.0
	if not a.begin_windup(reader.global_position, _hero):
		drop()
		return
	_nail(a, reader.global_position, at)
	a._was_inside = a.contains(at)
	a.set_meta(TellShowData.RINGED, d)  # 바닥 예고를 처음부터 끝까지 보인다 (어려움·지옥의 늦은 예고를 안 씀)
	EnemyActions.on_windup(reader)
	_strikes = a.strikes
	reader.remove_meta(BossPilsalAnswer.STAND)
	counts["tell"] += 1
	LandingReadAuthor.rest_all(self)
	step = Step.TELL


## 이번 한 번만 쓰는 사본: 이어치기·따라 겨눔 없음, 빗나가면 긴 빈틈.
func once(src: EnemyAttackData) -> EnemyAttackData:
	var d := src.duplicate() as EnemyAttackData
	d.follow_up = null
	d.follow_if_evaded = false
	d.chain_repeat = false
	d.track = null
	d.draw_name = ""
	d.miss_recovery = maxf(maxf(src.recovery, src.miss_recovery), data.open_time)
	d.set_meta(MINE, true)
	d.remove_meta(CommanderKit.BIG)  # 졸병이 함께 치지 않게 (CommanderBeat.join): 걸어 나갈 길은 이 공격 하나로 셈했다
	return d


func _tell() -> void:
	if not _alive(reader):
		_end()
		return
	_hush()
	var a := reader.attack
	if a.strikes != _strikes:
		counts["hit"] += int(a.last_hit)
		rest = data.every
		step = Step.AFTER
		left = data.hush_after if a.last_hit else data.hush_missed
	elif a.state != EnemyAttack.State.WINDUP and not (a.state == EnemyAttack.State.RECOVER and reader.charge_run != null):  # 달리는 돌진은 아직 (ChargeRun). 끊겼다 (기절 등)
		drop()


## 다른 적장은 새 공격을 미룬다 (이어서 셋이 없게). 대장은 그대로.
func _hush() -> void:
	if _pairs_busy():  # 협공이 시작했으면 그 차례를 막지 않는다
		return
	for c in sp.get_children():
		var o := c as Enemy
		if o and o != reader and _alive(o) and o.attack and CommanderSpacing.yields(o):
			o.attack.hold(0.1)


## 다른 적장·대장의 예고가 떠 있거나 달리는 중인가.
func _telling() -> bool:
	for c in sp.get_children():
		var o := c as Enemy
		if o and o != reader and _alive(o) and CommanderSpacing.spaces(o) and o.attack \
				and (o.attack.state == EnemyAttack.State.WINDUP or o.is_charging()):
			return true
	return false


func _pairs_busy() -> bool:
	var p := FoePairs.of(sp)
	return p != null and p.step != FoePairs.Step.REST


## 협공이 e를 세워 두었나 (기다리는 짝, 깨진 뒤의 머뭇거림).
func _pair_stands(e: Enemy) -> bool:
	var p := FoePairs.of(sp)
	return p != null and (p._dazed == e or (p.step != FoePairs.Step.REST and p.waiter == e))


func _restore() -> void:
	if _was and _alive(reader) and reader.attack.data.has_meta(MINE):
		reader.attack._skip_follow = reader.attack.state == EnemyAttack.State.RECOVER
		AttackSwap.restore(reader.attack, _was)
	_was = null


## 접는다: 떠 있던 제 예고는 거두고 원래 공격으로.
func drop(why: String = "") -> void:
	if why != "":
		LandingReadWhy.add(self, why)
	if step != Step.IDLE:
		counts["drop"] += 1
	if step == Step.WATCH or step == Step.LOOK:
		LandingReadAuthor.release(author, why.ends_with("struck") or why == "pair")
	if _alive(reader):
		if reader.attack.state == EnemyAttack.State.WINDUP and reader.attack.data.has_meta(MINE):
			reader.attack.cancel()
		_restore()
	_end(step == Step.TELL)


func _end(used: bool = true) -> void:
	if is_instance_valid(reader) and not _pair_stands(reader):
		reader.remove_meta(BossPilsalAnswer.STAND)
	if used:
		rest = data.every
	author = null
	reader = null
	_plan = null
	_was = null
	step = Step.IDLE


static func _alive(e) -> bool:
	return e != null and is_instance_valid(e) and e.health != null and not e.health.is_dead() and not e.is_queued_for_deletion()
