class_name BotPilsalLog
extends RefCounted
## 큰 필살이 답 창을 다 못 채우고 끝났는지와 그 까닭 (12-23 메인: 시마즈 판의 11%쯤이 그렇게 끝남, 필살 세션은 가득 찬 휘청 셈을 의심). 재기만 한다 (움직임 안 바꿈).
## 큰 창 = BotAnswer와 같은 뜻 (답 물체 창 · 셈 막대 창 · 돌진 반격 창, 작은 필살 빼고).
##  - n: 열린 큰 창 수 · ok/fail: 판정이 난 창 · cut: 판정(답함·못 함) 없이 닫힌 창
##  - why: cut의 까닭별 수 — death(대장 쓰러짐) · phase(단계 넘김: 걸림·무적) · enrage(광폭 걸림·외침) · stagger(기절·띄움) · other
##  - cuts: cut마다 [연 지 몇 초, 창 길이, 까닭, 대장 체력 몫, 열 때 휘청 셈 몫, 닫힐 때 휘청 셈 몫, 창 동안 휘청 수, 닫힐 때 공격 상태]
##  - stag_in: 판정이 난 창까지 합쳐, 창 동안 휘청이 난 창 수
static var c := {}
static var cuts: Array = []
static var _open := false
static var _at := 0.0
static var _len := 0.0
static var _ok0 := 0
static var _bad0 := 0
static var _g0 := 0.0
static var _s0 := 0
static var _seen := {}
static var _last := {}


static func reset() -> void:
	c = {"n": 0, "ok": 0, "fail": 0, "cut": 0, "stag_in": 0, "why": {}}
	cuts = []
	_open = false
	_seen = {}
	_last = {}


static func _verdicts(b: Enemy) -> Array[int]:
	var ok := int(b.get_meta(BossPilsalAnswer.OK, 0)) + int(b.get_meta(BossBreakCheck.OK, 0)) + int(b.get_meta(PilsalCounterAnswer.OKS, 0))
	var bad := int(b.get_meta(BossPilsalAnswer.FAIL, 0)) + int(b.get_meta(BossBreakCheck.FAIL, 0)) \
		+ int(b.get_meta(PilsalCounterAnswer.MISSES, 0)) + int(b.get_meta(PilsalCounterAnswer.FOOLS, 0))
	return [ok, bad]


static func _gauge(b: Enemy) -> float:
	return snappedf(b.poise.gauge / b.poise.gauge_max, 0.01) if b.poise and b.poise.gauge_max > 0.0 else -1.0


## 지금 대장이 겪는 일 (까닭 후보, 센 것부터).
static func _now(b: Enemy) -> String:
	if b.health == null or b.health.is_dead():
		return "death"
	if b.has_meta(BossPhases.PENDING) or b.phase_invuln > 0.0:
		return "phase"
	if b.has_meta(BossFrenzy.PENDING) or BossFrenzyRoar.roaring(b):
		return "enrage"
	if b.is_stunned():
		return "stagger"
	return ""


static func tick(boss: Enemy, now: float) -> void:
	if c.is_empty():
		return
	var alive := boss != null and is_instance_valid(boss)
	var big := false
	if alive:
		var obj := BossPilsalAnswer.answering(boss) and not boss.has_meta(BossPilsalAnswer.SMALL)
		big = obj or BossBreakCheck.checking(boss) or PilsalCounterAnswer.on(boss)
	if big and not _open:
		c["n"] += 1
		_at = now
		_len = float(boss.get_meta(BossPilsalAnswer.UNTIL, now)) - now
		var v := _verdicts(boss)
		_ok0 = v[0]
		_bad0 = v[1]
		_g0 = _gauge(boss)
		_s0 = boss.poise.staggers if boss.poise else 0
		_seen = {}
	if alive and (big or _open):
		var w := _now(boss)
		if w != "":
			_seen[w] = true
		_last = {"hp": snappedf(float(boss.health.current) / maxf(boss.health.max, 1), 0.01) if boss.health else 0.0, "g": _gauge(boss),
			"st": (boss.poise.staggers if boss.poise else 0) - _s0, "a": int(boss.attack.state) if boss.attack else -1, "v": _verdicts(boss)}
	if _open and not big:
		_close(now, alive)
	_open = big


static func _close(now: float, alive: bool) -> void:
	var v: Array = _last.get("v", [0, 0])
	var st := int(_last.get("st", 0))
	c["stag_in"] += 1 if st > 0 else 0
	if int(v[0]) > _ok0 or int(v[1]) > _bad0:
		c["ok" if int(v[0]) > _ok0 else "fail"] += 1
		return
	var why := "death" if not alive else ""
	for k: String in ["death", "phase", "enrage", "stagger"]:
		if why == "" and _seen.has(k):
			why = k
	if why == "":
		why = "other"
	c["cut"] += 1
	c["why"][why] = int(c["why"].get(why, 0)) + 1
	cuts.append([snappedf(now - _at, 0.01), snappedf(_len, 0.01), why, _last.get("hp", 0.0), _g0, _last.get("g", -1.0), st, _last.get("a", -1)])


static func report() -> Dictionary:
	var d := c.duplicate(true)
	d["cuts"] = cuts
	d["open_end"] = _open  # 판이 끝날 때 창이 열려 있었음 (영웅이 쓰러짐 등, cut 아님)
	return d
