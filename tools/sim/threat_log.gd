class_name ThreatLog
extends RefCounted
## 적장 위협·박자 측정 (자동 조작 전용, 읽기만 — 게임 값은 그대로; 위협 분석 세션 12-09).
##   HH_AP_THREAT=1 이면 판마다 [vs-threat] 한 줄 (JSON).
## 적장 = 정예(is_elite)·중장(boss_feel)·대장(is_boss). 등급 이름은 TellLog.tier와 같음.
## 공격 하나 = WINDUP에 들어간 순간부터. 맞힘 = 그 적장이 src인 hurt 신호 (HitLog.src).
## 시간 몫 (적장별 틱): 예고·회복·기절(묶임·얼음)·준비 중 걷기·준비 중 서 있기. 준비 중 '막힘' = 쿨다운 0·사거리 안인데 안 침,
## 그중 '상한 막힘' = 동시 예고 상한(EnemyAttack.max_concurrent) 때문 (bypass_cap·volley 아님).

const TIERS := ["grunt", "elite", "mid", "boss"]
const LOW := 0.4

var on := OS.get_environment("HH_AP_THREAT") == "1"
var now := 0.0
var _p: Player
var _last := {}  # 적 → 지난 틱 공격 상태
var _cur := {}  # 적 → 지금 예고 기록 (Array, 아래 A_*)
var _prev := {}  # 적 → 바로 앞 끝난 기록 (회복 중 맞힘 붙이기)
var _cmd := {}  # 적 → 시간 몫 Dictionary
var atk: Array = []  # 끝난(또는 진행) 예고 기록
var dmg := {"grunt": 0, "elite": 0, "mid": 0, "boss": 0, "other": 0}
var hits := {"grunt": 0, "elite": 0, "mid": 0, "boss": 0, "other": 0}
var dmg_boss := {"grunt": 0, "elite": 0, "mid": 0, "boss": 0, "other": 0}  # 우두머리전만
var contact := {"elite": 0, "mid": 0, "boss": 0}  # 적장 몸통 닿기 피해
var light := 0
var cause := {}  # '기타' 피해 원인 이름 (HitLog.last) → 피해
var low := {"pre": 0.0, "w3": 0.0, "boss": 0.0}
var tt := {"pre": 0.0, "w3": 0.0, "boss": 0.0}
var hp_min := 1.0
var hp_min_boss := 1.0
var wave := ""
var _dash_end := -9.0
var _was_dash := false
var dash_punish := 0  # 내닫기 끝 0.6초 안에 적장에게 맞음
var dashes := 0
var _inv_end := -9.0
var _was_inv := false
var inv_punish := 0  # 피하기 무적이 풀린 뒤 0.6초 안에 적장에게 맞음 (12-10)
var invs := 0  # 무적이 풀린 횟수
## 적장끼리 겹침 (12-10 몰매): 적장 둘 이상이 영웅 500 안일 때 틀마다 가장 가까운 두 적장 몸 사이 틈(px, 몸 반지름 뺌).
var sp_sum := 0.0
var sp_n := 0
var sp_over := 0.0  # 몸이 겹친(틈 < 0) 초
var strikes := 0  # 적장 치기 (예고 끝)
var co_strikes := 0  # 다른 적장 치기와 0.2초 안
var _last_strike := -9.0
var cmd_hits := 0
var pile := 0  # 적장 맞음이 다른 적장 맞음과 0.4초 안 (몰매)
var _last_cmd_hit := -9.0
## 예고 기록 칸
enum { A_T, A_TIER, A_ID, A_KIND, A_WU, A_DMG, A_R, A_ANG, A_LEN, A_WID, A_REC, A_CD, A_CHAIN, A_DIST, A_ON, A_GW, A_GN, A_DASH, A_HIT, A_HDMG, A_WAVE, A_FOL, A_CTR, A_PH, A_ACT }


func start(p: Player) -> void:
	if not on or _p == p:
		return
	_p = p
	p.hurt.connect(_on_hurt)
	p.light_hurt.connect(func(a: int) -> void: light += a)


static func tier(e: Enemy) -> String:
	if e.data == null:
		return "grunt"
	if e.data.is_boss:
		return "boss"
	if e.data.boss_feel != null:
		return "mid"
	return "elite" if e.data.is_elite else "grunt"


func _tier(e: Object) -> String:
	return tier(e as Enemy) if e is Enemy else "other"


func _on_hurt(amount: int) -> void:
	var src: Object = _p.hit_log.src
	var tr := _tier(src) if is_instance_valid(src) else "other"
	dmg[tr] += amount
	hits[tr] += 1
	if tr == "other":
		var ck := String(_p.hit_log.last) + ("@boss" if wave == "boss" else "")
		cause[ck] = int(cause.get(ck, 0)) + amount
	if wave == "boss":
		dmg_boss[tr] += amount
	if tr == "grunt" or tr == "other":
		return
	cmd_hits += 1
	if now - _last_cmd_hit <= 0.4 and src != _p.get_meta(&"tl_last_cmd", null):
		pile += 1
	_last_cmd_hit = now
	_p.set_meta(&"tl_last_cmd", src)
	if String(_p.hit_log.last) == "contact" and not _cur.has(src) and not _prev.has(src):
		contact[tr] += amount
		return
	var rec: Array = _cur.get(src, _prev.get(src, []))
	if rec.is_empty():
		contact[tr] += amount
		return
	rec[A_HIT] = int(rec[A_HIT]) + 1
	rec[A_HDMG] = int(rec[A_HDMG]) + amount
	if now - _dash_end < 0.6:
		dash_punish += 1
	if now - _inv_end < 0.6:
		inv_punish += 1


func tick(wv: String, list: Array, p: Player) -> void:
	if not on or p == null or not is_instance_valid(p):
		return
	start(p)
	wave = wv
	var dt := 1.0 / 60.0
	now += dt
	var grp := "boss" if wv == "boss" else ("w3" if wv == "w3" else "pre")
	tt[grp] += dt
	var f := float(p.health.current) / maxf(float(p.health.max), 1.0)
	if f < LOW:
		low[grp] += dt
	hp_min = minf(hp_min, f)
	if wv == "boss":
		hp_min_boss = minf(hp_min_boss, f)
	var dash := p.is_dashing()
	if dash and not _was_dash:
		dashes += 1
		for e in _cur:
			(_cur[e] as Array)[A_DASH] = 1
	if _was_dash and not dash:
		_dash_end = now
	_was_dash = dash
	var inv := p.skill_invuln_left() > 0.0
	if _was_inv and not inv:
		_inv_end = now
		invs += 1
	_was_inv = inv
	var pp := p.global_position
	var gw := 0
	var gn := 0
	for e: Enemy in list:
		if not is_instance_valid(e) or e.attack == null or e.data == null:
			continue
		if tier(e) == "grunt":
			if e.attack.state == EnemyAttack.State.WINDUP:
				gw += 1
			if e.global_position.distance_to(pp) < 220.0:
				gn += 1
	var cs: Array[Enemy] = []
	for e: Enemy in list:
		if is_instance_valid(e) and e.data and tier(e) != "grunt" and e.global_position.distance_to(pp) < 500.0:
			cs.append(e)
	if cs.size() >= 2:
		var best := INF
		for i in cs.size():
			for j in range(i + 1, cs.size()):
				best = minf(best, cs[i].global_position.distance_to(cs[j].global_position) - cs[i].body_radius * cs[i].size_mult - cs[j].body_radius * cs[j].size_mult)
		sp_sum += best
		sp_n += 1
		if best < 0.0:
			sp_over += dt
	for e: Enemy in list:
		if not is_instance_valid(e) or e.attack == null or e.data == null:
			continue
		var tr := tier(e)
		if tr == "grunt":
			continue
		if e.attack.state == EnemyAttack.State.RECOVER and int(_last.get(e, -1)) == EnemyAttack.State.WINDUP:
			strikes += 1
			if now - _last_strike <= 0.2:
				co_strikes += 1
			_last_strike = now
		_time(e, tr, pp, dt)
		var st: int = e.attack.state
		var was: int = int(_last.get(e, -1))
		if st == EnemyAttack.State.WINDUP and was != EnemyAttack.State.WINDUP:
			_begin(e, tr, pp, gw, gn, wv)
		elif st != EnemyAttack.State.WINDUP and was == EnemyAttack.State.WINDUP and _cur.has(e):
			_prev[e] = _cur[e]
			_cur.erase(e)
		elif st == EnemyAttack.State.READY and was == EnemyAttack.State.RECOVER and _prev.has(e):
			var r: Array = _prev[e]
			r[A_ACT] = snappedf(now - float(r[A_T]), 0.01)  # 예고 시작 → 회복 끝
		_last[e] = st
	for e in _prev.keys():
		if not is_instance_valid(e) or now - float((_prev[e] as Array)[A_T]) > 6.0:
			_prev.erase(e)


func _begin(e: Enemy, tr: String, pp: Vector2, gw: int, gn: int, wv: String) -> void:
	var a: EnemyAttack = e.attack
	var d: EnemyAttackData = a.data
	var id := e.data.id if e.data.id != &"" else StringName(e.data.resource_path.get_file().get_basename())
	var rec := [snappedf(now, 0.01), tr, String(id), int(d.kind), snappedf(a._windup_total + maxf(a.late_hold, 0.0), 0.01),
		roundi(d.damage * e.damage_mult()), roundi(d.radius), roundi(d.angle_degrees), roundi(d.length), roundi(d.width),
		snappedf(d.recovery, 0.01), snappedf(d.cooldown, 0.01), 1 if a._chain_hit else 0, roundi(e.global_position.distance_to(pp)),
		1 if VsTally.on_screen(e.global_position, pp) else 0, gw, gn, 0, 0, 0, wv, 1 if d.follow_up else 0,
		1 if d.counter_cue else 0, e.phase_index, 0.0]
	_cur[e] = rec
	atk.append(rec)
	var c: Dictionary = _cmd[e]
	(c["seq"] as Array).append("%d:%d:%d" % [int(d.kind), roundi(d.radius), roundi(d.windup * 100)])


func _time(e: Enemy, tr: String, pp: Vector2, dt: float) -> void:
	if not _cmd.has(e):
		_cmd[e] = {"tier": tr, "id": String(e.data.id), "wave": wave, "born": snappedf(now, 0.1), "t": 0.0, "wu": 0.0, "rec": 0.0,
			"dis": 0.0, "walk": 0.0, "idle": 0.0, "held": 0.0, "cap": 0.0, "off": 0.0, "dist": 0.0, "seq": [], "hp": e.data.max_hp}
	var c: Dictionary = _cmd[e]
	c["t"] += dt
	var a: EnemyAttack = e.attack
	var dist := e.global_position.distance_to(pp)
	c["dist"] += dist * dt
	if not VsTally.on_screen(e.global_position, pp):
		c["off"] += dt
	if e.is_stunned() or e.is_frozen():
		c["dis"] += dt
	elif a.state == EnemyAttack.State.WINDUP:
		c["wu"] += dt
	elif a.state == EnemyAttack.State.RECOVER:
		c["rec"] += dt
	else:
		if e.velocity.length() > 8.0:
			c["walk"] += dt
		else:
			c["idle"] += dt
		if a._cooldown <= 0.0 and a.data and dist <= a.data.trigger_range:
			c["held"] += dt
			if not a.data.bypass_cap and not a.data.volley and EnemyAttack.active_windups + WindupReserve.slots() >= EnemyAttack.max_concurrent:
				c["cap"] += dt


## 끝 줄: 큰 JSON 한 덩이 대신 줄 여럿 (예고 하나·적장 하나마다 한 줄, 요약은 작은 JSON) — 한 덩이 stringify 뒤 메모리가 5GB로 터진 판이 있었음 (12-09).
func line(stage: String, miss: float, s: int, total_t: float, result: String, max_hp: int) -> String:
	var tag := "game %s miss %d%% seed %d" % [stage, roundi(miss * 100.0), s]
	print("[vs-threat-n] %s: atk %d cmd %d" % [tag, atk.size(), _cmd.size()])
	for rec: Array in atk:
		var parts := PackedStringArray()
		for v in rec:
			parts.append(("\"%s\"" % v) if v is String else str(v))
		print("[vs-threat-atk] %s: [%s]" % [tag, ",".join(parts)])
	for e in _cmd.keys():
		var c: Dictionary = _cmd[e]
		var parts := PackedStringArray()
		for k in ["t", "wu", "rec", "dis", "walk", "idle", "held", "cap", "off", "dist"]:
			parts.append("\"%s\":%.2f" % [k, float(c[k])])
		var seq := PackedStringArray()
		for x in (c["seq"] as Array):
			seq.append("\"%s\"" % x)
		print("[vs-threat-cmd] %s: {\"tier\":\"%s\",\"id\":\"%s\",\"wave\":\"%s\",\"hp\":%d,%s,\"seq\":[%s]}" % [tag, c["tier"], c["id"], c["wave"], int(c["hp"]), ",".join(parts), ",".join(seq)])
	var out := {"t": snappedf(total_t, 0.1), "res": result, "max_hp": max_hp, "dmg": dmg, "hits": hits, "dmg_boss": dmg_boss,
		"contact": contact, "light": light, "cause": cause, "low": low, "tt": tt, "hp_min": snappedf(hp_min, 0.01), "hp_min_boss": snappedf(hp_min_boss, 0.01),
		"dashes": dashes, "dash_punish": dash_punish, "invs": invs, "inv_punish": inv_punish,
		"sp_sum": snappedf(sp_sum, 0.1), "sp_n": sp_n, "sp_over": snappedf(sp_over, 0.01), "strikes": strikes, "co_strikes": co_strikes, "cmd_hits": cmd_hits, "pile": pile}
	return "[vs-threat] %s: %s" % [tag, JSON.stringify(out)]
