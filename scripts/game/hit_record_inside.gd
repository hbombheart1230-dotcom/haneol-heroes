class_name HitRecordInside
extends RefCounted
## 맞은 기록의 내닫기 줄 끝 칸 insides (31, 12-25): 내닫는 순간 살아 있는 예고마다 '그때 그 범위 안이었나 · 이 내닫기의 내린 자리가 그 범위 안인가'.
## 까닭: 예고까지의 거리만으로는 안 맞을 예고에 내닫은 것(헛피하기)을 가를 수 없었다 — 거리는 닿는데 방향이 빗나간 예고가 기록에 없었다.
## 꼴: 적:공격:안:내린 자리 안:거리를 |로 이음 (예: fg_rider:charge:0:1:212|gu_yan_rider:slam:1:0:96). 가까운 차례. 예고가 없으면 빈칸.
##  쏘기는 바닥 범위가 없어 안 칸이 '-'. 함께 터지는 표시(BossMark)는 공격 이름이 mark, 필살 마지막 타의 굳는 범위(PilsalRange)는 pilsal.
##  화면에 안 보이게 감춘 예고(PilsalThreat.hides_tell)와 표시는 적지 않는다. 앞서 이미 빠져나간(회피 처리된) 예고는 살아 있으면 그대로 적는다.
##  내린 자리 = EnemyAttackHit.into_block과 같은 셈 (방향 × 거리 reach). 벽에 막히거나 긴 내닫기가 적에 닿아 덜 간 것은 모른다. 돌진처럼 겨눔이 따라 도는 예고도 그 순간의 범위로만 본다.
## 게임의 판정 함수(EnemyAttack.contains · BossMark.contains · PilsalRange.inside)를 읽기만 한다. 내닫을 때 한 번만 부른다 (HitRecordDash.row).


static func cell(p: Player, list: Array) -> String:
	var from := p.global_position
	var land := from + p.get_dash_direction() * reach(p)
	var found: Array = []
	var homes := {}  # 적들의 부모 (표시도 거기 놓인다, BossMark.spawn)
	for o in list:
		var e := o as Enemy
		if e == null or not is_instance_valid(e) or e.data == null:
			continue
		if e.get_parent():
			homes[e.get_parent()] = true
		var d := e.global_position.distance_to(from)
		if PilsalRange.active(e) and PilsalRange.shown(e):
			found.append([d, one(e.data.id, "pilsal", d, flag(in_pilsal(e, from)), flag(in_pilsal(e, land)))])
		var a := e.attack
		if a == null or a.data == null or a.state != EnemyAttack.State.WINDUP or PilsalThreat.hides_tell(a):
			continue
		var kind := String(EnemyAttackData.Kind.find_key(a.data.kind)).to_lower()
		found.append([d, one(e.data.id, kind, d, "-", "-") if a.is_shoot() else one(e.data.id, kind, d, flag(a.contains(from)), flag(a.contains(land)))])
	for h: Node in homes:
		for c in h.get_children():
			var m := c as BossMark
			if m == null or m.data == null or m.is_queued_for_deletion() or not m.shown_warning():
				continue
			var src := MetaRef.valid(m.source) as Enemy
			var d := m.global_position.distance_to(from)
			found.append([d, one(src.data.id if src and src.data else &"-", "mark", d, flag(m.contains(from)), flag(m.contains(land)))])
	found.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	return "|".join(found.map(func(x: Array) -> String: return x[1]))


## 이 내닫기가 갈 거리. 긴 내닫기 배수(WalkCharge.begin_dash)는 같은 dash_started 신호를 받는 DashAutoSkill이 붙이는데 기록이 먼저 불린다:
## 아직 안 붙었으면 (파란 칸이 있고 long_dash가 꺼짐) 여기서 같은 배수로 셈한다. 파란 칸은 쓰지 않는다. 백스텝은 늘지 않는다.
static func reach(p: Player) -> float:
	var dk := p._dash_dk
	var c := p.get_node_or_null("SkillCaster") as SkillCaster
	var back: bool = p.dash_kind == DashDirection.Kind.BACK and p.hero and p.hero.dash_dir and p.hero.dash_dir.backstep_enabled
	if c and not back and not c.dash_auto.walk.long_dash and c.dash_auto.walk.full():
		dk *= c.dash_auto.walk.data.dash_mult
	return PlayerDash.reach_with(p, dk, p._dash_tk)


## PilsalRange.hits와 같은 셈 (hits는 피한 수를 적으므로 부르지 않는다).
static func in_pilsal(e: Enemy, at: Vector2) -> bool:
	return PilsalRange.inside(PilsalRange.kind_of(e), e.get_meta(PilsalRange.CENTER), e.get_meta(PilsalRange.DIR), PilsalRange.exit_of(e), at, PilsalRange.size_of(e))


static func flag(inside: bool) -> String:
	return "1" if inside else "0"


## 순수: 예고 하나의 글.
static func one(id: StringName, kind: String, dist: float, here: String, land: String) -> String:
	return "%s:%s:%s:%s:%d" % [id, kind, here, land, roundi(dist)]
