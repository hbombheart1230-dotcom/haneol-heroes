class_name WindupAudit
extends RefCounted
## 예고 길이 뜯어보기 (12-22 광폭 박자, 읽기만): 우두머리 예고 하나마다 광폭 전(pre)·광폭 뒤(frenzy, 외침 끝난 뒤)로
## 공격 이름(BossMoveTally.key_of)별로 셈한다 — 데이터 예고(a.data.windup) / 난이도 보이기(TellShowData) / 시작 때 실제 타이머
## (_windup_total: 처음 쓰기 더함·내닫기 읽기 포함) / 실제로 WINDUP에 있던 시간, 그 가운데 멈춤(얼음·기절·그로기)·늦게 치기(_holding).
## 필살(큰 박자) 예고는 이름 앞에 big:.
## 쉼 까닭 (gaps): 준비(READY)·묶이지 않은 틱마다 시작을 막은 첫 문 — cd(쿨) / far(거리) / cap(동시 예고 상한) /
## start(따라붙기·화면 밖·무리 상한) / defer(큰 한 방 미루기·못 읽는 수) / walk(걸어 들어가는 중, 문은 다 열림) / hop(뛰는 중) / hold.

var boss: Enemy = null
var rows := {}  ## "pre|이름" → 합계 사전
var _serial := -1
var _cur: Dictionary = {}
var gaps := {"pre": {}, "frenzy": {}}


func tick(b: Enemy, dt: float) -> void:
	if b == null or not is_instance_valid(b) or b.attack == null or b.health == null or b.health.is_dead():
		_close()
		return
	boss = b
	var a := b.attack
	var fr := BossFrenzy.on(b)
	var roar := fr and (BossFrenzyRoar.roaring(b) or b.has_meta(BossFrenzy.PENDING))
	if a.windup_serial != _serial:
		_close()
		_serial = a.windup_serial
		if a.state == EnemyAttack.State.WINDUP and a.data and not roar:
			var key := "frenzy" if fr else "pre"
			var big := BossBigBeat.active(b)
			_cur = {"k": "%s|%s%s" % [key, "big:" if big else "", BossMoveTally.key_of(a.data)], "data": a.data.windup,
				"tell": TellShowData.get_default().windup_for(a.data, a.tell_level), "total": a._windup_total,
				"chain": a._chain_hit, "late": a.late_hold if not a._chain_hit and not a.is_shoot() else 0.0,
				"act": 0.0, "pause": 0.0, "held": 0.0}
	if a.state == EnemyAttack.State.READY and not roar:
		_gap(b, a, "frenzy" if fr else "pre", dt)
	if _cur.is_empty():
		return
	if a.state != EnemyAttack.State.WINDUP:
		_close()
		return
	_cur["act"] += dt
	if b.is_frozen() or b.is_stunned() or BossBreak.broken(b):
		_cur["pause"] += dt
	elif a._holding:
		_cur["held"] += dt


func _gap(b: Enemy, a: EnemyAttack, key: String, dt: float) -> void:
	if b.is_frozen() or b.is_stunned() or BossBreak.broken(b) or BossBigBeat.active(b):
		return
	var p := MetaRef.valid(b.target) as Player
	var why := "walk"
	if b.brain and b.brain.is_hopping():
		why = "hop"  # 뛰는 동안 겨누지 않음 (Enemy.tick hold 0.05, 거인 오이당 12-22)
	elif a.hold_left > 0.0:
		why = "hold"
	elif a._cooldown > 0.0:
		why = "cd"
	elif p and not a._chained and b.global_position.distance_to(p.global_position) > a.data.trigger_range + a._walkup():
		why = "far"
	elif not a.data.bypass_cap and not a.data.volley and EnemyAttack.active_windups + WindupReserve.slots() >= EnemyAttack.max_concurrent:
		why = "cap"
	elif a.start_check.is_valid() and not bool(a.start_check.call(b.global_position)):
		why = "start"
	elif not a._chained and a.big_defer.is_valid() and bool(a.big_defer.call()):
		why = "defer"
	gaps[key][why] = float(gaps[key].get(why, 0.0)) + dt


func _close() -> void:
	if _cur.is_empty():
		return
	var r: Dictionary = rows.get(_cur["k"], {})
	r["n"] = int(r.get("n", 0)) + 1
	for f in ["data", "tell", "total", "late", "act", "pause", "held"]:
		r[f] = float(r.get(f, 0.0)) + float(_cur[f])
	if _cur["chain"]:
		r["chain"] = int(r.get("chain", 0)) + 1
	if float(_cur["total"]) > float(_cur["tell"]) + 0.01:
		r["longer"] = int(r.get("longer", 0)) + 1  # 시작 타이머가 보이기 예고보다 길다 (처음 쓰기 더함·착지 맞춤 읽기)
	elif float(_cur["total"]) < float(_cur["tell"]) - 0.01:
		r["shorter"] = int(r.get("shorter", 0)) + 1  # 내닫기 읽기가 줄임
	rows[_cur["k"]] = r
	_cur = {}


## 판 끝 한 줄 [windup-audit] (JSON): 이름별 합계 (평균은 읽는 쪽에서 n으로 나눔 — 씨앗 합치기 쉽게).
func line(stage: String, seed_no: int) -> String:
	_close()
	var bid := String(boss.data.id) if boss and is_instance_valid(boss) and boss.data else "?"
	return "[windup-audit] %s" % JSON.stringify({"stage": stage, "seed": seed_no, "boss": bid, "rows": rows, "gaps": gaps})
