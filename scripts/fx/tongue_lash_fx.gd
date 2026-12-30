class_name TongueLashFx
extends BossSwallowView
## 긴 혀 끌기 (39 오이당): 입에서 나온 혀 하나가 띠를 따라 뻗어 영웅에 붙고, 끄는 동안 이어져 있다가 되감긴다. 빗나가면 띠 끝까지 뻗었다 돌아온다.
## 혀·입 자리·뻗는 때는 삼킴(BossSwallowView)과 같은 것. 거는 곳 = BossElementSet.tongues. 끌기·판정은 읽기만 한다.

const LASH := &"tongue_lash"


## 예고 시작 (BossElementFx.windup).
static func stand(e: Enemy) -> TongueLashFx:
	if not owns(e, e.attack.data if e.attack else null) or e.get_parent() == null:
		return null
	var v := TongueLashFx.new()
	v._fit(e, e.data.attack_fx.element_set().tongues[BossElementFx.move_id(e.attack.data)])
	e.set_meta(LASH, v)
	return v


## 치는 순간 (BossElementFx.burst): 혀로 당기는 기술이면 true (다른 그림은 안 그린다).
static func strike(e: Enemy, d: EnemyAttackData) -> bool:
	if not owns(e, d):
		return false
	var v := MetaRef.live(e, LASH) as TongueLashFx
	if v and v.phase == Phase.WAIT and v._serial == e.attack.windup_serial:
		var p := MetaRef.valid(e.target) as Player
		if e.attack.last_hit and p and not p.is_dead():
			v.gulp(p, d.pull_time)
		else:
			v.miss(e.global_position + e.attack.aim_dir * d.length + CHEST)
	return true


static func owns(e: Enemy, d: EnemyAttackData) -> bool:
	var s := e.data.attack_fx.element_set() if e.data and e.data.attack_fx else null
	return s != null and d != null and s.tongues.has(BossElementFx.move_id(d))


func _process(delta: float) -> void:
	_t += delta
	var e := boss.get_ref() as Enemy if boss else null
	if e == null or (phase == Phase.OUT and _t > MISS.y) \
			or (phase == Phase.WAIT and (e.attack == null or e.attack.state != EnemyAttack.State.WINDUP or e.attack.windup_serial != _serial) and _t > 0.05):
		queue_free()
		return
	if phase == Phase.GULP:
		var p := hero.get_ref() as Player if hero else null
		if p == null or p.is_dead() or _t >= _gulp:  # 다 끌었다: 붙은 자리에서 떨어져 되감긴다
			miss(_tongue.tip)
	_lash(e, delta)


## 끄는 동안은 삼킴과 다르다: 혀끝이 입으로 가지 않고 끌리는 몸에 붙어 있다.
func _lash(e: Enemy, delta: float) -> void:
	if phase != Phase.GULP:
		super(e, delta)
		return
	_tongue.open = 1.0
	_tongue.step(delta, e.global_position + mouth_now(e), (hero.get_ref() as Player).global_position + CHEST, 1.0 - clampf(_t / _gulp, 0.0, 1.0))
