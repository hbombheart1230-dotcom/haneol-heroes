class_name HitRecordInside
extends RefCounted
## 맞은 기록의 내닫기 줄 끝 칸 insides (31, 12-25): 내닫는 순간 살아 있는 예고마다 '그때 그 범위 안이었나 · 이 내닫기의 내린 자리가 그 범위 안인가'.
## 까닭: 예고까지의 거리만으로는 안 맞을 예고에 내닫은 것(헛피하기)을 가를 수 없었다 — 거리는 닿는데 방향이 빗나간 예고가 기록에 없었다.
## 꼴: 적:공격:안:내린 자리 안:거리를 |로 이음 (예: fg_rider:charge:0:1:212|gu_yan_rider:slam:1:0:96). 가까운 차례. 예고가 없으면 빈칸.
##  쏘기는 바닥 범위가 없어 안 칸이 '-'. 함께 터지는 표시(BossMark)는 공격 이름이 mark.
##  내린 자리 = EnemyAttackHit.into_block과 같은 셈 (방향 × PlayerDash.reach_now). 벽에 막혀 덜 간 것은 모른다. 돌진처럼 겨눔이 따라 도는 예고도 그 순간의 범위로만 본다.
## 게임의 판정 함수(EnemyAttack.contains · BossMark.contains)를 읽기만 한다. 내닫을 때 한 번만 부른다 (HitRecordDash.row).


static func cell(p: Player, list: Array) -> String:
	var from := p.global_position
	var land := from + p.get_dash_direction() * PlayerDash.reach_now(p)
	var found: Array = []
	var homes := {}  # 적들의 부모 (표시도 거기 놓인다, BossMark.spawn)
	for o in list:
		var e := o as Enemy
		if e == null or not is_instance_valid(e) or e.data == null:
			continue
		if e.get_parent():
			homes[e.get_parent()] = true
		var a := e.attack
		if a == null or a.data == null or a.state != EnemyAttack.State.WINDUP:
			continue
		var kind := String(EnemyAttackData.Kind.find_key(a.data.kind)).to_lower()
		var d := e.global_position.distance_to(from)
		found.append([d, one(e.data.id, kind, d, "-", "-") if a.is_shoot() else one(e.data.id, kind, d, flag(a.contains(from)), flag(a.contains(land)))])
	for h: Node in homes:
		for c in h.get_children():
			var m := c as BossMark
			if m == null or m.data == null or m.struck or m.is_queued_for_deletion():
				continue
			var src := MetaRef.valid(m.source) as Enemy
			var d := m.global_position.distance_to(from)
			found.append([d, one(src.data.id if src and src.data else &"-", "mark", d, flag(m.contains(from)), flag(m.contains(land)))])
	found.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	return "|".join(found.map(func(x: Array) -> String: return x[1]))


static func flag(inside: bool) -> String:
	return "1" if inside else "0"


## 순수: 예고 하나의 글.
static func one(id: StringName, kind: String, dist: float, here: String, land: String) -> String:
	return "%s:%s:%s:%s:%d" % [id, kind, here, land, roundi(dist)]
