class_name LandingReadWhy
extends RefCounted
## 이어 노리기 (LandingRead)가 접힌 까닭을 가리고 센다.


static func add(r: LandingRead, why: String) -> void:
	r.counts[why] = int(r.counts.get(why, 0)) + 1


## 노릴 적장을 못 고른 까닭: 혼자 · 다 바쁨 · 안 닿음 (또는 걸어 나갈 여유 없음).
static func none(r: LandingRead) -> String:
	var why := "alone"
	for c in r.sp.get_children():
		var e := c as Enemy
		if e and e != r.author and LandingRead._alive(e) and CommanderSpacing.yields(e) and not FoePairs.helper(e.data) and not EnemyClones.is_decoy(e) and r.on_for(e) and _could(e):
			if r.can_read(e):
				return "far"
			why = "busy"
	return why


## 언젠가 노릴 수 있는 적장인가: 대형에 묶였거나 쓸 공격이 하나도 없으면 (쏘기만) 기다리지 않는다.
static func _could(e: Enemy) -> bool:
	if e.formation != null or e.attack == null:
		return false
	var list: Array = e.attack.patterns if not e.attack.patterns.is_empty() else [e.attack.data]
	return list.any(LandingRead.fits)


## 노려보던 적장이 못 치게 된 까닭.
static func lost(e) -> String:
	if not LandingRead._alive(e):
		return "l_dead"
	if e.is_stunned():
		return "l_stun"
	if e.is_charging():
		return "l_charge"
	if e.attack == null or e.attack.state != EnemyAttack.State.READY or e.attack.is_chaining():
		return "l_attack"
	return "l_other"
