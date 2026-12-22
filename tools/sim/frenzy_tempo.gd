class_name FrenzyTempo
extends RefCounted
## 광폭 전/뒤 박자 (12-22 메인 '보통과 광폭이 비슷하게 느껴진다', 읽기만): 진짜 게임 판 우두머리를 틱마다 보고
## 광폭 전(pre)·광폭 뒤(frenzy, 외침 끝난 뒤) 따로 센다. TellGap(시마즈 시안 12-22)의 시간 나누기를 넓힘.
##  - 공격 = 새 예고 (windup_serial 바뀜), 친 수 = attack.strikes 늘어남. 필살(큰 박자) 동안은 따로 (공격 수에 안 넣음).
##  - 예고 길이 = 한 예고가 WINDUP에 있던 시간. 쉼 = 회복이 끝난 뒤(READY) 다음 예고까지, 묶인 시간은 뺌.
##  - 걷기 = 묶이지 않고 예고·회복도 아닐 때 실제로 옮긴 거리 / 시간 (전체 평균과 움직인 틱만 평균), 그때 move_speed도.
##  - 묶임 나누기: 그로기(무력화)·기절·얼음(맞아 멈춤·공중)·필살·붙잡힘(hold)·외침. 막는 상태(군기 살아 있음)는 움직이며 겹치므로 따로 몫.

var boss: Enemy = null
var t := {"pre": {}, "frenzy": {}}
var frenzy_at := -1.0  ## 광폭이 켜진 판 시각 (외침 시작)
var roar_end := -1.0
var boss_at := -1.0
var now := 0.0
var end_at := 0.0  ## 우두머리가 마지막으로 살아 있던 시각
var line_hp := -1.0  ## 뽑은 광폭 문턱
var hp_at_frenzy := -1.0
var hp_after_roar := -1.0
var _serial := -1
var _strikes := -1
var _wind_from := -1.0
var _ready_run := 0.0
var _pos := Vector2.ZERO
var _pat := {"pre": Vector2.ZERO, "frenzy": Vector2.ZERO}  ## 공격 목록 예고 평균·move_speed (데이터가 실제로 바뀌었나)


func _add(key: String, k: String, v: float) -> void:
	t[key][k] = float(t[key].get(k, 0.0)) + v


func tick(list: Array, p: Player, dt: float) -> void:
	now += dt
	if boss == null or not is_instance_valid(boss):
		boss = null
		for e: Enemy in list:
			if e.data and e.data.is_boss and e.attack:
				boss = e
				boss_at = now
				_pos = e.global_position
				_serial = e.attack.windup_serial
				_strikes = e.attack.strikes
		return
	if boss.health == null or boss.health.is_dead() or p == null:
		return
	var b := boss
	var a := b.attack
	end_at = now
	var fr := BossFrenzy.on(b)
	if fr and frenzy_at < 0.0:
		frenzy_at = now
		hp_at_frenzy = b.health.percent()
		line_hp = FrenzyRoll.line(b) if FrenzyRoll.applies(b) else -1.0
	var roar := fr and (BossFrenzyRoar.roaring(b) or b.has_meta(BossFrenzy.PENDING))
	if fr and not roar and roar_end < 0.0:
		roar_end = now
		hp_after_roar = b.health.percent()
	var key := "frenzy" if fr and not roar else "pre"
	var moved := b.global_position.distance_to(_pos)
	_pos = b.global_position
	if roar:
		_add("frenzy", "roar", dt)
		_serial = a.windup_serial
		_strikes = a.strikes
		_wind_from = -1.0
		_ready_run = 0.0
		return
	_add(key, "sec", dt)
	var why := _tied(b)
	if why != "":
		_add(key, why, dt)
	var f := BossFrame.of(b)
	if f and BossFrame.guard(b, f) < 1.0:
		_add(key, "guarded", dt)
	if a.strikes > _strikes and why != "big":
		_add(key, "strikes", a.strikes - _strikes)
	_strikes = a.strikes
	if a.windup_serial != _serial:
		_serial = a.windup_serial
		if why != "big":
			_add(key, "attacks", 1)
			_add(key, "gap_sum", _ready_run)
			_add(key, "gap_n", 1)
		_ready_run = 0.0
		_wind_from = now if why != "big" else -1.0
	elif a.state != EnemyAttack.State.WINDUP and _wind_from >= 0.0:
		_add(key, "wind_sum", now - _wind_from)
		_add(key, "wind_n", 1)
		_wind_from = -1.0
	if a.state == EnemyAttack.State.READY and why == "":
		_ready_run += dt
		_add(key, "free", dt)
		_add(key, "walk_px", moved)
		_add(key, "speed_x_dt", b.move_speed * dt)
		if moved > 3.0 * dt:  # 초당 3px 넘게 움직인 틱
			_add(key, "moving", dt)
			_add(key, "moving_px", moved)
	var pats: Array = a.patterns if not a.patterns.is_empty() else [a.data]
	var w := 0.0
	for x in pats:
		w += (x as EnemyAttackData).windup if x else 0.0
	_pat[key] = Vector2(w / maxf(pats.size(), 1.0), b.move_speed)


## 묶인 까닭 (없으면 ""): 그로기 > 기절 > 얼음 > 필살 > 붙잡힘.
static func _tied(b: Enemy) -> String:
	if BossBreak.broken(b):
		return "groggy"
	if b.is_stunned():
		return "stun"
	if b.is_frozen():
		return "frozen"
	if BossBigBeat.active(b):
		return "big"
	if b.attack.hold_left > 0.0:
		return "hold"
	return ""


func _per(key: String) -> Dictionary:
	var d: Dictionary = t[key]
	var sec := float(d.get("sec", 0.0))
	var g := func(k: String) -> float: return float(d.get(k, 0.0))
	return {"sec": snappedf(sec, 0.1), "atk10": snappedf(g.call("attacks") * 10.0 / maxf(sec, 0.01), 0.01),
		"hit10": snappedf(g.call("strikes") * 10.0 / maxf(sec, 0.01), 0.01),
		"gap": snappedf(g.call("gap_sum") / maxf(g.call("gap_n"), 1.0), 0.01), "wind": snappedf(g.call("wind_sum") / maxf(g.call("wind_n"), 1.0), 0.01),
		"walk": snappedf(g.call("walk_px") / maxf(g.call("free"), 0.01), 1.0), "walk_moving": snappedf(g.call("moving_px") / maxf(g.call("moving"), 0.01), 1.0),
		"move_speed": snappedf(g.call("speed_x_dt") / maxf(g.call("free"), 0.01), 1.0),
		"stun": _sh(d, "stun", sec), "groggy": _sh(d, "groggy", sec), "frozen": _sh(d, "frozen", sec), "hold": _sh(d, "hold", sec),
		"big": _sh(d, "big", sec), "guarded": _sh(d, "guarded", sec), "roar_s": snappedf(g.call("roar"), 0.1),
		"pat_windup": snappedf(float(_pat[key].x), 0.01), "pat_move": snappedf(float(_pat[key].y), 1.0)}


static func _sh(d: Dictionary, k: String, sec: float) -> float:
	return snappedf(float(d.get(k, 0.0)) / maxf(sec, 0.01), 0.001)


## 한 판 한 줄 [frenzy-tempo] (JSON).
func line(stage: String, hero: String, seed_no: int, result: String, start_hp: String) -> String:
	var fight := end_at - boss_at if boss_at >= 0.0 else 0.0
	var fr_s := end_at - roar_end if roar_end >= 0.0 else 0.0
	return "[frenzy-tempo] %s" % JSON.stringify({"stage": stage, "hero": hero, "seed": seed_no, "result": result, "start_hp": start_hp,
		"boss": String(boss.data.id) if boss and is_instance_valid(boss) and boss.data else "?", "fight_s": snappedf(fight, 0.1),
		"reached": frenzy_at >= 0.0, "line": snappedf(line_hp, 0.01), "hp_at": snappedf(hp_at_frenzy, 0.01), "hp_after": snappedf(hp_after_roar, 0.01),
		"frenzy_s": snappedf(fr_s, 0.1), "pre": _per("pre"), "frenzy": _per("frenzy")})
