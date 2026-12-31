class_name TongueLashFx
extends BossSwallowView
## 긴 혀 끌기 (39 오이당): 입안에서 나온 혀 하나가 치는 틀에 예고 띠의 끝까지 닿고, 되감기며 영웅을 낚아채 끌다가 입으로 돌아간다. 빗나가면 그냥 돌아온다.
## 혀·뻗는 때는 삼킴(BossSwallowView)과 같은 것. 거는 곳 = BossElementSet.tongues. 끌기·판정은 읽기만 한다.

const LASH := &"tongue_lash"  # StrikeLift가 이 이름으로 찾아 막 위로 올린다
const SLIM := 0.95  ## 삼킬 때보다 가늘게: 뿌리가 입보다 좁다
const BLUNT := 0.6  ## 뭉툭한 끝 (삼킬 때 퍼지는 넓이의 몫)
const LIP := 46.0  ## 뿌리가 입안 어둠에 잠긴 길이 (px)
const BOW := 44.0  ## 휜 만큼 (px): 늘 영웅이 선 띠 쪽으로
const INSIDE := Vector2(0, -22)  ## 뿌리 자리: 삼킬 때(턱 끝)보다 위, 입 줄
const LOOSE := 0.6  ## 끄는 동안은 활의 이만큼만 (나머지는 줄 물리의 출렁임)
const BACK := 0.15  ## 떨어진 뒤 입으로 다 들어가는 때 (초)
const SNATCH := 0.35  ## 끄는 시간의 이 몫 동안 띠 끝에서 영웅으로 되감긴다


## 예고 시작 (BossElementFx.windup).
static func stand(e: Enemy) -> TongueLashFx:
	if not owns(e, e.attack.data if e.attack else null) or e.get_parent() == null:
		return null
	var v := TongueLashFx.new()
	v._fit(e, e.data.attack_fx.element_set().tongues[BossElementFx.move_id(e.attack.data)])
	v._tongue.fat_k *= SLIM
	v._tongue.pad_k = BLUNT
	v._tongue.lip = LIP
	v._tongue.bow = BOW
	v._tongue.calm = 1.0
	e.set_meta(LASH, v)
	return v


## 치는 순간 (BossElementFx.burst): 혀로 당기는 기술이면 true (다른 그림은 안 그린다).
static func strike(e: Enemy, d: EnemyAttackData) -> bool:
	if not owns(e, d):
		return false
	var v := MetaRef.live(e, LASH) as TongueLashFx
	if v and v.phase == Phase.WAIT and v._serial == e.attack.windup_serial:
		v._far = lane_end(e)
		v._shoot(e, v._far)
		v._tongue.tip = v._far
		v._from_tip = v._far
		var p := MetaRef.valid(e.target) as Player
		if e.attack.last_hit and p and not p.is_dead() and not (p.cc_guard and p.cc_guard.blocks(e)):  # 다른 적이 이미 잡았으면 끌리지 않는다
			v.hero = weakref(p)
			v._gulp = maxf(d.pull_time, 0.02)
			v._tongue.stick(v._far)
			v._go(Phase.GULP)
		else:
			v._go(Phase.OUT)
	return true


static func owns(e: Enemy, d: EnemyAttackData) -> bool:
	var s := e.data.attack_fx.element_set() if e.data and e.data.attack_fx else null
	return s != null and d != null and s.tongues.has(BossElementFx.move_id(d))


## 예고 띠의 끝 (바닥).
static func lane_end(e: Enemy) -> Vector2:
	var a := e.attack
	return (a.aim_origin if a.aim_origin != Vector2.ZERO else e.global_position) + a.aim_dir * a.data.length


## 입은 띠 가운데에서 비켜나 있다: 휜 배가 띠 쪽을 향해, 혀가 영웅 옆이 아니라 영웅 위를 지나게.
func _shoot(e: Enemy, goal: Vector2) -> void:
	if _tongue.visible:  # 나온 뒤에는 휜 쪽이 안 바뀐다
		return
	_launch(goal)
	var way := goal - _tongue.mouth
	_tongue.hook = 1.0 if way.orthogonal().dot(e.global_position - _tongue.mouth) >= 0.0 else -1.0


func mouth_now(e: Enemy) -> Vector2:
	return super(e) + INSIDE * e.global_scale.abs()


func _process(delta: float) -> void:
	_t += delta
	var e := boss.get_ref() as Enemy if boss else null
	if e == null or (phase == Phase.OUT and _t > BACK) \
			or (phase == Phase.WAIT and (e.attack == null or e.attack.state != EnemyAttack.State.WINDUP or e.attack.windup_serial != _serial) and _t > 0.05):
		queue_free()
		return
	if phase == Phase.GULP:
		var p := hero.get_ref() as Player if hero else null
		if p == null or p.is_dead() or _t >= _gulp:  # 다 끌었다: 붙은 자리에서 떨어져 되감긴다
			_from_tip = _tongue.tip
			_go(Phase.OUT)
	_lash(e, delta)


## 삼킴과 다른 두 때: 치는 틀엔 영웅이 아니라 띠 끝에 닿고, 끄는 동안 혀끝은 입이 아니라 끌리는 몸에 붙어 있다.
func _lash(e: Enemy, delta: float) -> void:
	var from := e.global_position + mouth_now(e)
	if phase == Phase.WAIT:
		var left := EnemyAttackPhase.strike_left(e.attack)
		if left > SHOOT:
			return
		var goal := lane_end(e)
		_shoot(e, goal)
		var k := clampf(1.0 - left / SHOOT, 0.0, 1.0)
		_tongue.open = smoothstep(0.0, 0.35, k)
		_tongue.step(delta, from, from.lerp(goal, 1.0 - (1.0 - k) * (1.0 - k)), k)
	elif phase == Phase.GULP:
		var k := clampf(_t / _gulp, 0.0, 1.0)
		var at := (hero.get_ref() as Player).global_position + CHEST
		_tongue.open = 1.0
		_tongue.calm = LOOSE
		_tongue.step(delta, from, _far.lerp(at, smoothstep(0.0, SNATCH, k)), 1.0 - k)
	else:
		var k := clampf(_t / BACK, 0.0, 1.0)
		_tongue.calm = 1.0
		_tongue.shut = smoothstep(0.0, 0.3, k)
		_tongue.open = 1.0 - smoothstep(0.7, 1.0, k)
		_tongue.step(delta, from, _from_tip.lerp(from, smoothstep(0.0, 1.0, k)), 0.0)
