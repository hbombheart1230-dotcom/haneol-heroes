class_name BotAnswerMove
extends RefCounted
## 손 봇의 필살 답 가운데 '치는 것이 아닌' 답 (test/23, 12-23): 낙관 찍기(STAMP, 묵포공)와 침 되먹이기(LOB, 오이당).  대숲 뒤 숨기(LURE, 죽림공)도.
## 답 물체 목록(BossPilsalAnswer.TARGETS)이 비어 있어 SimAnswerWalk로는 못 푼다 → 게임이 화면에 그리는 자리(두루마리·침 떨어질 자리)를 읽어 움직인다.
## 아는 손만 부른다 (BotAnswer.tick이 '아는가'와 알아보는 시간을 이미 따짐). 움직임을 맡았으면 true (그 틱엔 대장에 붙기·내닫아 치기를 하지 않는다).
## 값은 답 자료(PilsalAnswerData)에서 읽는다. [짐작] 표시는 사람 자료 없이 정한 값.

## 대숲 뒤 자리 고르기는 답을 만든 세션의 아는 손 그대로 (tools/sim/pilsal_know_hands.gd, 다시 짜지 않음).
const KNOW := preload("res://tools/sim/pilsal_know_hands.gd")
const STAMP_META := &"pilsal_stamp"  ## 낙관 답 표시 (PilsalStampAnswer.META — 빌드 24까지)
const DASH_FROM := 260.0  ## 이보다 멀면 내닫아 간다 (SimAnswerWalk와 같은 값)
const STAND := 0.5  ## 자리 반지름의 이 몫 안이면 선다 [짐작]
## 사람 한계 (astra 12-23 1번): 아는 손도 보이는 것만 보고 움직인다 — 새로 보인 것(침·불화살·올가미 걸림)은 그 손의 react 뒤에 알아채고,
## 때는 ±(react 폭의 절반)만큼 틀리고, 내닫는 방향은 그 손의 aim_err만큼 틀린다. 게임 안쪽 값(받는 창 길이·감긴 각도·잡히는 거리)은 읽지 않는다.
const LOB_LEAD := 0.2  ## 침이 떨어지기 이만큼 앞에 내닫으려 한다 [짐작: 그림자·고리로 보이는 '곧 떨어짐']
const LOB_FAR := 1.0  ## 떨어지기까지 이보다 많이 남아 보이면 자리로 내달아 가도 된다 [짐작]
const ARROW_NEAR := 190.0  ## 불화살이 이만큼 가까워 보이면 내닫는다 [짐작: 답 세션 아는 손의 값], 때 오차만큼 이르거나 늦다

static var _seen := {}  # 열쇠 → 알아채는 때
static var _order := {}  # 불화살 id → 본 차례 (난수 열쇠용)
## 올가미가 걸린 순간마다 [대장까지 거리, 남은 내닫기] (12-23 갈로한 good 8/12 살피기).
static var latch: Array = []


## 답 풀이에 쓰는 그 손의 react 폭·방향 오차 (HH_BOT_ANS_REACT=reader면 읽는 손 = 사람 손 값).
static func _react() -> Array:
	return BotProfile.HANDS["reader"]["react"] if BotHands.ANS_READER else BotHands.P["react"]


static func _aim_err() -> float:
	return float(BotProfile.HANDS["reader"]["aim_err"]) if BotHands.ANS_READER else BotHands.f("aim_err")


static func reset() -> void:
	_seen = {}
	_order = {}
	BotVineTrace.reset()
	BotTrapLure.reset()
	latch = []
	_lasso_id = 0
	_lasso_turn = 0.0


## 새로 보인 것을 알아챘나 (처음 본 때 + 그 손의 react, 열쇠마다 한 번 뽑음).
static func noticed(key: String, serial: Array, now: float) -> bool:
	if not _seen.has(key):
		_seen[key] = now + BotRng.range_f(&"ans_react", serial, float(_react()[0]), float(_react()[1]))
	return now >= float(_seen[key])


## 때 오차 (초, ±react 폭의 절반). 순수 계산은 err_of.
static func t_err(serial: Array) -> float:
	return err_of(BotRng.f(&"ans_t", serial), float(_react()[0]), float(_react()[1]))


## 순수 (시험용): roll 0~1 → ±(react 폭 ÷ 2).
static func err_of(roll: float, react0: float, react1: float) -> float:
	return (roll * 2.0 - 1.0) * (react1 - react0) * 0.5


## 내닫는 방향 오차 (그 손의 aim_err도, 예고 피하기의 BotEyes.aim과 같은 크기).
static func aim(dir: Vector2, serial: Array) -> Vector2:
	return dir.rotated(deg_to_rad(BotRng.range_f(&"ans_aim", serial, -_aim_err(), _aim_err())))


static func tick(boss: Enemy, p: Player, now: float) -> bool:
	return _stamp(boss, p) or BotVineTrace.tick(boss, p, now) or _lob(boss, p, now) or _lure(boss, p) or _lasso(boss, p, now) or BotTrapLure.tick(boss, p, now) or _beacon(boss, p, now) or _reflect(boss, p, now)


static func _stamp(boss: Enemy, p: Player) -> bool:
	# 낙관 답은 빌드 25에서 덩굴 긋기로 바뀌어 클래스가 없다: 이름 대신 표시(meta)로 읽는다 (양쪽 빌드에서 돌게). 덩굴 답은 아직 못 푼다.
	var s: Object = boss.get_meta(STAMP_META) as Object if boss.has_meta(STAMP_META) else null
	if s == null or float(s.get(&"bind_at")) < INF:
		return false
	var spots: Array = Array(s.get(&"spots"))
	var stamped: Array = Array(s.get(&"stamped"))
	var best := -1
	var bd := INF
	for i in spots.size():
		var d := p.global_position.distance_to(spots[i])
		if not bool(stamped[i]) and d < bd:
			bd = d
			best = i
	if best < 0:
		return false
	_go(p, spots[best], float((s.get(&"data") as Object).get(&"stamp_px")) * STAND, true)
	return true


static func _lob(boss: Enemy, p: Player, now: float) -> bool:
	var l := PilsalLobAnswer.of(boss)
	if l == null or l.gulp_at < INF:
		return false
	var g := {}
	var gi := -1
	for i in l.globs.size():
		var x: Dictionary = l.globs[i]
		if not bool(x["done"]) and (g.is_empty() or float(x["land"]) < float(g["land"])):
			g = x
			gi = i
	if g.is_empty():
		return false
	if not noticed("lob%d" % gi, [BotAnswer.windows, gi], now):
		return false  # 침이 뜬 것을 아직 못 알아챘다: 평소대로 싸운다
	var spot: Vector2 = g["spot"]
	var left := float(g["land"]) + t_err([BotAnswer.windows, gi]) - now  # 보이는 그림으로 어림한 남은 때 (받는 창 길이는 모름)
	var at := _go(p, spot, l.data.lob_radius * STAND, left > LOB_FAR)  # 늦으면 내닫기를 아낀다 (되받는 데 써야 함)
	if at and left <= LOB_LEAD and not p.is_dashing() and p.dash.can_consume():
		BotLift.dash(p, aim((boss.global_position - p.global_position).normalized(), [BotAnswer.windows, gi]))
	return true


## 자리로 걷고 (멀면 내닫고) 닿으면 선다. 닿아 서 있으면 true.
static func _go(p: Player, spot: Vector2, near: float, may_dash: bool) -> bool:
	var to := spot - p.global_position
	var d := to.length()
	if d <= near:
		p.set_move_input(Vector2.ZERO)
		return true
	p.set_move_input(to.normalized())
	if may_dash and d > DASH_FROM and not p.is_dashing() and p.dash.can_consume():
		BotLift.dash(p, to.normalized())
	return false


## 대숲에 낫 박기 (LURE, 죽림공 12-23): 가까운 대숲 뒤(대장 반대쪽)로 걸어가 선다.
static func _lure(boss: Enemy, p: Player) -> bool:
	var l := PilsalLureAnswer.of(boss)
	if l == null or l.spots.is_empty():
		return false
	_go(p, KNOW._lure(l, p), 10.0, false)
	return true


## 아래 둘은 답 세션의 아는 손 (tools/sim/pilsal_accident.gd의 _circle·봉화 갈래)을 그대로 옮긴 것 — 그 도구는 장면 스크립트라 부를 수 없다. 숫자도 그대로.
static var _lasso_id := 0
static var _lasso_side := 1.0
static var _lasso_dashed := false
static var _lasso_turn := 0.0  # 걸린 뒤 내가 대장 둘레를 돈 각 (내 움직임으로 셈 — 게임의 감긴 각도는 읽지 않는다)
static var _lasso_ang := 0.0


## 올가미 감기 (LASSO, 갈로한): 걸리면 대장 둘레 222px을 한쪽으로 돈다 (막히면 반대로), 내닫기 한 번.
static func _lasso(boss: Enemy, p: Player, now: float) -> bool:
	if not boss.has_meta(&"pilsal_lasso"):
		return false
	var a: Object = boss.get_meta(&"pilsal_lasso")
	if a == null or not bool(a.get("latched")):
		return false
	if a.get_instance_id() != _lasso_id:
		_lasso_id = a.get_instance_id()
		_lasso_side = 1.0
		_lasso_dashed = false
		_lasso_turn = 0.0
		_lasso_ang = (p.global_position - boss.global_position).angle()
		latch.append([snappedf(p.global_position.distance_to(boss.global_position), 1.0), p.dash.charges])
	var off := p.global_position - boss.global_position
	_lasso_turn += angle_difference(_lasso_ang, off.angle())
	_lasso_ang = off.angle()
	if not noticed("lasso%d" % BotAnswer.windows, [BotAnswer.windows, 0], now):
		return false  # 걸린 것을 아직 못 알아챘다: 평소대로 싸운다
	var out := off.normalized()
	var along := out.orthogonal() * _lasso_side
	var ahead := boss.global_position + out.rotated(-0.5 * _lasso_side) * 222.0
	if not SimFloor.walkable(p, ahead) and absf(_lasso_turn) < 0.6:
		_lasso_side = -_lasso_side
		along = -along
	p.set_move_input((along + out * clampf((222.0 - off.length()) / 30.0, -1.0, 1.0)).normalized())
	if off.length() > 205.0 and not _lasso_dashed and not p.is_dashing() and BotLift.dash(p, aim(along, [BotAnswer.windows, 1])):
		_lasso_dashed = true
	return true


## 봉화 (BEACON, 오시와케): 대장과 봉화 사이에 안 끼게 서 있다가, 알아챈 불화살이 가까워 보이면 (때 오차만큼 이르거나 늦게) 봉화 쪽으로 (방향 오차) 내닫는다.
static func _beacon(boss: Enemy, p: Player, now: float) -> bool:
	if not boss.has_meta(&"pilsal_beacon"):
		return false
	var b: Object = boss.get_meta(&"pilsal_beacon")
	if b == null:
		return false
	var spot: Vector2 = b.get("spot")
	var pos := p.global_position
	var clear_way := Geometry2D.get_closest_point_to_segment(boss.global_position, pos, spot).distance_to(boss.global_position) > 130.0
	p.set_move_input(Vector2.ZERO if clear_way else (pos - boss.global_position).normalized().rotated(0.9))
	for n in boss.get_parent().get_children():
		if not (n is EnemyArrow and n.has_meta(BossPilsalAnswer.SHOT)):
			continue
		var id := n.get_instance_id()
		if not _order.has(id):
			_order[id] = _order.size()
		var k := [BotAnswer.windows, int(_order[id])]
		if not noticed("arrow%d" % id, k, now) or not clear_way or p.is_dashing():
			continue
		if (n as Node2D).global_position.distance_to(pos) < ARROW_NEAR - (n as EnemyArrow).speed * t_err(k):
			BotLift.dash(p, aim((spot - pos).normalized(), k))
	return true


## 되받아치기 (REFLECT, 오시와케 — 빌드 24: 불화살 넷 가운데 둘(어려움부터 셋)을 내달아 받아 대장에게 되날린다). 글 '물러나 불화살을 되받아쳐라'.
## 불화살은 높이 떠서 나와 내려온다 (보임): 대장 곁에서는 머리 위로 지나가니 REFLECT_BACK까지 물러나 서고, 알아챈 불화살이 낮아져 가까워 보이면
## (때 오차만큼 이르거나 늦게) 화살 쪽으로 (방향 오차) 내닫는다. 받은 뒤엔 다시 물러난다. 내닫기가 없으면 그 발은 못 받는다.
const REFLECT_BACK := 380.0  ## 대장에게서 이만큼 물러난다 [짐작: 화살이 다 내려온 것이 보이는 거리 + 내닫아 마주 나갈 몫]
const LOW_LOOK := 15.0  ## 화살이 이보다 낮게 보이면 받을 수 있다고 본다 (px) [짐작]


## 순수 (시험용): 이 불화살에 지금 내닫을까 — 낮아졌고 near 안.
static func reflect_due(dist: float, lift: float, near: float) -> bool:
	return lift <= LOW_LOOK and dist <= near


static func _reflect(boss: Enemy, p: Player, now: float) -> bool:
	var d := BossPilsalAnswer.data_of(boss)
	if d == null or d.kind != PilsalAnswerData.Kind.REFLECT or boss.has_meta(&"pilsal_beacon") or not boss.is_inside_tree():
		return false
	var pos := p.global_position
	for n in boss.get_tree().get_nodes_in_group(BossPilsalAnswer.GROUP):
		var a := n as EnemyArrow
		if a == null or a.evaded or p.is_dashing():
			continue
		var id := a.get_instance_id()
		if not _order.has(id):
			_order[id] = _order.size()
		var k := [BotAnswer.windows, int(_order[id])]
		if not noticed("arrow%d" % id, k, now):
			continue
		var lift: float = a.call(&"lift") if a.has_method(&"lift") else 0.0
		if reflect_due(a.global_position.distance_to(pos), lift, ARROW_NEAR - a.speed * t_err(k)) and p.dash.can_consume():
			BotLift.dash(p, aim((a.global_position - pos).normalized(), k))
			return true
	var to := pos - boss.global_position
	if to.length() < REFLECT_BACK:
		var pd := BotRingLeave.pick_dir(to.normalized() if to.length() > 1.0 else Vector2.DOWN, func(v: Vector2) -> bool: return SimFloor.walkable(p, pos + v * BotRingLeave.STEP), 0.0)
		p.set_move_input(pd[0])
	else:
		p.set_move_input(Vector2.ZERO)
		p.facing = -to.normalized()
	return true


## 숨죽이기 (STILL, 갈다합): 아는 손은 창 동안 손을 뗀다 — 이동·탭·기술·내닫기 모두 안 함 (BotDecision이 그 틱을 건너뜀).
static func still(boss: Enemy) -> bool:
	return boss != null and is_instance_valid(boss) and boss.has_meta(&"pilsal_still")

