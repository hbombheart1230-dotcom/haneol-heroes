class_name FoePairPick
extends RefCounted
## FoePairSync가 짝과 그 공격을 고르는 물음들 (상태 없음).


## 때와 자리를 맞출 수 있는 공격인가: 바닥 도형이나 쏘기. 끌기·묶기·뛰기·부르기·제자리 표시·따라 겨눔은 아님.
static func usable(d: EnemyAttackData) -> bool:
	if d == null or d.strike_at_self or d.aim_frac < 1.0 or d.lob or d.track or (d.kind == EnemyAttackData.Kind.SLAM and d.radius <= 1.0):
		return false
	return LandingRead.fits(d) or (d.kind == EnemyAttackData.Kind.SHOOT and d.damage > 0 and d.debuff == null and d.marks == null and d.patch == null and d.reuse_after <= 0.0)


## 바로 앞에 친 그 공격인가. 제 차례로 이미 쥔 공격은 늘 된다 (정예는 큰 것·작은 것이 같은 꼴이라 AttackSwap.blocked로 보면 첫 타 뒤로 영영 막힌다).
static func again(a: EnemyAttack, d: EnemyAttackData) -> bool:
	return a.patterns.size() > 1 and d != a.data and a.has_meta(BossPatternPicker.HEAD) and a.get_meta(BossPatternPicker.HEAD) == d


## 지금 짝이 될 수 없는 까닭 (될 수 있으면 ""). pull = 당겨 쓸 수 있는 쉼, rested = 제 공격이 끝나거나 깨어난 뒤 지난 초, opening = 당기기 전에 남길 빈틈.
## acting 공격 중 · off 화면 밖 · held 묶임·멈춤·대형·막힌 문 · cool 쉼이 더 남음 · gap 당기면 때릴 틈이 없어짐.
static func why_not(sp: EnemySpawner, e: Enemy, pull: float, rested: float, opening: float) -> String:
	var a := e.attack
	if a.state != EnemyAttack.State.READY or a.is_chaining():
		return "acting"
	if FightSense.on_screen(sp, e.global_position) == 0:
		return "off"
	if out_of_it(e) or a.hold_left > 0.0 or e.is_charging() or e.formation != null or SpawnEntry.rising(e) or e.has_meta(BossPilsalAnswer.STAND) or BossHush.holds(e) \
			or (a.start_check.is_valid() and not bool(a.start_check.call(e.global_position))) or (a.beat_hold.is_valid() and bool(a.beat_hold.call())):
		return "held"
	if a._cooldown > pull:
		return "cool"
	return "gap" if a._cooldown > 0.0 and rested < opening else ""


## 묶이거나 쓰러져 제 몸이 아닌가 (기절·넘어짐·멈춤·무력화).
static func out_of_it(e: Enemy) -> bool:
	return e.is_stunned() or e.is_frozen() or (e.reaction != null and e.reaction.is_down()) or BossBreak.broken(e)


## 이 공격을 지금 끼울 수 있나 (한꺼번에 뜨는 예고 수·돌진은 하나씩·일제 사격 때).
static func open(e: Enemy, d: EnemyAttackData) -> bool:
	return not again(e.attack, d) and not (d.kind == EnemyAttackData.Kind.CHARGE and CommanderTurn.rush_busy(e, FightSense.now())) \
		and (not d.volley or EnemyBrain.volley_open(e.attack.ai, EnemyAttack.now_sec())) \
		and EnemyAttack.active_windups + WindupReserve.slots() < EnemyAttack.max_concurrent


## 화살이 날아가는 초 (쏘기가 아니면 0): 때는 닿는 순간으로 맞춘다.
static func fly(d: EnemyAttackData, from: Vector2, to: Vector2) -> float:
	return from.distance_to(to) / maxf(d.projectile_speed, 1.0) if d.kind == EnemyAttackData.Kind.SHOOT else 0.0


## 못 박은 예고가 at에 닿나 (걸어 들어가지 않는다).
static func reaches(a: EnemyAttack, at: Vector2) -> bool:
	var far := a.aim_origin.distance_to(at)
	if far < a.data.min_range:
		return false
	return far <= a.data.trigger_range if a.is_shoot() else a.contains(at) and (a.data.kind != EnemyAttackData.Kind.SLAM or far <= a.data.trigger_range)
