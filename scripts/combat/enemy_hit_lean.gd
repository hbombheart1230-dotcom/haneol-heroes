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


## 피해를 받았을 때 (EnemyDamage.on_damaged): away = 치는 쪽 → 적.
static func on_hit(e: Enemy, applied: int, away: Vector2) -> void:
	var d := HitLeanData.get_default()
	var r := row(e, applied, d) if applied > 0 and e.reaction != null else null
	if r == null:
		return
	var dir := HitBlow.body_dir(away, d.blade_weight)
	if dir == Vector2.ZERO:
		return
	if e.reaction.lean == null:
		e.reaction.lean = HitLean.new()
	var calm := not busy(e, d)
	var giant := GiantFrame.is_giant(e, GiantFrameData.get_default())
	var k := (1.0 if calm else d.busy_mult) * (d.giant_deg if giant else 1.0) * (d.heavy_mult if e.heavy_pending else 1.0)
	e.reaction.lean.hit(dir, r, e.hit_power == HitReaction.Power.BIG, k, HitBlow.down(), calm, d, d.giant_time if giant else 1.0)


## 뼈로 기울일 3D 몸이 있나.
static func boned(e: Enemy, rig: Node) -> bool:
	return rig != null and bool(rig.call(&"can_lean")) and not HitLeanData.get_default().flat_ids.has(String(e.data.id))


## 그림에 건다 (EnemySprite.pose가 매번). 반환: 그림째 기울 각 (뼈로 했으면 0).
static func apply(e: Enemy) -> float:
	var l := e.reaction.lean if e.reaction else null
	if l == null or not (l.active() or e.has_meta(ON)):
		return 0.0
	var rig := EnemySprite3D.rig_of(e)
	if not boned(e, rig):
		return l.value().x + l.dip() * 0.35 * (1.0 if l.value().x >= 0.0 else -1.0)
	var d := HitLeanData.get_default()
	rig.call(&"set_lean", l.value(), l.dip(), d.twist_share, d.head_share)
	if l.active():
		e.set_meta(ON, true)
	else:
		e.remove_meta(ON)
	return 0.0
