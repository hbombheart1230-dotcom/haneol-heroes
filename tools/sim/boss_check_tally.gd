class_name BossCheckTally
extends RefCounted
## 필살 앞 셈이 무엇으로 깎였나 (갈다합 셈 성공 90~100% 원인 찾기, 메인 12-14). 읽기만 한다: BossBreak.probe에 걸어
## 셈 동안 게이지에 실제로 더한 몫을 출처별로 모으고, 셈 하나가 끝날 때 한 줄로 남긴다 (판 끝에 print).
## 줄: [boss-check] <영웅> seed <s> miss <m> #<i> <ok|fail|cancel> t <셈 끝까지 초> pg <그로기 끝에서 셈 시작까지 초, 없으면 -1>
##   rest <셈 동안 그로기 뒤 쉼(깎기 0) 초> stun <셈 동안 우두머리 묶인 초> gmax <게이지 크기/처음> d <셈 시작 거리> | <출처>=<더한 몫>/<배율 전 몫>/<수> ...
## 몫 = 게이지 비율 (1.0 = 한 막대). 배율 전 = check_k·창 배율·우두머리 게이지 배율을 곱하기 전 (셈 배율이 얼마나 키웠나).

var rows: Array[String] = []
var _e: Enemy
var _cur: Dictionary = {}
var _n := 0
var _gmax0 := 0.0
var _groggy_end := -INF
var _was_groggy := false
var _ok0 := 0


## 판 시작: 탐침을 건다 (판마다 새 셈).
func arm() -> void:
	BossBreak.probe = _on_chip


func disarm() -> void:
	if BossBreak.probe == Callable(self, &"_on_chip"):
		BossBreak.probe = Callable()


func _on_chip(e: Enemy, src: StringName, got: float, raw: float) -> void:
	if e != _e or not BossBreakCheck.checking(e):
		return
	if _cur.is_empty():
		_open(e)
	var s: Dictionary = _cur["src"]
	var k := String(src) if src != &"" else "other"
	var row: Array = s.get(k, [0.0, 0.0, 0])
	row[0] += got
	row[1] += raw
	row[2] += 1
	s[k] = row


## 물리 틱 하나 (우두머리 e, 틱 길이 dt).
func tick(e: Enemy, dt: float, p: Player) -> void:
	if e == null or not is_instance_valid(e):
		return
	if e != _e:
		_e = e
		arm()
		_cur = {}
		_gmax0 = e.poise.gauge_max if e.poise else 1.0
	var now := EnemyAttack.now_sec()
	var groggy := e.has_meta(BossFrame.GROGGY) and BossBreak.broken(e)
	if _was_groggy and not groggy:
		_groggy_end = now
	_was_groggy = groggy
	var chk := BossBreakCheck.checking(e)
	if chk and _cur.is_empty():
		_open(e, p)
	if _cur.is_empty():
		return
	if chk:
		if e.has_meta(BossFrame.REST):
			_cur["rest"] = float(_cur["rest"]) + dt
		if e.is_stunned():
			_cur["stun"] = float(_cur["stun"]) + dt
		return
	var ok := int(e.get_meta(BossBreakCheck.OK, 0)) > _ok0
	var fail := int(e.get_meta(BossBreakCheck.FAIL, 0)) > int(_cur["fail0"])
	_close("ok" if ok else ("fail" if fail else "cancel"), now)


func _open(e: Enemy, p: Player = null) -> void:
	var now := EnemyAttack.now_sec()
	_n += 1
	_ok0 = int(e.get_meta(BossBreakCheck.OK, 0))
	_cur = {"i": _n, "t0": now, "pg": now - _groggy_end if _groggy_end > -INF else -1.0, "rest": 0.0, "stun": 0.0,
		"g": e.poise.gauge_max / maxf(_gmax0, 0.001), "fail0": int(e.get_meta(BossBreakCheck.FAIL, 0)),
		"d": e.global_position.distance_to(p.global_position) if p else -1.0, "src": {}}


func _close(res: String, now: float) -> void:
	var parts: Array[String] = []
	var s: Dictionary = _cur["src"]
	var keys := s.keys()
	keys.sort()
	for k: String in keys:
		var r: Array = s[k]
		parts.append("%s=%.3f/%.3f/%d" % [k, r[0], r[1], r[2]])
	rows.append("#%d %s t %.2f pg %.2f rest %.2f stun %.2f gmax %.2f d %.0f | %s" % [_cur["i"], res, now - float(_cur["t0"]), float(_cur["pg"]),
		float(_cur["rest"]), float(_cur["stun"]), float(_cur["g"]), float(_cur["d"]), " ".join(parts)])
	_cur = {}


## 판 끝: 셈 줄들 (열린 셈은 open으로).
func lines(hero: String, seed: int, miss: float) -> String:
	if not _cur.is_empty():
		_close("open", EnemyAttack.now_sec())
	disarm()
	var out: Array[String] = []
	for r in rows:
		out.append("[boss-check] %s seed %d miss %d %s" % [hero, seed, roundi(miss * 100.0), r])
	return "\n".join(out)
