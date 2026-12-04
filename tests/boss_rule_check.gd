class_name BossRuleCheck
extends RefCounted
## v05 우두머리 공통 규칙 확인 도우미 (test_gwanggaeto_bosses 등): 모든 공격을 이어치기까지 펼치고, '쏠 때 서 있지 않음'·제어 하나·보통 고정을 본다.

const SHOT_RECOVERY_MAX := 0.4


## 우두머리가 쓸 수 있는 모든 공격 (바탕·단계·지옥 단계·뽑기 묶음, 이어치기까지).
static func all_attacks(d: EnemyData) -> Array[EnemyAttackData]:
	var lists: Array = [d.patterns]
	for ph in d.phases:
		lists.append(ph.patterns)
	if d.boss_feel and d.boss_feel.extra_phase:
		lists.append(d.boss_feel.extra_phase.patterns)
	if d.boss_feel and d.boss_feel.draw_pool:
		lists.append(d.boss_feel.draw_pool.skills)
	var out: Array[EnemyAttackData] = []
	for l in lists:
		for a: EnemyAttackData in l:
			var x := a
			while x and not out.has(x):
				out.append(x)
				x = x.follow_up
	return out


## 규칙에 어긋난 것 목록 (비면 통과).
static func problems(d: EnemyData) -> Array[String]:
	var out: Array[String] = []
	var all := all_attacks(d)
	for a in all:
		if a.kind == EnemyAttackData.Kind.SHOOT:
			if a.kite_while_aiming <= 0.0:
				out.append("shot stands still")
			if a.recovery > SHOT_RECOVERY_MAX:
				out.append("shot recovery %.2f" % a.recovery)
	var free: Array = d.patterns.duplicate()
	for ph in d.phases:
		free.append_array(ph.patterns)
	if d.boss_feel and d.boss_feel.extra_phase:
		free.append_array(d.boss_feel.extra_phase.patterns)
	# 스스로 고르는 원거리 (바탕·단계·지옥 단계의 쏘기·외쳐 부르는 표시): 멀 때만 + 이어치기.
	# 뽑기 묶음 기술은 보지 않는다 (다른 전장 묶음 표시 기술과 같은 규칙 — 뽑기는 처음 쓸 때 예고 +0.3초).
	for a: EnemyAttackData in free:
		var ranged := a.kind == EnemyAttackData.Kind.SHOOT or (a.marks != null and "multi" in a.draw_tags)
		if ranged and (a.min_range < 280.0 or a.follow_up == null):
			out.append("free ranged %s: min_range %.0f, follow %s" % [a.kind, a.min_range, a.follow_up != null])
	var controls := all.filter(func(a: EnemyAttackData) -> bool: return "control" in a.draw_tags)
	var kinds := {}  # 제어 꼴 (당기기·밀기·묶기·막기 tags): 한 판에 하나
	for c: EnemyAttackData in controls:
		var has_kind := false
		for t in ["pull", "push", "root", "wall"]:
			if t in c.draw_tags:
				kinds[t] = true
				has_kind = true
		if not has_kind:
			out.append("control without a kind tag")
		if c.windup < 0.8:
			out.append("control windup %.2f" % c.windup)
		if c.draw_name != "":
			out.append("control is a draw skill")
	if kinds.size() != 1:
		out.append("control kinds %d" % kinds.size())
	var pool := d.boss_feel.draw_pool
	if BossDraw.draws_for(pool, 0) != 0 or BossDraw.apply(d, 5) != d:
		out.append("normal is not fixed")
	var base := BossDraw.base_attacks(d)
	for s in pool.skills:
		if "control" in s.draw_tags or not BossDraw.allowed(pool, [], s, base):
			out.append("pool %s clashes" % s.draw_name)
	for a in all:
		if not a.anim in d.sprite_sheet.anim_names:
			out.append("anim %s" % a.anim)
	return out
