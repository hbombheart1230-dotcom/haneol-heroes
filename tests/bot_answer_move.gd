class_name BotAnswerMove
extends RefCounted
## 손 봇의 필살 답 가운데 '치는 것이 아닌' 답 (test/23, 12-23): 낙관 찍기(STAMP, 묵포공)와 침 되먹이기(LOB, 오이당).  대숲 뒤 숨기(LURE, 죽림공)도.
## 답 물체 목록(BossPilsalAnswer.TARGETS)이 비어 있어 SimAnswerWalk로는 못 푼다 → 게임이 화면에 그리는 자리(두루마리·침 떨어질 자리)를 읽어 움직인다.
## 아는 손만 부른다 (BotAnswer.tick이 '아는가'와 알아보는 시간을 이미 따짐). 움직임을 맡았으면 true (그 틱엔 대장에 붙기·내닫아 치기를 하지 않는다).
## 값은 답 자료(PilsalAnswerData)에서 읽는다. [짐작] 표시는 사람 자료 없이 정한 값.

## 대숲 뒤 자리 고르기는 답을 만든 세션의 아는 손 그대로 (tools/sim/pilsal_know_hands.gd, 다시 짜지 않음).
const KNOW := preload("res://tools/sim/pilsal_know_hands.gd")
const DASH_FROM := 260.0  ## 이보다 멀면 내닫아 간다 (SimAnswerWalk와 같은 값)
const STAND := 0.5  ## 자리 반지름의 이 몫 안이면 선다 [짐작]
const LOB_GO := 0.6  ## 받는 시간(lob_early)의 이 몫이 남았을 때 내닫는다 [짐작: 너무 이르지도 늦지도 않게]


static func tick(boss: Enemy, p: Player, now: float) -> bool:
	return _stamp(boss, p) or _lob(boss, p, now) or _lure(boss, p)


static func _stamp(boss: Enemy, p: Player) -> bool:
	var s := PilsalStampAnswer.of(boss)
	if s == null or s.bind_at < INF:
		return false
	var best := -1
	var bd := INF
	for i in s.spots.size():
		var d := p.global_position.distance_to(s.spots[i])
		if not s.stamped[i] and d < bd:
			bd = d
			best = i
	if best < 0:
		return false
	_go(p, s.spots[best], s.data.stamp_px * STAND, true)
	return true


static func _lob(boss: Enemy, p: Player, now: float) -> bool:
	var l := PilsalLobAnswer.of(boss)
	if l == null or l.gulp_at < INF:
		return false
	var g := {}
	for x: Dictionary in l.globs:
		if not bool(x["done"]) and (g.is_empty() or float(x["land"]) < float(g["land"])):
			g = x
	if g.is_empty():
		return false
	var spot: Vector2 = g["spot"]
	var left := float(g["land"]) - now
	var at := _go(p, spot, l.data.lob_radius * STAND, left > l.data.lob_early + 0.6)  # 늦으면 내닫기를 아낀다 (되받는 데 써야 함)
	if at and left <= l.data.lob_early * LOB_GO and not p.is_dashing() and p.dash.can_consume():
		p.request_dash((boss.global_position - spot).normalized())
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
		p.request_dash(to.normalized())
	return false


## 대숲에 낫 박기 (LURE, 죽림공 12-23): 가까운 대숲 뒤(대장 반대쪽)로 걸어가 선다.
static func _lure(boss: Enemy, p: Player) -> bool:
	var l := PilsalLureAnswer.of(boss)
	if l == null or l.spots.is_empty():
		return false
	_go(p, KNOW._lure(l, p), 10.0, false)
	return true
