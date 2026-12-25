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
		if e and e != r.author and LandingRead._alive(e) and CommanderSpacing.yields(e):
			if r.can_read(e):
				return "far"
			why = "busy"
	return why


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


## 예고 가운데 피한 뒤로 또 다른 적장·대장이 이미 친 것을 센다 (이어서 셋이 되었나 보기).
static func crowd(r: LandingRead, age: float) -> void:
	for c in r.sp.get_children():
		var e := c as Enemy
		if e and e != r.reader and e != r.author and LandingRead._alive(e) and CommanderSpacing.spaces(e) and e.attack and e.attack.since_strike() < age:
			add(r, "t_after_other")
			return
