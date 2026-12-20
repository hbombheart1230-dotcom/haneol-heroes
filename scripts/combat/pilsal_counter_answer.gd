class_name PilsalCounterAnswer
extends RefCounted
## 필살 답 COUNTER (시마즈 '돌진 반격', 12-20 메인): 큰 필살은 처음부터 반드시 맞음 (BossPilsalAnswer.MUST_HIT) —
## 마지막 칼(일직선 돌진)의 길이 바닥에 보이고 (PilsalRange 돌진 띠), 닿기 직전 창(counter_window)에 반격 기술을 내면
## 받아침 → 기세를 꺾었다 + 그로기 (BossPilsalAnswer.break_now) + 시마즈만의 그림 (PilsalBlockBurst, Codex image_gen).
## 판정은 '창 안에 냄' (맞힘 아님 — 세종·사임당 반격은 피해가 약하거나 둘레라, 메인 12-20). 넷 다 반격 쿨 0: 창은 open_counter로 연다.
## 창 앞에 반격을 냈으면 헛나감 (SPENT): 이 돌진엔 창을 다시 안 연다 → 내닫기로 길 밖이 살 길 ('피했다', BossPilsalAnswer.forced).
## 어려움: 페인트 (첫 다리는 feint_px만 내딛다 멈춤) — 거기 반격하면 '속았다 — 피하라' + 진짜 돌진엔 창 없음.
## 지옥: 진짜 돌진이 한 번 꺾임 (영웅까지 bend_frac 달리고 멈춰 새 길) — 꺾임 다리엔 창 없음, 창은 마지막 다리 닿기 직전.
## 다리마다 EnemyAttack 예고 시간에 PAD를 덧대어 가짜 다리가 진짜로 치지 않게 하고, 남은 예고가 PAD가 되는 때 가짜 동작을 한다.

enum Leg { FEINT, BEND, REAL }

const ON := &"pilsal_counter_on"
const LEGS := &"pilsal_counter_legs"  # PackedInt32Array (Leg), 차례대로
const LEG := &"pilsal_counter_leg"  # 지금 다리 번호
const SERIAL := &"pilsal_counter_serial"  # 마지막 칼 예고 번호
const MOVE_UNTIL := &"pilsal_counter_move_until"  # 가짜 다리 몸 움직임이 끝나는 때 (그 뒤 다시 겨눔)
const WIN_LEG := &"pilsal_counter_win_leg"
const WIN_TO := &"pilsal_counter_win_to"
const WIN_FROM := &"pilsal_counter_win_from"
const FOOLED := &"pilsal_counter_fooled"
const SPENT := &"pilsal_counter_spent"
## 기록 (시험·시뮬): 받아침 · 속음 · 헛나감.
const OKS := &"pilsal_counter_ok"
const FOOLS := &"pilsal_counter_fools"
const MISSES := &"pilsal_counter_misses"
const PAD := 0.5


static func on(e: Enemy) -> bool:
	return e != null and is_instance_valid(e) and e.has_meta(ON)


## 순수: 난이도 단계로 다리 차례.
static func legs_for(level: int, d: PilsalAnswerData) -> PackedInt32Array:
	var out := PackedInt32Array()
	if level >= d.feint_from_level:
		out.append(Leg.FEINT)
	if level >= d.bend_from_level:
		out.append(Leg.BEND)
	out.append(Leg.REAL)
	return out


## 순수: 그 다리에 반격 창을 여는가 (꺾임 다리는 닿지 않으니 없음, 속았으면 진짜 다리도 없음).
static func opens(leg: int, fooled: bool, spent: bool) -> bool:
	if spent or leg == Leg.BEND:
		return false
	return leg == Leg.FEINT or not fooled


## 순수: 반격을 낸 때 t가 창 [from, to] 안인가.
static func in_window(t: float, from: float, to: float) -> bool:
	return t >= from and t <= to


## 큰 필살이 걸렸다 (BossPilsalAnswer.start): 반드시 맞음 + 범위. 반환 = 기 모으기 (초).
static func start(e: Enemy, d: PilsalAnswerData) -> float:
	clear(e)
	e.set_meta(ON, true)
	e.set_meta(LEGS, legs_for(e.difficulty_mode, d))  # 고른 난이도 (보통·어려움·지옥, 메인 12-20)
	e.set_meta(LEG, 0)
	e.set_meta(BossPilsalAnswer.MUST_HIT, true)
	PilsalRange.start(e)
	var n := int(e.get_meta(BossPilsalAnswer.HINTS, 0))
	if d.hint != "" and n < d.hint_times:
		e.set_meta(BossPilsalAnswer.HINTS, n + 1)
		BigBeatCueView.stagger(e, d.hint, maxf(d.time, 1.2), 60, 0.2)
	return d.time


static func _leg(e: Enemy) -> int:
	var legs: PackedInt32Array = e.get_meta(LEGS, PackedInt32Array([Leg.REAL]))
	return legs[clampi(int(e.get_meta(LEG, 0)), 0, legs.size() - 1)]


static func _final(e: Enemy) -> bool:
	var a := e.attack
	return a != null and a.state == EnemyAttack.State.WINDUP and BossPilsalDodge.last(e, a.data)


## 매 틱 (BossPilsalAnswer.tick).
static func tick(e: Enemy) -> void:
	if not on(e) or not _final(e):
		return
	var d := BossPilsalAnswer.data_of(e)
	var a := e.attack
	var now := EnemyAttack.now_sec()
	if int(e.get_meta(SERIAL, -1)) != a.windup_serial:  # 마지막 칼 예고 시작
		e.set_meta(SERIAL, a.windup_serial)
		e.set_meta(LEG, 0)
		if _leg(e) != Leg.REAL:
			_pad(a)
	if e.has_meta(MOVE_UNTIL):
		if now >= float(e.get_meta(MOVE_UNTIL)):
			_next_leg(e, d)
		return
	var leg := _leg(e)
	var strike_in := a._timer - (PAD if leg != Leg.REAL else 0.0)
	if leg != Leg.REAL and strike_in <= 0.0:
		_fake(e, d, leg)
		return
	var w := d.counter_window(e.difficulty_mode) + d.counter_grace
	if int(e.get_meta(WIN_LEG, -1)) != int(e.get_meta(LEG, 0)) and strike_in <= w \
			and opens(leg, e.has_meta(FOOLED), e.has_meta(SPENT)):
		_open(e, strike_in)


static func _pad(a: EnemyAttack) -> void:
	a._timer += PAD
	a._windup_total += PAD


## 반격 창을 연다: 반격 단추 + 공용 흰 받아치기 번쩍.
static func _open(e: Enemy, secs: float) -> void:
	var now := EnemyAttack.now_sec()
	e.set_meta(WIN_LEG, int(e.get_meta(LEG, 0)))
	e.set_meta(WIN_FROM, now)
	e.set_meta(WIN_TO, now + secs)
	var p := MetaRef.valid(e.target) as Node
	var caster := p.get_node_or_null("SkillCaster") as SkillCaster if p else null
	if caster:
		caster.open_counter(secs)
	var fb := Feedback.instance
	if fb and fb.fx:
		BossCounter.cue_flash(e, fb.fx, p as Node2D, BossCounter.DATA)


## 가짜 다리: 페인트는 조금 내딛다 멈춤, 꺾임은 영웅까지 bend_frac 달림. 움직임이 끝나면 다시 겨눔 (_next_leg).
static func _fake(e: Enemy, d: PilsalAnswerData, leg: int) -> void:
	var a := e.attack
	var dir := a.aim_dir if a.aim_dir.length_squared() > 0.01 else Vector2.DOWN
	var px := d.feint_px
	var t := d.feint_time
	var gap := d.feint_gap
	if leg == Leg.BEND:
		var to: Vector2 = e.get_meta(PilsalRange.CENTER, e.global_position + dir * 300.0)
		px = e.global_position.distance_to(to) * d.bend_frac
		t = d.bend_time
		gap = d.bend_pause
	e._charge_to(e.global_position + dir * px, t)
	e.set_meta(MOVE_UNTIL, EnemyAttack.now_sec() + t)
	a._timer = t + gap
	a._windup_total = t + gap
	if Feedback.instance:
		Feedback.instance.play(&"e_heavy", 0.0, 0.8 if leg == Leg.FEINT else 0.9)


## 가짜 다리 끝: 다음 다리로, 영웅 지금 자리로 다시 겨누고 새 길 (곧장 굳음 — 남은 예고 < 굳기).
static func _next_leg(e: Enemy, d: PilsalAnswerData) -> void:
	e.remove_meta(MOVE_UNTIL)
	e.set_meta(LEG, int(e.get_meta(LEG, 0)) + 1)
	var a := e.attack
	if _leg(e) != Leg.REAL:
		_pad(a)
	var p := MetaRef.valid(e.target) as Player
	a.aim_origin = e.global_position
	if p:
		BossFrameRead.reaim(e, p)
	PilsalRange.clear(e)
	PilsalRange.start(e)
	PilsalRange.lock_before(e, a._timer - (PAD if _leg(e) != Leg.REAL else 0.0))
	PilsalRange.tick(e)  # 남은 예고 < 굳기: 곧장 굳힘 ('내달려라') — 속았다 글이 그 뒤에 덮게
	if e.has_meta(FOOLED) and _leg(e) == Leg.REAL:
		BigBeatCueView.stagger(e, d.fooled_text, a._timer, 72, 0.2)  # '내달려라' 위에 다시 (12-20 메인)


## 영웅이 반격을 냈다 (SkillCaster.cast COUNTER).
static func on_counter_cast(enemies: Array) -> void:
	for n in enemies:
		var e := n as Enemy
		if on(e) and _final(e) and int(e.get_meta(SERIAL, -1)) == e.attack.windup_serial:
			judge(e)


static func judge(e: Enemy) -> void:
	var d := BossPilsalAnswer.data_of(e)
	var now := EnemyAttack.now_sec()
	var open_leg := int(e.get_meta(WIN_LEG, -1)) == int(e.get_meta(LEG, 0)) and not e.has_meta(MOVE_UNTIL)
	if open_leg and in_window(now, float(e.get_meta(WIN_FROM, INF)), float(e.get_meta(WIN_TO, -INF))):
		if _leg(e) == Leg.FEINT:
			e.set_meta(FOOLED, true)
			e.set_meta(FOOLS, int(e.get_meta(FOOLS, 0)) + 1)
			BigBeatCueView.stagger(e, d.fooled_text if d else "속았다", d.feint_time + d.feint_gap + 0.3 if d else 1.0, 72, 0.2)
			return
		blocked(e, d)
		return
	if not e.has_meta(SPENT):  # 창 밖 반격: 이 돌진엔 창 없음
		e.set_meta(SPENT, true)
		e.set_meta(MISSES, int(e.get_meta(MISSES, 0)) + 1)


## 받아침: 그림 + 기꺾 + 그로기 + 막힌 몸이 영웅 쪽으로 조금 밀림.
static func blocked(e: Enemy, d: PilsalAnswerData) -> void:
	e.set_meta(OKS, int(e.get_meta(OKS, 0)) + 1)
	e.set_meta(BossPilsalAnswer.OK, int(e.get_meta(BossPilsalAnswer.OK, 0)) + 1)
	var p := MetaRef.valid(e.target) as Node2D
	var to := (p.global_position - e.global_position) if p else Vector2.DOWN
	var dir := to.normalized() if to.length_squared() > 1.0 else Vector2.DOWN
	var br := e.body_radius * EnemySprite.look(e)
	var meet := e.global_position + dir * minf(to.length() * 0.5, br * 1.3)  # 맞닿은 점 (영웅 쪽)
	if d and d.block_art:  # 널 터짐은 시마즈 어깨에 (12-20 Codex: 가운데를 덮지 않게 보스 쪽으로)
		PilsalBlockBurst.play(e.get_parent(), e.global_position + dir * br * 0.35, dir, d)
	var fb := Feedback.instance
	if fb and fb.fx and not GameTime.clock.is_valid():  # 맞닿은 점 흰 붓 고리 한 박자 (받아치기 신호와 같은 흰 먹, 12-20 Codex '부딪친 점이 모호')
		fb.fx.add_ring(meet, d.block_px * 0.22 if d else 60.0, 0.15, BossCounter.DATA.cue_color)
	if Feedback.instance:
		Feedback.instance.play(&"e_heavy", 0.0, 0.7)
		Feedback.instance.play(&"mat_blade", 0.0, 0.75)
		Feedback.instance.add_trauma(Feedback.instance.feel.poise_trauma)
	clear(e)
	e.remove_meta(BossPilsalAnswer.MUST_HIT)  # 받아쳤다: 이 돌진은 반드시 맞지 않는다 (사슬이 못 접혀도)
	if e.attack:
		e.attack.remove_meta(BossPilsalAnswer.ATTACK_MUST)
	BossPilsalAnswer.break_now(e)
	if d and d.block_nudge > 0.0:
		e._charge_to(e.global_position + dir * d.block_nudge, 0.1)


static func clear(e: Enemy) -> void:
	if e == null or not is_instance_valid(e):
		return
	for k in [ON, LEGS, LEG, SERIAL, MOVE_UNTIL, WIN_LEG, WIN_TO, WIN_FROM, FOOLED, SPENT]:
		e.remove_meta(k)
