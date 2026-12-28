class_name EnemyHitLean
extends RefCounted
## 맞은 적장(대장·중장·정예)의 몸을 칼 가는 쪽으로 (HitLeanData, 12-23): 어느 줄·얼마나 → HitLean, 3D 몸은 척추·머리 뼈로, 없으면 그림째.
## 그림만 — 자리·판정·공격 박자는 건드리지 않는다. 안 맞는 동안은 아무 일도 안 한다.

## 뼈에 기울기를 걸어 둔 적 (풀 때 한 번 되돌린다).
const ON := &"hit_lean_on"


## 이 적의 줄 (잡몹·무적이면 null).
static func row(e: Enemy, applied: int, d: HitLeanData) -> HitLeanRow:
	if e.data == null:
		return null
	if e.data.is_boss:
		match BossHitTier.for_hit(e, applied):
			BossHitTier.Tier.BOUNCE:
				return null
			BossHitTier.Tier.STAGGER:
				return d.stagger
			BossHitTier.Tier.GROGGY:
				return d.groggy
		return d.armor
	match CommanderKit.tier_of(e):
		CommanderKit.Tier.MID:
			return d.mid
		CommanderKit.Tier.ELITE:
			return d.elite
	return null


## 제 예고·치는 순간·필살 사슬 동안인가 (읽어야 할 몸짓이라 조금만).
static func busy(e: Enemy, d: HitLeanData) -> bool:
	var a := e.attack
	if a == null or a.state == EnemyAttack.State.READY:
		return false
	if a.state == EnemyAttack.State.WINDUP or a.since_strike() < d.strike_guard:
		return true
	var b := BossBigBeat.of(e)
	return b != null and b.in_chain(a.data)


## 바뀌는 빠르기 (초당): 예고가 시작되면 0.1초쯤에 줄어든다.
const HUSH_RATE := 8.0


## 피해를 받았을 때 (EnemyDamage.on_damaged): away = 치는 쪽 → 적.
static func on_hit(e: Enemy, applied: int, away: Vector2) -> void:
	if e.phase_invuln > 0.0 or BossFrenzyRoar.roaring(e):
		return  # 무적은 안 흔들린다 (피하기 성공 움찔도)
	var d := HitLeanData.get_default()
	var r := row(e, applied, d) if applied > 0 and e.reaction != null else null
	if r == null:
		return
	var mine := HitBlow.mine(e)  # 옆 적에게 번진 피해면 곧게
	var dir := HitBlow.body_dir(away, d.blade_weight) if mine else away
	if dir == Vector2.ZERO:
		return
	if e.reaction.lean == null:
		e.reaction.lean = HitLean.new()
	if not e.reaction.lean.active():
		e.reaction.lean.hush(busy(e, d), d.busy_mult, 1.0, true)
	var giant := GiantFrame.is_giant(e, GiantFrameData.get_default())
	var k := (d.giant_deg if giant else 1.0) * (d.heavy_mult if e.heavy_pending else 1.0)
	e.reaction.lean.hit(dir, r, e.hit_power == HitReaction.Power.BIG, k, mine and HitBlow.down(), d, d.giant_time if giant else 1.0)
	if MountSteady.on(e):  # 말은 네 발로 버티고 기수의 윗몸과 말 목만, 작은 타엔 반걸음도 없다 (35)
		e.reaction.lean.plant(e.hit_power == HitReaction.Power.BIG)


## 뼈로 기울일 3D 몸이 있나.
static func boned(e: Enemy, rig: Node) -> bool:
	return rig != null and bool(rig.call(&"can_lean")) and not HitLeanData.get_default().flat_ids.has(String(e.data.id))


## 그림에 건다 (EnemySprite.pose가 매번). 반환: 그림째 기울 각 (뼈로 했으면 0).
static func apply(e: Enemy) -> float:
	var l := e.reaction.lean if e.reaction else null
	if l == null or not (l.active() or e.has_meta(ON)):
		return 0.0
	l.hush(busy(e, HitLeanData.get_default()), HitLeanData.get_default().busy_mult, HUSH_RATE * e.get_physics_process_delta_time())
	var rig := EnemySprite3D.rig_of(e)
	if not boned(e, rig):
		return l.value().x
	var d := HitLeanData.get_default()
	rig.call(&"set_lean", l.value(), l.dip(), d.twist_share, d.head_share, l.body)
	if l.active():
		e.set_meta(ON, true)
	else:
		e.remove_meta(ON)
	return 0.0


## 바로 세운다 (광폭 멈춤·쓰러짐·물러남: 몸의 시계가 멈춰 넘어간 채 굳지 않게).
static func clear(e: Enemy) -> void:
	if e.reaction:
		e.reaction.lean = null
	e.remove_meta(ON)
	var rig := EnemySprite3D.rig_of(e)
	if rig:
		rig.call(&"set_lean", Vector2.ZERO, 0.0, 0.0, 0.0)
