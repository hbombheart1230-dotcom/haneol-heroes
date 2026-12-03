class_name MidAnswers
extends RefCounted
## 노량 중간 우두머리 맞서기 (EnemyBehaviourData 노량 칸, noryang_mid_moves.md). 수치는 그대로 — 언제·어디를 치는지만.
## 그림자 닌자 '물길 따라 던지기': 영웅이 줄 기술(counter_tags "line")을 쓰면 다음 공격 대신 그 줄을 따라 띠 (marks PATH).
## 무쇠 무사 '소용돌이 밟기': 영웅이 남긴 머무는 영역(counter_tags "linger") 안에 오래 있으면 그 자리 발 구르기.
## 바꿔 건 공격은 chain_restart로 끝난 뒤 묶음 처음으로 돌아간다. 판단은 순수 함수(want_*)로 나눠 시험에서 직접 부른다.

## 띠를 깔 줄 (BossMark PATH가 읽는다), 다음에 할 수 있는 시각, 본 줄 시각, 영역 안에 있던 초.
const LINE := &"mid_answer_line"
const NEXT_LINE := &"mid_answer_line_next"
const SEEN := &"mid_answer_line_seen"
const IN_ZONE := &"mid_answer_in_zone"
const NEXT_STOMP := &"mid_answer_stomp_next"


static func tick(e: Enemy, delta: float) -> void:
	var beh := e.brain.beh if e.brain else null
	var p := e.target as Player
	if beh == null or e.attack == null or p == null or not is_instance_valid(p) or p.is_dead() or e.health.is_dead():
		return
	var now := EnemyAttack.now_sec()
	if beh.line_answer:
		var ln := HeroLine.last(p)
		if not ln.is_empty() and float(ln[2]) > float(e.get_meta(SEEN, -1.0)):
			var w := want_line(float(ln[2]), now, beh, float(e.get_meta(NEXT_LINE, 0.0)), ready(e.attack))
			if w != 0:  # 0 = 아직 (쉬는 중이라 기다림)
				e.set_meta(SEEN, float(ln[2]))
			if w > 0:
				e.set_meta(LINE, [ln[0], ln[1]])
				if start(e, beh.line_answer, p, false):
					e.set_meta(NEXT_LINE, now + beh.line_answer_gap)
	if beh.zone_stomp:
		var t := float(e.get_meta(IN_ZONE, 0.0)) + delta if in_zone(e) else 0.0
		e.set_meta(IN_ZONE, t)
		if want_stomp(t, now, beh, float(e.get_meta(NEXT_STOMP, 0.0)), ready(e.attack)) and start(e, beh.zone_stomp, p, true):
			e.set_meta(NEXT_STOMP, now + beh.zone_stomp_gap)
			e.set_meta(IN_ZONE, 0.0)


## 공격을 새로 걸 수 있나: 준비, 쉬는 시간 끝, 이어치기 중 아님.
static func ready(a: EnemyAttack) -> bool:
	return a.state == EnemyAttack.State.READY and a.cooldown_left() <= 0.0 and not a.is_chaining()


## 줄에 답할지: 1 = 지금 건다, -1 = 이 줄은 넘긴다 (늦었거나 쉬는 간격 안), 0 = 아직 (준비가 안 돼 기다림).
static func want_line(line_at: float, now: float, beh: EnemyBehaviourData, next_ok: float, is_ready: bool) -> int:
	if now - line_at > beh.line_answer_fresh or now < next_ok:
		return -1
	return 1 if is_ready else 0


static func want_stomp(in_for: float, now: float, beh: EnemyBehaviourData, next_ok: float, is_ready: bool) -> bool:
	return in_for >= beh.zone_stomp_after and now >= next_ok and is_ready


## 영웅이 남긴 머무는 영역 안인가 (영역 반경 + 몸).
static func in_zone(e: Enemy) -> bool:
	for n in e.get_tree().get_nodes_in_group(DamageZone.GROUP):
		var z := n as DamageZone
		if z and not z.is_queued_for_deletion() and z.global_position.distance_to(e.global_position) <= z.radius + e.body_radius:
			return true
	return false


## d로 바꿔 예고를 건다 (묶음이 있는 적만: 끝나면 chain_restart로 처음으로). at_self면 제 발밑을 친다.
static func start(e: Enemy, d: EnemyAttackData, p: Player, at_self: bool) -> bool:
	if e.attack.patterns.is_empty():
		return false
	var before := e.attack.data
	e.attack.data = d
	if not e.attack.begin_windup(e.global_position, p):
		e.attack.data = before
		return false
	if at_self:
		e.attack.target_point = e.global_position
		e.attack.aim_origin = e.global_position
		e.attack.walkup_px = 0.0
	EnemyActions.on_windup(e)  # 예고 소리·함께 터질 표시 (tick 밖에서 시작해 Enemy가 못 본다)
	return true
