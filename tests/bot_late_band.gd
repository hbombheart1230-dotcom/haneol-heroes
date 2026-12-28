class_name BotLateBand
extends RefCounted
## 줄이 친 뒤에도 남아 있는 표시(양옆 띠 따위)를 본다 (12-28 오시와케 어려움: 띠를 줄 0.6초 뒤로 늦춘 것을 재려고).
## 앞 봇은 예고 중(WINDUP)인 공격만 봐서, 줄이 치는 틀에 그 공격과 함께 바닥에 남은 띠까지 잊었다.
## 켜면: 그 예고를 놓치지 않은 사람만, 띠 안에 든 때부터 제 반응(그 예고에 굴린 delay)이 지나야 알고 비킨다. 앞 예고를 아직 못 알아챘으면 그때까지도 모른다.
##  비키기는 다른 예고와 같은 버릇: 걷는 사람은 걸어서 될 때 걷고, 아니면 제 때(dash_at)에 튕긴다. 나온 뒤 밖에서 기다리는 손(wait_out)은 터질 때까지 안 들어간다.
## 새 상수·새로 재는 솜씨는 없다. 난수는 BotRng를 예고 번호로만 (차례가 안 밀린다). 저 혼자 떨어지는 표시(drop)는 안 본다.
## HH_BOT_LATEBAND=1에서만. 비면 앞 봇 그대로.

static var ON: bool = BotVersion.ask("HH_BOT_LATEBAND") == "1"
## in 남은 띠 안에 든 수 · late 알아채기 전에 터졌거나 놓침 · walk·dash 비킨 길 · out 터지기 전에 나온 수 · wait 밖에서 기다린 틱
static var c := {}
static var _told := {}  ## 적 인스턴스 id → 그 적의 마지막 예고 정보 (BotEyes의 것 그대로)
static var _marks := {}  ## 적 인스턴스 id → 이 틱에 바닥에 있는 그 적의 표시들
static var _in := {}  ## 적 인스턴스 id → 지금 띠에 든 일


static func reset() -> void:
	c = {"in": 0, "late": 0, "walk": 0, "dash": 0, "out": 0, "wait": 0}
	_told.clear()
	_marks.clear()
	_in.clear()


## 매 틱 (BotEyes.update 바로 뒤): 예고 정보를 붙들어 두고, 표시 안에 든 때를 적는다. 다른 일로 바쁜 틱에도 본다.
static func watch(p: Player, list: Array, now: float) -> void:
	if not ON:
		return
	if c.is_empty():
		reset()
	_marks = marks_by_owner(list)
	for a: EnemyAttack in BotEyes._info:
		var inf: Dictionary = BotEyes._info[a]
		if is_instance_valid(inf["e"]) and left_marks(inf["e"]).is_empty():  # 띠가 남은 동안 새 예고가 서도 띠는 앞 예고의 것
			_told[(inf["e"] as Enemy).get_instance_id()] = inf
	for id: int in _in.keys():
		if not _marks.has(id):
			_close(id)
	for id: int in _marks:
		var left := left_of(_marks[id])
		var inside := _covers(left if not left.is_empty() else _marks[id], p.global_position)
		if not _in.has(id) or bool(_in[id]["was"]) != inside:
			var old: Dictionary = _in.get(id, {})
			_in[id] = {"was": inside, "since": now, "plan": String(old.get("plan", "")), "counted": bool(old.get("counted", false)), "acted": bool(old.get("acted", false))}
		if inside and not left.is_empty() and not bool(_in[id]["counted"]):
			_in[id]["counted"] = true
			c["in"] += 1


## 적마다 바닥에 있는 표시 (저 혼자 떨어지는 것 빼고). 자식은 한 번만 훑는다.
static func marks_by_owner(list: Array) -> Dictionary:
	var out := {}
	var host := (list[0] as Enemy).get_parent() if not list.is_empty() else null
	for n in host.get_children() if host else []:
		var m := n as BossMark
		if m and not m.struck and m._fuse <= 0.0 and is_instance_valid(m.source) and list.has(m.source):
			var id := m.source.get_instance_id()
			if not out.has(id):
				out[id] = []
			out[id].append(m)
	return out


## 순수: 주 공격은 쳤고 아직 안 터진 것만.
static func left_of(marks: Array) -> Array:
	return marks.filter(func(m: BossMark) -> bool: return m._fire_left >= 0.0)


static func left_marks(e: Enemy) -> Array:
	return left_of(_marks.get(e.get_instance_id(), []))


## 손이 빈 틱: "walk"·"dash" 이 틱에 움직임, "hold" 때를 기다리거나 밖에서 기다림, "" 할 일 없음.
static func tick(bot: StageSim, list: Array, seen: Array, now: float) -> String:
	if not ON:
		return ""
	var p := bot.player
	var stay := false
	for e: Enemy in list:
		var id := e.get_instance_id()
		if not _told.has(id) or not _in.has(id):
			continue
		var marks := left_marks(e)
		var inf: Dictionary = _told[id]
		var me: Dictionary = _in[id]
		if marks.is_empty() or bool(inf["missed"]):
			continue
		if not bool(me["was"]):
			stay = stay or (BotHands.b("wait_out") and now >= float(inf["notice"]) and (bool(me["acted"]) or String(inf["plan"]) in ["walk", "dashed", "now"]))
			continue
		if now < maxf(float(inf["notice"]), float(me["since"]) + float(inf["delay"])):
			continue
		var act := _leave(p, inf, me, marks, others(seen, now))
		if act == "hold":
			stay = true
		elif act != "":
			return act
	if stay:
		c["wait"] += 1
	return "hold" if stay else ""


## 함께 피할 알아챈 예고들.
static func others(seen: Array, now: float) -> Array:
	return seen.filter(func(x: Dictionary) -> bool: return not BotPose.guessing(x, now)).map(func(x: Dictionary) -> EnemyAttack: return x["a"])


static func _leave(p: Player, inf: Dictionary, me: Dictionary, marks: Array, tells: Array) -> String:
	var pos := p.global_position
	var left := BotThumb.left_of(inf, soonest(marks, pos))
	var w := way_out(p, pos, marks, tells)
	if String(me["plan"]) == "":
		var need := BotWalkOut.need_time(float(w["dist"]), p.move_speed * p.press_walk_mult * BotThumb.walk_guess(inf), p.move_accel_time, p._swing_left, p._swing_mult)
		me["plan"] = "walk" if bool(w["ok"]) and not p.walk_locked and BotThumb.walks(inf) and left - need >= BotWalkOut.SAFETY else "dash"
	if String(me["plan"]) == "walk" and (left > BotWalkOut.FALLBACK_T or not p.dash.can_consume()) and bool(w["ok"]):
		_did(me, "walk")
		p.set_move_input(w["dir"])
		return "walk"
	if p.dash.can_consume():
		if String(me["plan"]) == "dash" and BotHands.s("dash_at") == "last" and left > BotThumb.dash_line(inf):
			return "hold"
		if BotThumb.fumble(inf, EnemyAttack.now_sec()):
			return "hold"
		var dir := dash_dir(p, pos, marks, tells, w["dir"])
		var err := BotRng.range_f(&"late_aim", inf["serial"], -BotHands.f("aim_err"), BotHands.f("aim_err"))
		if BotSight.dash(p, dir.rotated(deg_to_rad(err))):
			_did(me, "dash")
			return "dash"
		return "hold"
	if not bool(w["ok"]):
		return ""
	_did(me, "walk")  # 내닫기가 없으면 걸어서라도
	p.set_move_input(w["dir"])
	return "walk"


## 지금 밟은 표시 가운데 가장 먼저 터질 것까지 (초).
static func soonest(marks: Array, pos: Vector2) -> float:
	var t := INF
	for m: BossMark in marks:
		if m.contains(pos):
			t = minf(t, m.time_left())
	return t


## 걸어 나갈 가장 가까운 곳 (BotWalkOut.find와 같은 눈금): 남은 표시·알아챈 예고 밖이고 걸을 수 있는 자리.
static func way_out(p: Player, pos: Vector2, marks: Array, tells: Array) -> Dictionary:
	var best := {"ok": false, "dist": INF, "dir": Vector2.ZERO}
	for i in BotWalkOut.DIRS:
		var u := Vector2.RIGHT.rotated(TAU * i / BotWalkOut.DIRS)
		var k := BotWalkOut.STEP
		while k <= BotWalkOut.MAX_DIST and k < float(best["dist"]):
			var q := pos + u * (k + BotWalkOut.MARGIN)
			if not _covers(marks, pos + u * k) and _clear(p, q, marks, tells):
				best = {"ok": true, "dist": k, "dir": u}
				break
			k += BotWalkOut.STEP
	return best


## 내닫을 쪽: 내닫아 설 자리가 비는 방향 가운데 걸어 나갈 쪽에 가장 가까운 것. 없으면 걸어 나갈 쪽 (그것도 없으면 띠 옆).
static func dash_dir(p: Player, pos: Vector2, marks: Array, tells: Array, want: Vector2) -> Vector2:
	var toward := want if want != Vector2.ZERO else BotDecision._mark_escape(marks, pos, Vector2.RIGHT)
	var best := toward
	var off := INF
	for i in BotWalkOut.DIRS:
		var u := Vector2.RIGHT.rotated(TAU * i / BotWalkOut.DIRS)
		if absf(u.angle_to(toward)) < off - 0.001 and _clear(p, pos + u * p.dash_distance, marks, tells):
			off = absf(u.angle_to(toward))
			best = u
	return best


static func _clear(p: Player, q: Vector2, marks: Array, tells: Array) -> bool:
	return not _covers(marks, q) and not BotWalkOut._in_any(tells, q) and SimFloor.walkable(p, q)


static func _covers(marks: Array, q: Vector2) -> bool:
	return SimDodge._in_marks(marks, q)


static func _did(me: Dictionary, key: String) -> void:
	if not bool(me.get("did_" + key, false)):
		me["did_" + key] = true
		me["acted"] = true
		c[key] += 1


## 그 적의 표시가 다 끝났다: 나왔나, 못 비켰나.
static func _close(id: int) -> void:
	if not _in.has(id):
		return
	if bool(_in[id]["counted"]):
		c["late" if bool(_in[id]["was"]) else "out"] += 1
	_in.erase(id)
