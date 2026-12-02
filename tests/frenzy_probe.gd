class_name FrenzyProbe
extends RefCounted
## 탐침 (probe/manchuria-normal만, 합치지 않음 — 메인 2026-12-02): 우두머리 판의 큰 한 방 예고와 광폭.
## BossSim.run이 틱마다 tick, 끝에 finish. 결과는 res["big"]·res["death"].
##   big: [광폭 켜짐?, 예고 길이(초), 같은 순간 다른 예고 수, 등급, 예고 동안 새로 시작한 다른 예고 수(우두머리만)]
##   death: "pre"/"post" (광폭 전·후에 죽음), killer_big: 죽는 순간 큰 한 방이 막 쳤나

static var _last := {}
## 지금 큰 한 방을 겨누는 우두머리 → 그 big 칸 (예고 동안 새로 시작한 다른 예고를 센다, BossHush 전후 비교).
static var _open := {}
## 경우 기록 (메인 2026-12-02: 남은 겹침 까닭): 적 → 처음 본 판 시각, 예고 시작 시각.
static var _born := {}
static var _wind_at := {}


static func _desc(e: Enemy, now: float, boss_t0: float, fr_at: float) -> String:
	var a := e.attack
	var kind: String = EnemyAttackData.Kind.keys()[a.data.kind] if a and a.data else "?"
	var born: float = _born.get(e, -1.0)
	var follow := false  # 이 공격이 어떤 공격의 이어치기(follow_up)인가 (begin_windup이 _chained를 지워 따로 본다)
	var pats: Array = a.patterns.duplicate() if a else []
	if e.data:
		for ph in e.data.phases:
			pats.append_array(ph.patterns)
		if e.data.attack:
			pats.append(e.data.attack)
	for p: EnemyAttackData in pats:
		var f := p.follow_up if p else null
		for i in 8:  # 이어치기 사슬이 돌아도 끝나게
			if f == null:
				break
			if f == a.data:
				follow = true
			f = f.follow_up
	return "%s/%s follow=%s chained=%s volley=%s bypass=%s hushed=%s wind_age=%.2f born=%.1f%s dt_boss=%.2f" % [
		e.data.id if e.data else &"?", kind, follow, a._chained, a.data.volley if a.data else false, a.data.bypass_cap if a.data else false,
		e.has_meta(&"boss_hushed"), now - float(_wind_at.get(e, now)), born,
		(" after_frenzy" if fr_at >= 0.0 and born >= fr_at else ""), now - boss_t0]


static func reset() -> void:
	_last.clear()
	_open.clear()
	_born.clear()
	_wind_at.clear()


static func tick(boss: Enemy, list: Array, res: Dictionary) -> void:
	var fr := is_instance_valid(boss) and BossFrenzy.on(boss)
	var now := EnemyAttack.now_sec()
	var fr_at: float = res.get("frenzy_at", -1.0)
	for e: Enemy in list:
		if is_instance_valid(e) and not _born.has(e):
			_born[e] = now
	for e: Enemy in list:
		if not is_instance_valid(e) or e.attack == null:
			continue
		var st: int = e.attack.state
		var was: int = _last.get(e, -1)
		_last[e] = st
		var started := st == EnemyAttack.State.WINDUP and was != EnemyAttack.State.WINDUP
		if started:
			_wind_at[e] = now
		if _open.has(e) and st != EnemyAttack.State.WINDUP:
			_open.erase(e)
		if not BigHit.applies_to(e):
			if started:
				for k in _open:
					_open[k][4] += 1
					print("[ov-case] new fr=%s %s" % [fr, _desc(e, now, float(_wind_at.get(k, now)), fr_at)])
			continue
		if started and not (e.data.is_boss and BigHit.is_big(e.attack.data)):
			for k in _open:
				if k != e:
					_open[k][4] += 1
					print("[ov-case] new fr=%s %s" % [fr, _desc(e, now, float(_wind_at.get(k, now)), fr_at)])
		if started and BigHit.is_big(e.attack.data):
			var tier := "boss" if e.data.is_boss else ("mid" if e.data.boss_feel else "elite")
			var row := [fr, e.attack.data.windup, maxi(EnemyAttack.active_windups - 1, 0), tier, 0]
			(res.get_or_add("big", []) as Array).append(row)
			if e.data.is_boss:
				_open[e] = row
				var others := 0
				for o: Enemy in list:
					if is_instance_valid(o) and o != e and o.attack and o.attack.state == EnemyAttack.State.WINDUP:
						others += 1
						print("[ov-case] start fr=%s %s" % [fr, _desc(o, now, now, fr_at)])
				if others > 0:
					print("[ov-case] boss fr=%s %s deferred=%s" % [fr, _desc(e, now, now, fr_at), e.has_meta(&"boss_defer_from")])
				if others != row[2]:
					print("[ov-case] start-count fr=%s listed %d active_windups-1 %d" % [fr, others, row[2]])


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
	_open.clear()
	_born.clear()
	_wind_at.clear()
