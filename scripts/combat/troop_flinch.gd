class_name TroopFlinch
extends RefCounted
## ① 끊김이 보이게: 대장·중장·정예·버퍼(북·나팔·방울·징…)가 쓰러지면 둘레 졸병이 한꺼번에 움찔한다
## (맞는 동작 + 예고 풀기 + 새 예고 못 함 + 반대로 크게 밀려남). 작은 표시가 아니라 몸짓 (헤일로 사례).
## 졸병 줄 (GruntSquads)과: 움찔한 졸병은 제 자리를 지키되 풀릴 때까지 칠 수 없는 것으로 친다. 그래서 칠 수 있는 무리가 먼저 들어온다.
## 쓰러질 때 한 번만 훑는다 (마리마다 매 틀 도는 셈 없음). 이미 움찔 중인 졸병은 건너뛴다.

const PATH := "res://data/combat/troop_morale.tres"
const UNTIL := &"flinch_until"
const HELD := &"flinch_held"  # 공격(EnemyAttack)에 거는 끝 시각: 모든 예고가 지나는 EnemyAttackPhase.begin이 본다
static var _data: TroopMoraleData = null


static func data() -> TroopMoraleData:
	if _data == null:
		_data = load(PATH) as TroopMoraleData
	return _data


## 쓰러질 때 움찔을 부르는 적인지: 대장·중장·정예·버퍼.
static func triggers(e: Enemy) -> bool:
	if e.data == null:
		return false
	return e.data.is_boss or e.data.is_elite or BossBarOwner.is_mid(e) or TroopLink.data().marks.has(e.data.id)


## 움찔을 받는 졸병인지 (위 넷이 아닌 적).
static func is_soldier(o: Enemy) -> bool:
	return o.data != null and not o.data.is_boss and not o.data.is_elite and not BossBarOwner.is_mid(o)


## Enemy._on_died가 부른다 (이미 무리에서 빠진 뒤). 가까운 순서로 wave_gap초씩 늦게 번져 파도처럼.
static func on_died(e: Enemy) -> void:
	BeatBuff.fell(e)  # 받던 힘 (북 박자)을 거두고, 부르던 무리는 주저앉는다
	ShieldMarch.fell(e)  # 앞장선 방패병이면 뒤가 흩어진다
	if not triggers(e) or not e.is_inside_tree():
		return
	var d := data()
	var now := EnemyAttack.now_sec()
	var r2 := d.flinch_radius * d.flinch_radius
	var hero := MetaRef.valid(e.target) as Node2D
	var from := hero.global_position if hero != null else e.global_position  # 영웅에게서 멀어지는 쪽으로 (기가 꺾임)
	var hit: Array = []
	for n in e.get_tree().get_nodes_in_group(Enemy.GROUP):
		var o := n as Enemy
		if o == null or o.health.is_dead() or not is_soldier(o):
			continue
		var dist := o.global_position.distance_squared_to(e.global_position)
		if dist <= r2 and now >= float(o.get_meta(UNTIL, -1.0e9)):
			hit.append([dist, o])
	hit.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for i in hit.size():
		var o: Enemy = hit[i][1]
		var wait := minf(i * d.wave_gap, d.wave_cap)
		_lock(o, now + wait + lock_of(o, d))  # 겹쳐 길어지지 않게 바로 잠근다
		GruntSquads.calm(now + wait + lock_of(o, d))  # 기가 꺾인 틈은 영웅의 보상: 조용하다고 다음 무리를 앞당기지 않는다
		if wait <= 0.0:
			_act(o, from, d, i < d.dust_max)
		else:
			TickDelay.after(o, wait, _act_later.bind(weakref(o), from, d, i < d.dust_max))  # 판 틱으로 (손으로 굴리는 시뮬에서도 돌고, 졸병과 함께 사라진다)


## 이 졸병이 못 치는 초: 졸병마다 조금씩 다르게 (한꺼번에 풀리지 않게). 적 번호에서 뽑아 싸움 수열을 밀지 않는다.
static func lock_of(o: Enemy, d: TroopMoraleData) -> float:
	var k := posmod(o._seed_id(), 13) / 12.0
	return d.flinch_lock * (1.0 - d.lock_jitter + 2.0 * d.lock_jitter * k)


static func holds_back(a: EnemyAttack) -> bool:
	return a.has_meta(HELD) and EnemyAttack.now_sec() < float(a.get_meta(HELD))


## at 때에 아직 움찔이 안 풀렸을 졸병의 공격인가 (늦게 번져 오는 움찔은 몸짓 전부터 센다). 북이 부를 무리를 고를 때 (BeatCall).
static func shaken(a: EnemyAttack, at: float) -> bool:
	return a.has_meta(UNTIL) and at < float(a.get_meta(UNTIL))


static func _lock(o: Enemy, until: float) -> void:
	o.set_meta(UNTIL, until)
	if o.attack:
		o.attack.set_meta(UNTIL, until)


## 움찔이 풀리지 않았나. 몇을 골라 시키는 길 (CommanderBeat, PushReturn)은 헛자리를 안 쓰게 미리 본다.
static func flinching(o: Enemy) -> bool:
	return o.has_meta(UNTIL) and EnemyAttack.now_sec() < float(o.get_meta(UNTIL))


## 졸병 하나를 움찔시킨다. 이미 움찔 중이면 하지 않는다 (겹쳐 길어지지 않음). 했으면 true.
static func flinch(o: Enemy, from: Vector2, now: float, d: TroopMoraleData) -> bool:
	if now < float(o.get_meta(UNTIL, -1.0e9)):
		return false
	_lock(o, now + lock_of(o, d))
	_act(o, from, d, false)
	return true


## 북이 끊겨 불린 졸병이 주저앉는다 (BeatBuff): 예고를 풀고 자리에서 무너졌다 일어선다. 밀리지 않는다. 못 치는 동안은 움찔과 같은 잠금. 앉았으면 true.
static func sit(o: Enemy, now: float, d: TroopMoraleData) -> bool:
	if d.sit_time <= 0.0 or not is_soldier(o) or o.formation != null or o.is_stunned() or flinching(o) or o.reaction == null:
		return false
	if o.attack and o.attack.state == EnemyAttack.State.WINDUP and (EnemyHits.is_armored(o) or not o.attack.can_interrupt()):
		return false  # 안 끊기는 몸과 지켜진 예고는 버리지 않는다 (EnemyHits.knock_down과 같음)
	var secs := lock_of(o, d) * d.sit_time / maxf(d.flinch_lock, 0.01)
	if not o.reaction.sit_down(secs, d.sit_depth):
		return false
	_lock(o, now + secs)
	if o.attack:
		o.attack.cancel()  # 앉은 동안은 공격 틱이 돌지 않는다 (hold를 걸면 일어선 뒤에 또 기다린다)
		o.attack.set_meta(HELD, now + secs)
	if o.brain:
		GruntSquads.not_ready(o.brain.id, secs)
	o._stop_charge()
	o._boost_left = 0.0
	GruntSquads.calm(now + secs)  # 끊은 보상: 조용하다고 다음 무리를 앞당기지 않는다
	o.queue_redraw()
	return true


static func _act_later(ref: WeakRef, from: Vector2, d: TroopMoraleData, dust: bool) -> void:
	var o := ref.get_ref() as Enemy
	if o != null and is_instance_valid(o) and not o.health.is_dead():
		_act(o, from, d, dust)


## 몸짓: 뒤로 휘청이며 한 걸음 (깊은 맞는 동작 + 몸 기울기 + 크게 밀림 + 발 먼지).
static func _act(o: Enemy, from: Vector2, d: TroopMoraleData, dust: bool) -> void:
	var away := (o.global_position - from).normalized()
	if away == Vector2.ZERO:
		away = Vector2.DOWN
	if o.attack and o.formation == null:  # 대형 줄은 제 박자(북·줄 순서)가 쏘는 때를 정한다: 예고를 건드리지 않고 몸짓만
		o.attack.cancel()
		o.attack.hold(lock_of(o, d))
		o.attack.set_meta(HELD, EnemyAttack.now_sec() + lock_of(o, d))
	if o.reaction:
		o.reaction.anim_left = maxf(o.reaction.anim_left, d.flinch_anim)
		if o.formation == null:  # 줄을 선 졸병은 멈춰 서지 않는다 (줄 박자가 걷고 쏘는 때를 정함)
			o.reaction.add_stagger(d.flinch_anim)
		o.reaction.jolt(away, d.flinch_deep)
	o.apply_knockback(away * d.flinch_push)
	if dust:
		_dust(o, away, d)
	o.queue_redraw()


static var _dust_vfx: SkillVfxData = null


static func _dust(o: Enemy, away: Vector2, d: TroopMoraleData) -> void:
	if _dust_vfx == null:
		_dust_vfx = load(d.dust_path) as SkillVfxData
	Feedback.vfx_burst(_dust_vfx, o.global_position, -away)
