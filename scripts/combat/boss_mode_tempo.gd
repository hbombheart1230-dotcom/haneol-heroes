class_name BossModeTempo
extends RefCounted
## 두 속도 (BossModeData 두 속도 칸, 와키자카 '빠름·아주 빠름'): 우두머리 데이터 사본의 공격(목록·단계, 이어치기까지)을 다시 짠다.
##   빠른 작은 수: 예고가 small_under보다 짧은 맨 공격 → 예고 small_windup 범위로, 피해 small_frac (영웅 최대 체력 몫).
##   느린 큰 수: 나머지 맨 공격 → 예고 big_windup_min 이상, 큰 수 big_late_every번째마다 late_hold (늦게 치기 속임).
##   모든 공격: 쿨타임을 gap 범위로, 회복 × recovery_mult. 독자 기술(당기기·밀기·세우기)은 틈만.
## 필살(큰 박자 사슬)·지옥 단계는 건드리지 않는다. 같은 공격은 같은 사본 (데이터 비교가 그대로 맞게).


static func shape(c: EnemyData, m: BossModeData) -> void:
	var done := {}
	var big := [0]
	var pats: Array[EnemyAttackData] = []
	for p in c.patterns:
		pats.append(_attack(p, m, done, big))
	c.patterns = pats
	var phases: Array[BossPhaseData] = []
	for ph in c.phases:
		if ph == null:
			phases.append(null)
			continue
		var pc := ph.duplicate() as BossPhaseData
		var pp: Array[EnemyAttackData] = []
		for p in ph.patterns:
			pp.append(_attack(p, m, done, big))
		pc.patterns = pp
		phases.append(pc)
	c.phases = phases


static func _attack(a: EnemyAttackData, m: BossModeData, done: Dictionary, big: Array) -> EnemyAttackData:
	if a == null:
		return null
	if done.has(a):
		return done[a]
	var c := a.duplicate() as EnemyAttackData
	done[a] = c
	c.cooldown = clampf(a.cooldown, m.gap.x, m.gap.y)
	c.recovery = a.recovery * m.recovery_mult
	if CommanderKit.plain(a) and a.kind != EnemyAttackData.Kind.SHOOT:
		if small(a, m):
			c.windup = clampf(a.windup, m.small_windup.x, m.small_windup.y)
			c.frame_hp_frac = m.small_frac
		else:
			c.windup = maxf(a.windup, m.big_windup_min)
			big[0] = int(big[0]) + 1
			if m.big_late_every > 0 and int(big[0]) % m.big_late_every == 0:
				c.late_hold = maxf(a.late_hold, m.big_late_hold)
	c.follow_up = _attack(a.follow_up, m, done, big)
	return c


## 순수 로직: 빠른 작은 수인가.
static func small(a: EnemyAttackData, m: BossModeData) -> bool:
	return a.windup < m.small_under
