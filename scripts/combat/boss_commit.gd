class_name BossCommit
extends RefCounted
## 대장 결정타 (StrikeCommitData, EnemyAttackData.commit — 12-14): 예고는 그대로, 예고 뒤 공격을 빠르고 멀리 + 둘째 타.
##   apply: 우두머리 데이터 사본의 공격(목록·단계·사슬)에 닿는 거리·돌진·끌기 빠르기를 입히고, 사슬 마지막 타 뒤에 둘째 타를 붙인다.
##     BossLevels.apply가 맨 앞에서 부른다 (게임 StageApply·시뮬 같은 길). 둘째 타가 붙은 사슬에는 읽기 이어치기(follow_by_level)가
##     붙지 않는다 (BossLevels는 follow_up이 빈 공격에만 붙임) — 두 장치가 겹치지 않게. 피한 자리 이어치기가 이미 있는 사슬은 건너뛴다.
##   lunge: 칠 때 몸이 영웅 쪽으로 실제로 내딛는다 (EnemyActions.on_attack_result).
##   swing_mult: 3D 휘두름 빠르기 (LiveAttackMotion).
## 필살(큰 박자)·광폭 끌기는 boss_feel 쪽이라 건드리지 않는다. 스위치가 꺼지면(CommitSwitchData) 모두 그대로.


static func on() -> bool:
	if not CommitSwitchData.get_default().enabled:
		return false
	return not (OS.is_debug_build() and OS.get_environment("HH_COMMIT") == "0")


## 지금 공격의 결정타 (꺼졌거나 없으면 null).
static func of(d: EnemyAttackData) -> StrikeCommitData:
	return d.commit if d and d.commit and on() else null


static func apply(e: EnemyData, level: int) -> EnemyData:
	if e == null or not on() or not _any(e):
		return e
	var c := e.duplicate() as EnemyData
	var done := {}
	if e.attack:
		c.attack = _attack(e.attack, level, done)
	var pats: Array[EnemyAttackData] = []
	for p in e.patterns:
		pats.append(_attack(p, level, done))
	c.patterns = pats
	var phases: Array[BossPhaseData] = []
	for ph in e.phases:
		if ph == null:
			phases.append(null)
			continue
		var pc := ph.duplicate() as BossPhaseData
		var pp: Array[EnemyAttackData] = []
		for p in ph.patterns:
			pp.append(_attack(p, level, done))
		pc.patterns = pp
		phases.append(pc)
	c.phases = phases
	return c


static func _any(e: EnemyData) -> bool:
	var lists: Array = [e.patterns, [e.attack]]
	for ph in e.phases:
		if ph:
			lists.append(ph.patterns)
	for l in lists:
		for a in l:
			var x: EnemyAttackData = a
			var seen := 0
			while x and seen < 8:
				if x.commit:
					return true
				x = x.follow_up
				seen += 1
	return false


## 사슬 머리 사본: 고리마다 빠르기, 끝 고리 뒤에 둘째 타 (같은 공격은 같은 사본).
static func _attack(a: EnemyAttackData, level: int, done: Dictionary) -> EnemyAttackData:
	if a == null:
		return null
	if done.has(a):
		return done[a]
	var head := _speed(a)
	done[a] = head
	var cur := head
	var src := a
	var read := a.follow_if_evaded
	var seen := 0
	while src.follow_up and seen < 8:
		read = read or src.follow_up.follow_if_evaded
		var nxt: EnemyAttackData = done[src.follow_up] if done.has(src.follow_up) else _speed(src.follow_up)
		done[src.follow_up] = nxt
		cur.follow_up = nxt
		cur = nxt
		src = src.follow_up
		seen += 1
	if cur.follow_up == null and not read:
		_add_extra(cur, src.commit, level)
	return head


## 빠르기만 입힌 사본 (결정타가 없으면 사본 그대로).
static func _speed(a: EnemyAttackData) -> EnemyAttackData:
	var c := a.duplicate() as EnemyAttackData
	var k := a.commit
	if k == null:
		return c
	match a.kind:
		EnemyAttackData.Kind.CONE, EnemyAttackData.Kind.THRUST:
			c.radius = a.radius * k.reach_mult
			c.length = a.length * k.reach_mult
		EnemyAttackData.Kind.CHARGE, EnemyAttackData.Kind.PULL:
			c.length = a.length * k.reach_mult
	c.charge_time = a.charge_time * k.charge_time_mult
	c.pull_time = a.pull_time * k.pull_time_mult
	return c


## 끝 고리 tail 뒤에 둘째 타를 n번 (앞 타 회복은 틈으로 줄고, 원래 회복·쿨타임은 마지막 둘째 타가 가져간다 — 때릴 틈은 그대로).
static func _add_extra(tail: EnemyAttackData, k: StrikeCommitData, level: int) -> void:
	if k == null or k.extra_hit == null:
		return
	var n := StrikeCommitData.at_i(k.extra_count_by_level, level, 0)
	if n <= 0:
		return
	var gap := maxf(StrikeCommitData.at_f(k.extra_gap_by_level, level, 0.35), BossLevels.MIN_FOLLOW_GAP)
	var w := maxf(StrikeCommitData.at_f(k.extra_windup_by_level, level, k.extra_hit.windup), MIN_EXTRA_WINDUP)
	var rec := tail.recovery
	var cd := tail.cooldown
	var prev := tail
	for i in n:
		var x := _speed(k.extra_hit)
		x.windup = w
		x.follow_up = null
		x.chain_repeat = true  # 일부러 잇는 다시 겨눔 (리듬 규칙 '종류 다름'에서 뺌)
		x.move_name = tail.move_name  # 이름 묶음 (기록·고르기), 크기 등급은 없음 (다시 외치지 않음)
		x.move_rank = EnemyAttackData.MoveRank.NONE
		x.recovery = gap
		prev.follow_up = x
		prev.follow_gap = gap
		prev.recovery = minf(prev.recovery, gap)
		prev = x
	prev.recovery = rec
	prev.cooldown = cd


## 둘째 타 예고 바닥 (초): 내닫기로 피할 반응 창.
const MIN_EXTRA_WINDUP := 0.35


## 칠 때 몸 내딛기 (부채꼴·찌르기): 영웅 쪽으로 lunge_px까지, 영웅 몸 앞·벽 앞에서 멈춘다.
static func lunge(e: Enemy) -> void:
	var a := e.attack
	var k := of(a.data) if a else null
	if k == null or k.lunge_px <= 0.0 or not (a.data.kind == EnemyAttackData.Kind.CONE or a.data.kind == EnemyAttackData.Kind.THRUST):
		return
	var p := MetaRef.valid(e.target) as Player
	var goal := p.global_position if p else a.target_point
	var to := goal - e.global_position
	var room := to.length() - e.body_radius * e.size_mult - (p.body_radius if p else 0.0) - CONTACT_GAP
	var px := clampf(room, 0.0, k.lunge_px)
	if px < 4.0 or to.length_squared() < 0.01:
		return
	var end := e.global_position + to.normalized() * px
	var stop := EnemyActions.charge_stop(e, end) if e.data and e.data.boss_feel else end
	e._charge_to(stop, k.lunge_time)


## 내딛기가 영웅 몸 앞 이만큼(px)에서 멈춘다 (겹치지 않게).
const CONTACT_GAP := 12.0


## 3D 휘두름 빠르기 배율 (없으면 1).
static func swing_mult(d: EnemyAttackData) -> float:
	var k := of(d)
	return maxf(k.swing_speed, 0.1) if k else 1.0
