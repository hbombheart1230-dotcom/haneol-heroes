class_name FrenzyProbe
extends RefCounted
## 탐침 (probe/manchuria-normal만, 합치지 않음 — 메인 2026-12-02): 우두머리 판의 큰 한 방 예고와 광폭.
## BossSim.run이 틱마다 tick, 끝에 finish. 결과는 res["big"]·res["death"].
##   big: [광폭 켜짐?, 예고 길이(초), 같은 순간 다른 예고 수, 등급]
##   death: "pre"/"post" (광폭 전·후에 죽음), killer_big: 죽는 순간 큰 한 방이 막 쳤나

static var _last := {}


static func reset() -> void:
	_last.clear()


static func tick(boss: Enemy, list: Array, res: Dictionary) -> void:
	var fr := is_instance_valid(boss) and BossFrenzy.on(boss)
	for e: Enemy in list:
		if not is_instance_valid(e) or e.attack == null or not BigHit.applies_to(e):
			continue
		var st: int = e.attack.state
		var was: int = _last.get(e, -1)
		_last[e] = st
		if st == EnemyAttack.State.WINDUP and was != EnemyAttack.State.WINDUP and BigHit.is_big(e.attack.data):
			var tier := "boss" if e.data.is_boss else ("mid" if e.data.boss_feel else "elite")
			(res.get_or_add("big", []) as Array).append([fr, e.attack.data.windup, maxi(EnemyAttack.active_windups - 1, 0), tier])


static func finish(boss: Enemy, list: Array, res: Dictionary, dead: bool) -> void:
	if dead:
		var big_now := false
		for e: Enemy in list:
			if is_instance_valid(e) and e.attack and BigHit.applies_to(e) and BigHit.is_big(e.attack.data) \
					and e.attack.state == EnemyAttack.State.RECOVER:
				big_now = true
		res["death"] = "post" if res.has("frenzy_at") else "pre"
		res["killer_big"] = big_now
	_last.clear()
