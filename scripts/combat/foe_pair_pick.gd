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


## 지금 바로 칠 수 있나: 쉬는 시간이 끝났고, 묶임·멈춤·달리기·이어치기 아님, 화면 안, 북 박자·일제 사격의 문이 열림.
static func ready(sp: EnemySpawner, e: Enemy) -> bool:
	var a := e.attack
	return a.state == EnemyAttack.State.READY and not a.is_chaining() and a.cooldown_left() <= 0.0 and not e.is_stunned() and not e.is_frozen() \
		and not e.is_charging() and e.formation == null and not SpawnEntry.rising(e) and not e.has_meta(BossPilsalAnswer.STAND) and not BossHush.holds(e) \
		and not (a.start_check.is_valid() and not bool(a.start_check.call(e.global_position))) and not (a.beat_hold.is_valid() and bool(a.beat_hold.call())) \
		and FightSense.on_screen(sp, e.global_position) != 0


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
