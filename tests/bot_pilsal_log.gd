class_name BotPilsalLog
extends RefCounted
## 큰 필살이 답 창을 다 못 채우고 끝났는지와 그 까닭 (12-23 메인: 시마즈 판의 11%쯤이 그렇게 끝남, 필살 세션은 가득 찬 휘청 셈을 의심). 재기만 한다 (움직임 안 바꿈).
## 큰 창 = BotAnswer와 같은 뜻 (답 물체 창 · 셈 막대 창 · 돌진 반격 창, 작은 필살 빼고).
##  - n: 열린 큰 창 수 · ok/fail: 판정이 난 창 · cut: 판정(답함·못 함) 없이 닫힌 창
##  - why: cut의 까닭별 수 — 창이 닫힌 그 틱의 대장 상태 (astra 12-23 5번: '창 동안 본 적 있음'이 아니라 닫힌 순간):
##      death(쓰러짐) · phase(단계가 넘어가 무적 중) · phase_wait(넘김이 걸려만 있음) · enrage(광폭 걸림·외침) · stagger(기절·띄움) · other(그 순간엔 아무 일도 없음)
##  - cuts: cut마다 [연 지 몇 초, 창 길이, 까닭, 대장 체력 몫, 열 때 휘청 셈 몫, 닫힐 때 휘청 셈 몫, 창 동안 휘청 수, 닫힐 때 공격 상태, 창 동안 본 것들, 창 종류]
##    창 길이: 답 물체 창 = BossPilsalAnswer.UNTIL, 셈 막대 = BossBreakCheck.UNTIL, 돌진 반격 = 답 자료의 time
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
static var _kind := ""
static var _at_close := ""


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
	if b.phase_invuln > 0.0:
		return "phase"  # 단계가 정말 넘어감 (넘김 무적 중) — 넘김이 걸려만 있는 것은 phase_wait (astra 2차)
	if b.has_meta(BossFrenzy.PENDING) or BossFrenzyRoar.roaring(b):
		return "enrage"
	if b.is_stunned():
		return "stagger"
	if b.has_meta(BossPhases.PENDING):
		return "phase_wait"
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
		_kind = "obj" if BossPilsalAnswer.answering(boss) else ("bar" if BossBreakCheck.checking(boss) else "counter")
		var ad := BossPilsalAnswer.data_of(boss)
		_len = window_len(_kind, float(boss.get_meta(BossPilsalAnswer.UNTIL, now)) - now, float(boss.get_meta(BossBreakCheck.UNTIL, now)) - now, ad.time if ad else 0.0)
		var v := _verdicts(boss)
		_ok0 = v[0]
		_bad0 = v[1]
		_g0 = _gauge(boss)
		_s0 = boss.poise.staggers if boss.poise else 0
		_seen = {}
	if alive and (big or _open):
		var w := _now(boss)
		_at_close = w  # 닫히는 틱에도 여기를 지난다 (alive이고 _open) — 그 순간의 상태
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
	var why := cause(alive, _at_close)
	c["cut"] += 1
	c["why"][why] = int(c["why"].get(why, 0)) + 1
	cuts.append([snappedf(now - _at, 0.01), snappedf(_len, 0.01), why, _last.get("hp", 0.0), _g0, _last.get("g", -1.0), st, _last.get("a", -1), _seen.keys(), _kind])


## 순수 (시험용): 창 종류마다 제 길이.
static func window_len(kind: String, obj_left: float, bar_left: float, counter_time: float) -> float:
	return obj_left if kind == "obj" else (bar_left if kind == "bar" else counter_time)


## 순수 (시험용): 닫힌 순간의 까닭 — 대장이 없으면 death, 아니면 그 틱의 상태, 아무 일도 없었으면 other (앞서 본 것은 까닭이 아니다).
static func cause(alive: bool, at_close: String) -> String:
	if not alive:
		return "death"
	return at_close if at_close != "" else "other"


static func report() -> Dictionary:
	var d := c.duplicate(true)
	d["cuts"] = cuts
	d["open_end"] = _open  # 판이 끝날 때 창이 열려 있었음 (영웅이 쓰러짐 등, cut 아님)
	return d
