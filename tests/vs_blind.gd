class_name VsBlind
extends RefCounted
## 졸병에게 '모르게 맞기' 계측 (probe/blind-hits, 색감 세션 2026-12-06 — 사용자 "아직도 모르는 사이에 뚜까맞는 경우가 있는데"). 읽기만 (게임 동작 같음).
## 맞을 때마다 한 줄: 친 적(HitLog.src)·공격 종류·화면 안·예고(바닥·몸짓·소리·길이)·가림·뒤쪽·영웅 상태·동시 맞음, 그리고 사람 봇이 알아챘는지.
## 까닭(맨 앞 맞는 것 하나): contact(몸통 닿기, 예고 없음) · offscreen(예고 내내 화면 밖) · hidden(영웅·다른 적에 가림) · short(봤지만 반응 시간 안 됨)
##   · swarm(0.3초 안에 둘째 이상) · behind(영웅 등 뒤, 바닥 없음) · patch(장판) · seen(보고도 놓침 — 알고 맞음).

## 영웅 그림 반지름 (이 안의 적은 영웅에 가림, 세계 px 짐작).
const UNDER_HERO := 34.0
## 다른 적 그림에 가림 (더 아래(앞)에 그려지는 적이 이 거리 안).
const UNDER_ENEMY := 22.0
const SWARM_T := 0.3

## 적 → 이번(또는 마지막) 예고 기록 {t0, total, vis, vis0, floor, sfx, hid, notice, kind, at}
var rec := {}
var lines: PackedStringArray = []
var _last_hurt := -10.0
var _p: Player
## 줄마다 (까닭, 등급, 줄, 시각) — 장면 녹화(BlindRec).
var on_line: Callable
## 지금 경지 (자동 조작이 틱마다 넣는다).
var level := 1


func tick(list: Array, p: Player, now: float) -> void:
	_p = p
	var cam := p.get_viewport().get_camera_2d()
	var c := cam.get_screen_center_position() if cam else p.global_position
	var half := p.get_viewport_rect().size * 0.5 / (cam.zoom if cam else Vector2.ONE)
	for e: Enemy in list:
		if not is_instance_valid(e) or e.attack == null or e.data == null:
			continue
		var a := e.attack
		if a.state != EnemyAttack.State.WINDUP:
			continue
		var r: Dictionary = rec.get(e, {})
		var vis := absf(e.global_position.x - c.x) <= half.x and absf(e.global_position.y - c.y) <= half.y
		if r.is_empty() or float(r["t0"]) < now - float(r["total"]) - 0.1 or r.get("a_ref") != a.data:
			r = {"t0": now, "total": a._windup_total if a._windup_total > 0.0 else a.data.windup, "vis": false, "vis0": vis,
				"floor": false, "sfx": a.data.windup_sfx != &"", "hid": false, "notice": "none", "kind": EnemyAttackData.Kind.find_key(a.data.kind),
				"a_ref": a.data, "ctr": _ctr(e, a)}
			rec[e] = r
		r["vis"] = bool(r["vis"]) or vis
		if vis:
			r["floor"] = bool(r["floor"]) or SimHuman.floor_known(a)
		if not bool(r["hid"]):
			r["hid"] = _hidden(e, p, list)
		if SimHuman._notice.has(a):
			var left := float(SimHuman._notice[a])
			r["notice"] = "late" if left <= SimHuman.LATE else "ok"
	if rec.size() > 3000:
		rec.clear()


## 영웅 그림 밑, 또는 앞(아래)에 그려지는 다른 적 밑.
func _hidden(e: Enemy, p: Player, list: Array) -> bool:
	if e.global_position.distance_to(p.global_position) <= UNDER_HERO and e.global_position.y <= p.global_position.y:
		return true
	for o: Enemy in list:
		if o != e and is_instance_valid(o) and o.global_position.y > e.global_position.y \
				and o.global_position.distance_to(e.global_position) <= UNDER_ENEMY:
			return true
	return false


## 성장 맞서기 버릇 표시 (GrowthCounters가 probe_ctr를 남김) + 앞질러 겨눔·늦게 치기.
func _ctr(e: Enemy, a: EnemyAttack) -> String:
	var t: PackedStringArray = []
	if e.has_meta(&"probe_ctr"):
		t.append(str(e.get_meta(&"probe_ctr")))
		e.remove_meta(&"probe_ctr")
	if a.shot_lead_k > 0.0 or a.lead_k > 0.0:
		t.append("lead")
	if a.late_hold > 0.0:
		t.append("late")
	return "+".join(t) if not t.is_empty() else "-"


## 영웅 상태 (맞은 순간): 걷기 막힘(기술)·묶임·느려짐(배율·남은 초)·기 모으기·내닫기 끝·내닫기 없음·끌림.
func _state(p: Player) -> String:
	var t: PackedStringArray = []
	if p.walk_locked:
		t.append("walklock")
	if p.cc_guard.rooted():
		t.append("rooted")
	if p.cc_guard.pulling():
		t.append("pulled")
	if p._swing_left > 0.0 and p._swing_mult < 0.95:
		t.append("slow%.1f/%.2fs" % [p._swing_mult, p._swing_left])
	var c := p.get_node_or_null("SkillCaster") as SkillCaster
	if c and c.is_charging():
		t.append("charging")
	if p.dashed_within(0.3) and not p.is_dashing():
		t.append("dash_end")
	if p.dash and p.dash.charges <= 0:
		t.append("no_dash")
	return "+".join(t) if not t.is_empty() else "-"


func hurt(amount: int, now: float, wave: String) -> void:
	if _p == null or not is_instance_valid(_p) or _p.hit_log == null:
		return
	var cause := String(_p.hit_log.last)
	var src := _p.hit_log.src as Enemy
	var rank := "-"
	var id := "-"
	var r: Dictionary = {}
	if src and is_instance_valid(src) and src.data:
		id = String(src.data.id)
		rank = "boss" if src.data.is_boss else ("elite" if src.data.is_elite else "grunt")
		r = rec.get(src, {})
	var multi := now - _last_hurt <= SWARM_T
	_last_hurt = now
	var pp := _p.global_position
	var to_src := (src.global_position - pp) if src and is_instance_valid(src) else Vector2.ZERO
	var behind := to_src.length() > 1.0 and _p.facing.length() > 0.1 and _p.facing.normalized().dot(to_src.normalized()) < -0.5
	var state := _state(_p)
	var reason := "seen"
	if cause == "contact":
		reason = "contact"
	elif cause in ["poison", "fire"]:
		reason = "patch"
	elif r.is_empty():
		reason = "unknown"
	elif not bool(r["vis"]):
		reason = "offscreen"
	elif bool(r["hid"]):
		reason = "hidden"
	elif String(r["notice"]) != "ok":
		reason = "short"
	elif multi:
		reason = "swarm"
	elif behind and not bool(r["floor"]):
		reason = "behind"
	var wnd := float(r.get("total", 0.0))
	var near := 0  # 붐빔: 영웅 둘레 150px 적 수, 지금 예고 중인 적 수 (화면 안)
	var tells := 0
	for o in _p.get_tree().get_nodes_in_group(Enemy.GROUP):
		var en := o as Enemy
		if en == null or not is_instance_valid(en) or en.data == null:
			continue
		if en.global_position.distance_to(pp) <= 150.0:
			near += 1
		if en.attack and en.attack.state == EnemyAttack.State.WINDUP and en.global_position.distance_to(pp) <= 600.0:
			tells += 1
	var line := ("%.1f %s %d %s %s %s %s %s vis%d/%d floor%d sfx%d wind%.2f notice:%s hid%d behind%d %s multi%d d%d" % [
		now, wave, amount, cause, id, rank, String(r.get("kind", "-")), reason, int(r.get("vis0", false)), int(r.get("vis", false)),
		int(r.get("floor", false)), int(r.get("sfx", false)), wnd, String(r.get("notice", "-")), int(r.get("hid", false)), int(behind),
		state, int(multi), roundi(to_src.length())] + " lv%d ctr:%s near%d tells%d" % [level, String(r.get("ctr", "-")), near, tells])
	lines.append(line)
	if on_line.is_valid():
		on_line.call(reason, rank, line, now)


func dump(kind: String, stage: String, miss: float, s: int) -> String:
	var out: PackedStringArray = []
	for l in lines:
		out.append("[vs-blind] %s %s miss %d%% seed %d: %s" % [kind, stage, roundi(miss * 100.0), s, l])
	return "\n".join(out)
