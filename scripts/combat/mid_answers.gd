class_name MidAnswers
extends RefCounted
## 중간 우두머리 맞서기 (EnemyBehaviourData 노량·광개토 2·3장 칸, noryang_mid_moves.md·gwanggaeto_2_3_mid_moves.md). 수치는 그대로 — 언제·어디를 치는지만.
## 그림자 닌자 '물길 따라 던지기': 영웅이 줄 기술(counter_tags "line")을 쓰면 다음 공격 대신 그 줄을 따라 띠 (marks PATH).
## 무쇠 무사 '소용돌이 밟기': 영웅이 남긴 머무는 영역(counter_tags "linger") 안에 오래 있으면 그 자리 발 구르기.
## 다음 공격만 바꿔 두고 예고는 공격 자신이 건다 (모든 문을 거침). 끝나면 chain_restart로 묶음 처음, 끊기면 원래 공격으로. 판단은 순수 함수(want_*)로 나눠 시험에서 직접 부른다.

## 띠를 깔 줄 (BossMark PATH가 읽는다), 다음에 할 수 있는 시각, 본 줄 시각, 영역 안에 있던 초.
const LINE := &"mid_answer_line"
const NEXT_LINE := &"mid_answer_line_next"
const SEEN := &"mid_answer_line_seen"
const IN_ZONE := &"mid_answer_in_zone"
const NEXT_STOMP := &"mid_answer_stomp_next"
## 바꾸기 전 공격, 바꾼 시각, 바꾼 공격이 예고까지 갔는지.
const BEFORE := &"mid_answer_before"
const SWAPPED_AT := &"mid_answer_swapped_at"
const RAN := &"mid_answer_ran"
## 쉬는 시간이 이만큼(초) 남았을 때부터 다음 공격을 바꿔 둔다 (공격 자신이 같은 틱에 먼저 걸어 버리지 않게).
const READY_LEAD := 0.3
## 바꾼 공격이 이만큼(초) 못 나가면 (문에 막힘) 원래 공격으로.
const DROP_AFTER := 1.5


static func tick(e: Enemy, delta: float) -> void:
	var beh := e.brain.beh if e.brain else null
	var p := MetaRef.valid(e.target) as Player
	if beh == null or e.attack == null or p == null or not is_instance_valid(p) or p.is_dead() or e.health.is_dead():
		return
	var now := EnemyAttack.now_sec()
	_restore_if_dropped(e, beh, now)
	if not MoveTier.reads(e):  # 보통: 영웅을 안 보고 늘 같은 박자로 (MoveTier)
		_rhythm(e, beh, p, now)
		return
	if beh.line_answer:
		var ln := HeroLine.last(p)
		if not ln.is_empty() and float(ln[2]) > float(e.get_meta(SEEN, -1.0)):
			var w := want_line(float(ln[2]), now, beh, float(e.get_meta(NEXT_LINE, 0.0)), ready(e.attack))
			if w < 0 or (w > 0 and not AttackSwap.blocked(e.attack, beh.line_answer)):  # 0 = 아직 (쉬는 중), 같은 종류로 막히면 계기를 남겨 다시 봄
				e.set_meta(SEEN, float(ln[2]))
			if w > 0 and swap(e, beh.line_answer, now):
				e.set_meta(LINE, [ln[0], ln[1]])
				e.set_meta(NEXT_LINE, now + beh.line_answer_gap)
	if beh.zone_stomp:
		var t := float(e.get_meta(IN_ZONE, 0.0)) + delta if in_zone(e) else 0.0
		e.set_meta(IN_ZONE, t)
		if want_stomp(t, now, beh, float(e.get_meta(NEXT_STOMP, 0.0)), ready(e.attack)) and swap(e, beh.zone_stomp, now):
			e.set_meta(NEXT_STOMP, now + beh.zone_stomp_gap)
			e.set_meta(IN_ZONE, 0.0)
	if beh.pulled_answer:  # 요동 돌격 기병: 끌기에 든 뒤
		_cue(e, beh.pulled_answer, HeroCues.pulled_at(e), now, beh.pulled_fresh, beh.pulled_gap, &"pulled")
	if beh.big_answer:  # 신라 창 장: 큰 기술 쓴 뒤
		_cue(e, beh.big_answer, HeroCues.big_at(p), now, beh.big_fresh, beh.big_gap, &"big")
	MidCues.tick(e, beh, p, now)  # 세종·사임당 2·3장 계기
	if beh.ally_answer and now >= float(e.get_meta(&"mid_answer_ally_next", 0.0)) and ready(e.attack) 			and HeroCues.ally_present(e.get_tree()) and swap(e, beh.ally_answer, now):  # 요동 성벽 명궁: 동료가 있는 동안
		e.set_meta(&"mid_answer_ally_next", now + beh.ally_gap)


## 압박 판 (보통): move_rhythm초마다 이 적의 답 공격을 계기 없이 쓴다. 줄·벽 방향처럼 계기가 주던 자리는 영웅 쪽으로 채운다.
static func _rhythm(e: Enemy, beh: EnemyBehaviourData, p: Player, now: float) -> void:
	var d := first_answer(beh)
	if d == null or not MoveTier.due(e, now) or not ready(e.attack):
		return
	var to := p.global_position - e.global_position
	var dir := to.normalized() if to.length_squared() > 1.0 else Vector2.DOWN
	if d == beh.line_answer:
		e.set_meta(LINE, [p.global_position - dir * 150.0, p.global_position + dir * 150.0])  # 적→영웅 줄 (영웅의 줄 기술 대신)
	if d == beh.wall_answer:
		var edge := MidCues.nearest_edge(p.walk_area, p.global_position)
		e.set_meta(MidCues.WALL_DIR, (edge - p.global_position).normalized() if edge != Vector2.INF and edge.distance_squared_to(p.global_position) > 1.0 else dir)
	if swap(e, d, now):
		MoveTier.mark(e, now)


## 행동 칸에 단 답 공격 (하나만 쓰는 중간 우두머리: 처음 찾은 것).
static func first_answer(beh: EnemyBehaviourData) -> EnemyAttackData:
	for d in [beh.line_answer, beh.zone_stomp, beh.pulled_answer, beh.ally_answer, beh.big_answer, beh.attached_answer,
			beh.camp_answer, beh.miss_answer, beh.unslow_answer, beh.finisher_answer, beh.wall_answer]:
		if d:
			return d
	return null


## 시각 계기(cue_at)에 답한다: 새 계기를 fresh초 안에 보면 쉬는 시간을 당기고 다음 공격을 d로 (gap초에 한 번).
static func _cue(e: Enemy, d: EnemyAttackData, cue_at: float, now: float, fresh: float, gap: float, key: StringName) -> void:
	var seen_k := StringName("mid_answer_%s_seen" % key)
	var next_k := StringName("mid_answer_%s_next" % key)
	if cue_at < 0.0 or cue_at <= float(e.get_meta(seen_k, -1.0)):
		return
	if now - cue_at > fresh:
		e.set_meta(seen_k, cue_at)
		return
	if now < float(e.get_meta(next_k, 0.0)):
		return  # 쉬는 간격 안: 이 계기는 남겨 두고 기다린다 (오래 머문 영웅에게 다시 쏘게 — 독립 검토)
	if AttackSwap.blocked(e.attack, d):
		return  # 바로 전과 같은 종류: 쉬는 시간도 당기지 않고 계기는 남겨 둠 (막힌 채 당기면 원래 공격만 빨라짐 — 검토 12-08)
	if e.attack.state == EnemyAttack.State.READY and not e.attack.is_chaining() and e.attack.hold_left <= READY_LEAD:
		e.attack.hurry(READY_LEAD)  # 멈춤(등장·큰 한 방 비켜 주기) 중엔 당기지 않는다
	if ready(e.attack) and swap(e, d, now):
		e.set_meta(seen_k, cue_at)
		e.set_meta(next_k, now + gap)


## 다음 공격을 바꿀 수 있나: 준비 상태, 이어치기 중 아님, 쉬는 시간이 거의 끝 (READY_LEAD초 안). 예고는 공격 자신이
## 모든 문(멈춤·화면 안·동시 상한·박자·큰 한 방 비켜 주기)을 거쳐 건다 — 여기서 직접 걸지 않는다 (독립 검토).
static func ready(a: EnemyAttack) -> bool:
	return a.state == EnemyAttack.State.READY and a.cooldown_left() <= READY_LEAD and not a.is_chaining()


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


## 다음 공격을 d로 바꾼다 (d는 chain_restart: 끝나면 묶음 처음, 묶음이 없으면 처음 공격으로). 바꾸기 전 공격은 메타에 둔다.
static func swap(e: Enemy, d: EnemyAttackData, now: float) -> bool:
	if e.attack.data == d or not d.chain_restart or AttackSwap.blocked(e.attack, d):  # 끝나면 묶음 처음(없으면 처음 공격)으로 돌아갈 수 있는 공격만, 바로 전과 같은 종류는 안
		return false
	e.set_meta(BEFORE, e.attack.data)
	e.set_meta(SWAPPED_AT, now)
	e.set_meta(RAN, false)
	AttackSwap.to(e.attack, d)
	return true


## 바꾼 공격이 끊겼거나(기절·휘청 cancel은 data를 되돌리지 않는다) 오래 못 나갔으면 원래 공격으로 되돌린다.
static func _restore_if_dropped(e: Enemy, beh: EnemyBehaviourData, now: float) -> void:
	if e.attack == null or not e.has_meta(BEFORE):
		return
	var d := e.attack.data
	if d == null or not _is_answer(d, beh, e):
		return
	if e.attack.state == EnemyAttack.State.WINDUP:
		return
	if e.attack.state == EnemyAttack.State.READY and (bool(e.get_meta(RAN, false)) or now - float(e.get_meta(SWAPPED_AT, now)) > DROP_AFTER):
		AttackSwap.restore(e.attack, e.get_meta(BEFORE))  # 바로 전(답 공격)과 같은 종류면 고르기로 다른 것
		e.remove_meta(BEFORE)


## d가 바꿔 끼운 답 공격인가 (행동 칸 다섯 + 뿔나팔 깨우기). beh는 없을 수 있다 (뿔나팔수).
static func _is_answer(d: EnemyAttackData, beh: EnemyBehaviourData, e: Enemy) -> bool:
	if beh and (d == beh.line_answer or d == beh.zone_stomp or d == beh.pulled_answer or d == beh.ally_answer or d == beh.big_answer \
			or d == beh.attached_answer or d == beh.camp_answer or d == beh.miss_answer or d == beh.unslow_answer \
			or d == beh.finisher_answer or d == beh.wall_answer):
		return true
	return e.data != null and e.data.aura != null and d == e.data.aura.wake_attack
