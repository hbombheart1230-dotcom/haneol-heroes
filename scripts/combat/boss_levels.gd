class_name BossLevels
extends RefCounted
## 간판 기술 어려움·지옥판 (AttackLevelData, EnemyAttackData.level_up): 우두머리 데이터 사본의 공격 가운데 level_up이 있는 것만
## 난이도 배율로 키운다. 또 follow_min_level이 이 단계보다 높은 이어치기는 떼어 홑공격으로 (보통 = 틈, 이어치기는 어려움 수단).
## 보스 틀(BossFrameData.read_level)이 걸린 우두머리는 피한 자리 이어치기(follow_by_level)만 그 단계 것부터 (보통에서도, 키우기는 그대로).
## 보스 틀 몰아치기(BossFrameData.gap_mult): 모든 공격 쿨타임과 마지막 타 회복(이어치기 안 틈·빗나간 돌진 회복은 그대로) × gap_mult.
## 할 것이 없으면 원본 그대로. 원본 .tres는 건드리지 않는다.
## StageApply.difficulty가 무작위 기술 뽑기(BossDraw) 뒤, 단계 배율(DifficultyCurve) 전에 부른다.

## 이어치기 실제 틈(회복과 follow_gap 가운데 큰 쪽)의 규칙 아래 끝 (test_boss 설계 규칙 0.3~0.7초).
const MIN_FOLLOW_GAP := 0.3


static func apply(e: EnemyData, level: int) -> EnemyData:
	e = BossDebuff.fit(e, level)  # 디버프 기술의 난이도별 띠·지옥의 겹치는 수 (12-23)
	e = BossCommit.apply(e, level)  # 대장 결정타 먼저: 둘째 타가 붙은 사슬엔 읽기 이어치기가 붙지 않는다 (BossCommit)
	var rl := read_level(e, level)
	var gm := gap_mult(e)
	if e == null or not ((rl > 0 and _has_level_up(e)) or _has_gate_above(e, level) or _has_pick_rule(e) or gm != 1.0):
		return e
	var c := e.duplicate() as EnemyData
	var done := {}
	if e.attack:
		c.attack = _attack(e.attack, level, done, rl, gm)
	var pats: Array[EnemyAttackData] = []
	for p in _allowed(e.patterns, level):
		pats.append(_attack(p, level, done, rl, gm))
	c.patterns = pats
	var phases: Array[BossPhaseData] = []
	for ph in e.phases:
		if ph == null:  # BossDraw.apply가 빈 단계를 그대로 넘길 수 있다 (독립 검토)
			phases.append(null)
			continue
		var pc := ph.duplicate() as BossPhaseData
		var pp: Array[EnemyAttackData] = []
		for p in _allowed(ph.patterns, level):
			pp.append(_attack(p, level, done, rl, gm))
		pc.patterns = pp
		phases.append(pc)
	c.phases = phases
	return c


## 피한 자리 이어치기를 고를 단계: 보스 틀이면 read_level 이상 (없으면 level).
static func read_level(e: EnemyData, level: int) -> int:
	var f := e.boss_feel.frame if e and e.boss_feel else null
	return maxi(level, f.read_level) if f else level


## 공격 사이 틈 배율: 보스 틀이면 gap_mult, 아니면 1.
static func gap_mult(e: EnemyData) -> float:
	var f := e.boss_feel.frame if e and e.boss_feel else null
	return f.gap_mult if f else 1.0


static func _has_level_up(e: EnemyData) -> bool:
	return _any(e, func(x: EnemyAttackData) -> bool: return x.level_up != null)


## 이 단계에서 떼어야 할 이어치기 (follow_min_level > level)가 있는지.
static func _has_gate_above(e: EnemyData, level: int) -> bool:
	return _any(e, func(x: EnemyAttackData) -> bool: return x.follow_up != null and x.follow_min_level > level)


## 난이도별 고르기 칸(reuse_by_level·pick_max_level)이 있는지.
static func _has_pick_rule(e: EnemyData) -> bool:
	return _any(e, func(x: EnemyAttackData) -> bool: return x.pick_max_level >= 0 or not x.reuse_by_level.is_empty())


## 이 단계에서 고를 수 있는 공격만 (pick_max_level). 다 빠지면 그대로.
static func _allowed(list: Array[EnemyAttackData], level: int) -> Array[EnemyAttackData]:
	var ok := list.filter(func(a: EnemyAttackData) -> bool: return a == null or a.pick_max_level < 0 or level <= a.pick_max_level)
	return ok if not ok.is_empty() else list


static func _any(e: EnemyData, f: Callable) -> bool:
	var lists: Array = [e.patterns, [e.attack]]
	for ph in e.phases:
		if ph:
			lists.append(ph.patterns)
	for l in lists:
		for a in l:
			var x: EnemyAttackData = a
			var seen := 0
			while x and seen < 8:
				if f.call(x):
					return true
				x = x.follow_up
				seen += 1
	return false


## 공격 사본 (같은 공격·이어치기는 같은 사본: 데이터 비교가 그대로 맞게). rl = 피한 자리 이어치기 단계 (read_level), gm = 틈 배율 (gap_mult).
static func _attack(a: EnemyAttackData, level: int, done: Dictionary, rl: int = -1, gm: float = 1.0) -> EnemyAttackData:
	rl = maxi(rl, level)
	if a == null:
		return null
	if done.has(a):
		return done[a]
	var c := a.duplicate() as EnemyAttackData
	done[a] = c
	var u := a.level_up if level > 0 else null  # 보통은 키우기 없음 (이어치기 떼기·예고 늘리기만)
	if a.level_up and level == 0:  # 보통에서도 '봐도 못 피하는 것'의 예고는 길게 (39 오시와케 긴 창). 늘어난 몫은 그림이 치켜든 채 버티는 데만 쓴다
		c.windup = AttackLevelData.secs(a.level_up.windup_by_level, 0, a.windup)
		if c.windup > a.windup:
			c.set_meta(LiveAttackMotion.HELD, 1.0 - a.windup / c.windup)
	if u:
		c.length = a.length * AttackLevelData.at(u.length_by_level, level)
		c.trigger_range = a.trigger_range * AttackLevelData.at(u.length_by_level, level)
		c.width = a.width * AttackLevelData.at(u.width_by_level, level)
		c.radius = a.radius * AttackLevelData.at(u.radius_by_level, level)
		c.pull_distance = a.pull_distance * AttackLevelData.at(u.pull_by_level, level)
		c.push_distance = a.push_distance * AttackLevelData.at(u.push_by_level, level)
		c.charge_time = a.charge_time * AttackLevelData.at(u.charge_time_by_level, level)
		c.recovery = a.recovery * AttackLevelData.at(u.recovery_by_level, level)
		c.windup = AttackLevelData.secs(u.windup_by_level, level, a.windup)
		c.leap_lock = AttackLevelData.secs(u.leap_lock_by_level, level, a.leap_lock)
		if a.follow_up:
			c.follow_gap = maxf(a.follow_gap * AttackLevelData.at(u.follow_gap_by_level, level), MIN_FOLLOW_GAP)
		if not u.wall_pairs_add_by_level.is_empty():
			var add := u.wall_pairs_add_by_level[mini(level, u.wall_pairs_add_by_level.size() - 1)]
			c.path_wall_count = a.path_wall_count + add
			c.path_wall_cap = a.path_wall_cap + add * 2
		if level < u.patch_by_level.size() and u.patch_by_level[level]:
			c.patch = u.patch_by_level[level]
		if level < u.marks_by_level.size() and u.marks_by_level[level]:
			c.marks = u.marks_by_level[level]
		if not u.shots_add_by_level.is_empty():
			c.shot_count = a.shot_count + u.shots_add_by_level[mini(level, u.shots_add_by_level.size() - 1)]
	if not a.reuse_by_level.is_empty():
		c.reuse_after = a.reuse_by_level[mini(level, a.reuse_by_level.size() - 1)]
	c.follow_up = _attack(a.follow_up, level, done, rl, gm)
	if a.follow_up and level < a.follow_min_level:  # 이 단계에선 홑공격: 이어치기 떼고 때릴 틈
		c.follow_up = null
		c.recovery = maxf(c.recovery, a.solo_recovery)
		if c.miss_recovery > 0.0:  # 피했을 때도 때릴 틈 (사슬 안의 짧은 틈이 남지 않게, 12-28)
			c.miss_recovery = maxf(c.miss_recovery, a.solo_recovery)
		c.counter_cue = c.counter_cue or a.follow_up.counter_cue  # 뗀 끝 타의 반격 신호는 새 끝 타가 받는다
	if u and a.follow_up == null and not u.repeat_by_level.is_empty() and u.repeat_by_level[mini(level, u.repeat_by_level.size() - 1)] > 0:
		var again := c.duplicate() as EnemyAttackData  # 같은 공격 한 번 더 (다시 겨눔, BossFrenzy 이어 붙이기와 같은 식)
		again.follow_up = null
		again.level_up = null
		c.follow_up = again
		c.follow_gap = maxf(u.repeat_gap, MIN_FOLLOW_GAP)
		c.chain_repeat = true
	var fu := a.level_up if rl > 0 else null  # 보스 틀: 보통에서도 피한 자리 이어치기 (키우기 u는 level 그대로)
	if fu and c.follow_up == null and rl < fu.follow_by_level.size() and fu.follow_by_level[rl]:
		c.follow_up = _attack(fu.follow_by_level[rl], level, done, rl, gm)
		c.follow_gap = maxf(fu.follow_by_level_gap, MIN_FOLLOW_GAP)
		c.follow_if_evaded = true
		c.chain_repeat = c.follow_up.kind == c.kind  # 같은 꼴은 일부러 잇는 다시 겨눔 (리듬 규칙 '종류 다름'에서 뺌, 격노가 또 잇지 않게)
	if gm != 1.0:  # 보스 틀 몰아치기: 공격 사이 틈만 (이어치기 안 틈은 follow_gap이라 그대로)
		c.cooldown *= gm
		if (c.follow_up == null or c.follow_if_evaded) and not a.keeps_opening():
			c.recovery *= gm
	return c
