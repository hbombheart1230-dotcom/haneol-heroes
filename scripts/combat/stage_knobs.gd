class_name StageKnobs
extends RefCounted
## 전장 손잡이 둘 (EnemyTraitData CHAIN_EXTRA·MARKS): 난이도 세션이 전장마다 켜고 값을 고른다. 기본 꺼짐 (성질을 안 붙이면 그대로).
## 이어치기 한 고리 더: 자기 데이터 사본의 이어치기 끝에 한 고리 (처음 켜질 때 한 번, 원본 .tres는 그대로).
## 표시 얹기: 그 꼴 공격의 예고에 BossMark 표시를 함께 (BossMark.marks_for가 EXTRA_MARKS를 읽는다). 수치는 그대로.

const EXTRA_MARKS := &"extra_marks"
const CHAINED := &"chain_extra_done"


static func tick(e: Enemy, t: EnemyTraitData) -> void:
	if e.attack == null or e.data == null:
		return
	match t.kind:
		EnemyTraitData.Kind.MARKS:
			if t.marks:  # 꼴마다 하나 (돌진 화살 비·내려치기 화살 비를 함께 붙여도 둘 다)
				var by_kind: Dictionary = e.get_meta(EXTRA_MARKS, {})
				by_kind[t.marks_kind] = t.marks
				e.set_meta(EXTRA_MARKS, by_kind)
		EnemyTraitData.Kind.CHAIN_EXTRA:
			if t.jab == null or e.has_meta(CHAINED) or e.attack.state != EnemyAttack.State.READY or e.attack.is_chaining():
				return
			var beh := e.data.behaviour
			if beh and (beh.attack or not beh.patterns.is_empty()):
				e.set_meta(CHAINED, true)  # 공격이 움직임 버릇에서 오는 적은 건드리지 않는다 (EnemySetup)
				return
			e.set_meta(CHAINED, true)
			var c := e.data.duplicate() as EnemyData
			if extend(c, t.jab):
				e.data = c
				if not c.patterns.is_empty():
					e.attack.set_patterns(c.patterns)
				elif c.attack:
					e.attack.data = c.attack
				CommanderKit.apply(e)  # 적장 두 속도·피한 자리 이어치기 다시 (CommanderKit)


## c(사본)의 patterns·attack·phases 안 이어치기(둘 이상) 끝에 tail을 단다 (같은 꼴도 — 정예 연속 돌진). 바꿨으면 true.
static func extend(c: EnemyData, tail: EnemyAttackData) -> bool:
	var memo := {}
	var changed := [false]
	c.patterns = _list(c.patterns, tail, memo, changed)
	if c.attack:
		c.attack = _chain(c.attack, tail, memo, changed)
	var phases: Array[BossPhaseData] = []
	for ph in c.phases:
		if ph == null or ph.patterns.is_empty():
			phases.append(ph)
			continue
		var p2 := ph.duplicate() as BossPhaseData
		p2.patterns = _list(ph.patterns, tail, memo, changed)
		phases.append(p2)
	c.phases = phases
	return changed[0]


static func _list(src: Array[EnemyAttackData], tail: EnemyAttackData, memo: Dictionary, changed: Array) -> Array[EnemyAttackData]:
	var out: Array[EnemyAttackData] = []
	for a in src:
		out.append(_chain(a, tail, memo, changed))
	return out


static func _chain(a: EnemyAttackData, tail: EnemyAttackData, memo: Dictionary, changed: Array) -> EnemyAttackData:
	if a == null or a.follow_up == null or a.chain_repeat:
		return a
	if memo.has(a):
		return memo[a]
	var links: Array[EnemyAttackData] = []
	var x := a
	while x and links.size() < 8:
		if links.has(x) or x == tail:
			memo[a] = a
			return a
		links.append(x)
		x = x.follow_up
	var copies: Array[EnemyAttackData] = []
	for l in links:
		copies.append(l.duplicate() as EnemyAttackData)
	for i in copies.size() - 1:
		copies[i].follow_up = copies[i + 1]
	copies[copies.size() - 1].follow_up = tail
	memo[a] = copies[0]
	changed[0] = true
	return copies[0]
