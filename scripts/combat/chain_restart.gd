class_name ChainRestart
extends RefCounted
## 사슬 끝에서 다시 돌 공격 (EnemyAttackData.chain_restart, EnemyAttack._next_pattern이 부른다).
## 묶음이 하나면 그 처음(없으면 처음 공격), 여럿이면(어려움+ 뽑기로 늘어난 묶음) 고르기·차례대로 다음 것 —
## 늘 처음으로만 돌면 뽑은 기술이 안 나오던 것 (독립 검토 88207363).


static func next(a: EnemyAttack, dist: float) -> EnemyAttackData:
	if a.patterns.size() > 1:
		if a.pick_by_range:
			return BossPatternPicker.pick(a.fresh_patterns(), a.last_kind, dist, randf())
		a._pattern_index = (a._pattern_index + 1) % a.patterns.size()
		return a.patterns[a._pattern_index]
	a._pattern_index = 0
	if not a.patterns.is_empty():
		return a.patterns[0]
	return a.root_data if a.root_data else a.data
