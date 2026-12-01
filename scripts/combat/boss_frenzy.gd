class_name BossFrenzy
extends RefCounted
## 우두머리 광폭 (BossFrenzyData, BossFeelData.frenzy): 체력이 문턱 아래로 내려가면 한 번 켠다.
## 지금 공격 목록을 빠르게·이어치기로 바꾼 사본으로 갈아 끼우고 (공유 리소스는 그대로), 그 뒤 단계(BossPhases.enter)가
## 새 목록을 걸 때도 tune을 거친다. 체력·피해 수치는 건드리지 않는다.

const META := &"frenzy"


static func data_of(e: Enemy) -> BossFrenzyData:
	var feel := e.data.boss_feel if e and e.data else null
	return feel.frenzy if feel else null


static func on(e: Enemy) -> bool:
	return e != null and e.has_meta(META)


## 맞은 뒤 (BossPhases.on_damaged): 문턱을 넘었으면 켠다. 켰으면 true.
static func check(e: Enemy, hp_frac: float) -> bool:
	var d := data_of(e)
	if d == null or on(e) or hp_frac >= d.hp_frac:  # 문턱 "아래" (정확히 25%는 아직)
		return false
	e.set_meta(META, true)
	if e.attack:
		var now: Array = e.attack.patterns if not e.attack.patterns.is_empty() else [e.attack.data]
		e.attack.cancel()
		e.attack.set_patterns(tune(now, d))
		if d.enter_hold > 0.0:
			e.attack.hold(d.enter_hold)
	_chase(e, d)
	BossFrenzyAura.attach(e, d)
	var fb := Feedback.instance
	if fb and fb.fx and d.label != "":
		fb.fx.add_label(e.global_position + Vector2(0, -e.body_radius * 2.0), d.label, Ink.INK)
	return true


## 공격 목록 사본: 쿨타임·회복·예고를 줄이고 (예고는 windup_min까지), chain_once면 근접 공격에 같은 공격 한 번 더.
static func tune(list: Array, d: BossFrenzyData) -> Array:
	var out: Array = []
	for p in list:
		out.append(_tuned(p as EnemyAttackData, d, d.chain_once))
	return out


static func _tuned(src: EnemyAttackData, d: BossFrenzyData, chain: bool) -> EnemyAttackData:
	if src == null:
		return null
	var a := src.duplicate() as EnemyAttackData
	a.cooldown = _floor(src.cooldown, d.cooldown_mult, d.gap_min)
	a.windup = _floor(src.windup, d.windup_mult, d.windup_min)
	if a.follow_up:
		a.follow_up = _tuned(a.follow_up, d, false)
		a.recovery *= d.recovery_mult  # 조합 가운데 (끝 틈은 마지막 공격이 지킨다)
	elif chain and _chains(src):
		a.follow_up = _tuned(src, d, false)  # 같은 공격 한 번 더 (다시 겨눔)
		a.follow_gap = d.chain_gap
		a.chain_repeat = true
		a.recovery *= d.recovery_mult
	else:
		a.recovery = _floor(src.recovery, d.recovery_mult, d.end_recovery_min)
	return a


## v × mult, 단 floor_v 밑으로는 줄이지 않는다 (원래 그보다 짧으면 원래 값).
static func _floor(v: float, mult: float, floor_v: float) -> float:
	return minf(v, maxf(v * mult, floor_v))


## 이어 붙여도 되는 공격: 근접 (쏘기·부르기·끌기 아님).
static func _chains(a: EnemyAttackData) -> bool:
	return a.kind != EnemyAttackData.Kind.SHOOT and a.kind != EnemyAttackData.Kind.PULL and a.spawn_on_strike == null \
		and not a.chain_repeat


static func _chase(e: Enemy, d: BossFrenzyData) -> void:
	if d.chase_cooldown_mult == 1.0 or not e.has_meta(BossChaseDash.META):
		return
	var c := e.get_meta(BossChaseDash.META) as BossChaseDash
	if c and c.data:
		var cd := c.data.duplicate() as ChaseDashData
		cd.cooldown *= d.chase_cooldown_mult
		c.data = cd
