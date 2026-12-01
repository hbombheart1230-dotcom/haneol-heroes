class_name BossSmartsFollow
extends RefCounted
## 똑똑함 따라치기 (사다리 2026-12-01, 어려움부터 = 똑똑함 단계 BossFeelData.smarts_follow_from 이상): 우두머리 자기 이어치기
## (follow_up이 있는 공격 사슬, 둘 이상)의 끝에 BossFeelData.smarts_follow 한 고리를 더 단다. 예고·피해는 그 공격 그대로 —
## 수치 올리기가 아니라 몰아치기. 홑 공격·뽑기 기술(draw_name)·되풀이 사슬(chain_repeat)·그 고리가 이미 든 사슬·
## 끝이 그 고리와 같은 꼴인 사슬은 그대로.
## 원본은 건드리지 않고 사슬 고리를 복사한다 (같은 원본은 같은 사본: 단계마다 같은 공격을 나눠 쓴다).


## 우두머리 사본 c의 patterns·phases 안 자기 이어치기 끝에 tail을 단다. c는 이미 사본이어야 한다 (BossDraw.apply).
static func extend(c: EnemyData, tail: EnemyAttackData) -> void:
	if c == null or tail == null:
		return
	var memo := {}
	c.patterns = _list(c.patterns, tail, memo)
	if c.attack:
		c.attack = _chain(c.attack, tail, memo)
	var phases: Array[BossPhaseData] = []
	for ph in c.phases:
		if ph == null or ph.patterns.is_empty():
			phases.append(ph)
			continue
		var p2 := ph.duplicate() as BossPhaseData
		p2.patterns = _list(ph.patterns, tail, memo)
		phases.append(p2)
	c.phases = phases


static func _list(src: Array[EnemyAttackData], tail: EnemyAttackData, memo: Dictionary) -> Array[EnemyAttackData]:
	var out: Array[EnemyAttackData] = []
	for a in src:
		out.append(_chain(a, tail, memo))
	return out


## 사슬 a의 사본 (끝에 tail). 바꿀 것이 없으면 a 그대로.
static func _chain(a: EnemyAttackData, tail: EnemyAttackData, memo: Dictionary) -> EnemyAttackData:
	if a == null or a.draw_name != "" or a.follow_up == null:
		return a
	if memo.has(a):
		return memo[a]
	var links: Array[EnemyAttackData] = []
	var seen := {}
	var x := a
	while x:
		if seen.has(x) or x.chain_repeat or x == tail:
			memo[a] = a
			return a
		seen[x] = true
		links.append(x)
		x = x.follow_up
	if links[links.size() - 1].kind == tail.kind:  # 같은 꼴을 잇지 않는다 (test_boss_rhythm 규칙)
		memo[a] = a
		return a
	var copies: Array[EnemyAttackData] = []
	for l in links:
		copies.append(l.duplicate() as EnemyAttackData)
	for i in copies.size() - 1:
		copies[i].follow_up = copies[i + 1]
	copies[copies.size() - 1].follow_up = tail
	memo[a] = copies[0]
	return copies[0]
