class_name PilsalCounterAnswer
extends RefCounted
## 필살 답 COUNTER (시마즈 '돌진 반격', 12-20 메인): 큰 필살은 처음부터 반드시 맞음 (BossPilsalAnswer.MUST_HIT) —
## 마지막 칼(일직선 돌진)의 길이 바닥에 보이고 (PilsalRange 돌진 띠), 닿기 직전 창(counter_window)에 반격 기술을 내면
## 받아침 → 기세를 꺾었다 + 그로기 (BossPilsalAnswer.break_now) + 시마즈만의 그림 (PilsalBlockBurst, Codex image_gen).
## 판정은 '창 안에 냄' (맞힘 아님 — 세종·사임당 반격은 피해가 약하거나 둘레라, 메인 12-20). 넷 다 반격 쿨 0: 창은 open_counter로 연다.
## 창 앞에 반격을 냈으면 헛나감 (SPENT): 이 돌진엔 창을 다시 안 연다 → 내닫기로 길 밖이 살 길 ('피했다', PilsalAnswerMiss.forced).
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
const RUSHES := &"pilsal_counter_rushes"  # 서두른 수
const TOLD := &"pilsal_counter_told"  # 피한 뒤 한마디를 띄운 수
const REACT := 0.12  # 진짜 다리가 보인 뒤 이만큼은 봐준다 (페인트 뒤 짧은 띠)
const OPEN_PX := 100
const LONG_PX := 68  # 두 마디 글 크기 (화면 너비 안)
const HAND_FRESH := 0.1  # 이 안에 나간 손놀림이 '막 나간 것'
const PAD := 0.5
const SHUT_KEEP := 0.25  # 반격 잠금이 남는 초: 매 틱 다시 건다 (멈칫보다 길게). 부르기가 멎으면 저절로 풀린다
## 박자 띠 (12-20 메인 ①): 다리마다 시마즈→영웅 띠에 먹이 차오른다 (PilsalCounterFill). 다 찬 때 = 창이 열리는 때.
## FILL_FROM 시작 · FILL_TO 다 차는 때 (= 창 열림) · FILL_STOP 멈추는 몫 (진짜 1, 페인트·꺾임은 중간에 끊김, 창 없는 다리 0).
const FILL_FROM := &"pilsal_counter_fill_from"
const FILL_TO := &"pilsal_counter_fill_to"
const FILL_STOP := &"pilsal_counter_fill_stop"
const OPEN_AT := &"pilsal_counter_open_at"  # 칠 때 몇 초 앞에 창이 열리는가 (이 다리)
const GLOW_MS := 450  # 다 찬 순간 3번 단추 불빛 (SkillCaster.counter_beat_until_ms)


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


## 순수: 창이 칠 때 몇 초 앞에 열리는가 — 창(+손 여유)이 다리에 남은 예고보다 길면 띠가 fill_min초는 차오르게 줄인다.
static func open_before(win: float, leg_left: float, fill_min: float) -> float:
	return clampf(minf(win, leg_left - fill_min), 0.0, win)


## 순수: 띠 차오름 몫 (고르게 — 12-24: 끝에서 느려지는 곡선은 창이 열리기 0.2초 앞에 벌써 97%라 다 찬 줄 알고 서둘렀다). 가짜 다리는 같은 빠르기로 오르다 stop에서 멎는다.
static func fill_k(now: float, from: float, to: float, stop: float) -> float:
	if to <= from:
		return stop if now >= from else 0.0
	return minf(clampf((now - from) / (to - from), 0.0, 1.0), stop)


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
	PilsalCounterFill.make(e)
	return d.time


## 안내 글은 마지막 칼 예고가 뜰 때 (걸릴 때 띄우면 필살 이름 외침이 같은 자리에서 곧바로 지움, 12-23 영상). 창이 열리면 open_text가 잇는다.
static func _hint(e: Enemy, d: PilsalAnswerData) -> void:
	var n := int(e.get_meta(BossPilsalAnswer.HINTS, 0))
	if d.hint != "":
		e.set_meta(BossPilsalAnswer.HINTS, maxi(n, mini(n + 1, d.hint_times)))
		if HintRule.meet(e, HintRule.answer_id(d)).answer():
			PilsalTell.word(e, PackedStringArray([d.hint]), maxf(e.attack._timer, 1.2), 60)


static func _leg(e: Enemy) -> int:
	var legs: PackedInt32Array = e.get_meta(LEGS, PackedInt32Array([Leg.REAL]))
	return legs[clampi(int(e.get_meta(LEG, 0)), 0, legs.size() - 1)]


static func _final(e: Enemy) -> bool:
	var a := e.attack
	return a != null and a.state == EnemyAttack.State.WINDUP and BossPilsalDodge.last(e, a.data)


## 매 틱 (BossPilsalAnswer.tick).
static func tick(e: Enemy) -> void:
	if not on(e):
		return
	_shut(e)
	if not _final(e):
		return
	var d := BossPilsalAnswer.data_of(e)
	var a := e.attack
	var now := EnemyAttack.now_sec()
	if int(e.get_meta(SERIAL, -1)) != a.windup_serial:  # 마지막 칼 예고 시작
		e.set_meta(SERIAL, a.windup_serial)
		e.set_meta(LEG, 0)
		if _leg(e) != Leg.REAL:
			_pad(a)
		_begin_fill(e, d)
		_hint(e, d)
	if e.has_meta(MOVE_UNTIL):
		if now >= float(e.get_meta(MOVE_UNTIL)):
			_next_leg(e, d)
		return
	var leg := _leg(e)
	var strike_in := a._timer - (PAD if leg != Leg.REAL else 0.0)
	if leg != Leg.REAL and strike_in <= 0.0:
		_fake(e, d, leg)
		return
	var w := float(e.get_meta(OPEN_AT, d.counter_window(e.difficulty_mode) + d.counter_grace))
	if leg == Leg.REAL and int(e.get_meta(WIN_LEG, -1)) != int(e.get_meta(LEG, 0)) and not e.has_meta(SPENT) and not e.has_meta(FOOLED):
		var hero := MetaRef.valid(e.target) as Player
		var fill := now - float(e.get_meta(FILL_FROM, now)) + strike_in - w  # 이 다리의 띠가 차오르는 길이
		if hasty(strike_in - w, minf(d.hasty(e.difficulty_mode), fill - REACT), since_hand(hero, now)):
			_rush(e, d)
	if int(e.get_meta(WIN_LEG, -1)) != int(e.get_meta(LEG, 0)) and strike_in <= w \
			and opens(leg, e.has_meta(FOOLED), e.has_meta(SPENT)):
		_open(e, strike_in)


## 돌진 예고 동안 창이 열릴 때까지 반격을 잠근다 (12-25: 앞서 피해서 열린 반격을 예고 중에 써 버려 창을 잃던 것이 연타 손의 65%).
## 잠긴 동안의 탭은 평타다 — 반격이 나가지 않으니 창도 안 잃는다 (서두름 구간만 그대로). 창이 열리면 _open이 푼다.
static func _shut(e: Enemy, off := false) -> void:
	var p := MetaRef.valid(e.target) as Node
	var c := p.get_node_or_null("SkillCaster") as SkillCaster if p else null
	if c == null:
		return
	var open := int(e.get_meta(WIN_LEG, -1)) == int(e.get_meta(LEG, 0)) and not e.has_meta(MOVE_UNTIL)
	c.counter_shut_until = EnemyAttack.now_sec() + SHUT_KEEP if not off and _final(e) and not open else -INF


## 범위가 굳을 때 글: 아직 받아칠 수 있는 진짜 돌진이면 새 글 없음 (창보다 0.2~0.3초 앞이라 치라고 하면 이르다 — '길이 다 차면 반격'이 남아 있고,
## 가짜 다리 뒤면 그 글을 다시), 서둘러 창을 잃었으면 그 까닭까지 (굳는 틀과 서두른 틀이 같아 '내달려라'가 덮던 것), 아니면 '내달려라'.
static func lock_text(e: Enemy) -> String:
	var d := BossPilsalAnswer.data_of(e)
	var can := on(e) and d != null and d.hasty_sec > 0.0 and _leg(e) == Leg.REAL and not e.has_meta(SPENT) and not e.has_meta(FOOLED)
	if on(e) and d != null and d.hasty_sec > 0.0 and e.has_meta(SPENT) and not e.has_meta(FOOLED):
		return d.hasty_text
	if on(e) and d != null and d.hasty_sec > 0.0 and _leg(e) != Leg.REAL:
		return ""  # 치지 않는 가짜 다리: 여기서 내닫기를 쓰게 하지 않는다 (12-28)
	var f := BossFrame.of(e)
	if not can and f and f.pilsal_lock_text != "":
		return f.pilsal_lock_text
	if can:
		return d.hint if int(e.get_meta(LEG, 0)) > 0 and HintRule.tells(e) else ""
	return "내달려라"


## 돌진을 내닫기로 피했을 때 "피했다" 아래 뒤따를 한마디 (PilsalResult.dodged). 한 판에 dodged_times번, 지옥(답 글이 처음뿐인 난이도)은 없음.
static func dodged_word(e: Enemy) -> String:
	var d := BossPilsalAnswer.data_of(e) if on(e) else null
	var n := int(e.get_meta(TOLD, 0)) if d else 0
	if d == null or d.dodged_text == "" or n >= d.dodged_times or e.difficulty_mode >= HintRule.DATA.answer_first_from:
		return ""
	e.set_meta(TOLD, n + 1)
	return d.dodged_text


## 순수: 창까지 left초 남았는데 손이 나갔나 (since = 마지막 손놀림 뒤 초). 구간 안에서 막 나간 것만 — 구간 앞에 치던 손은 봐준다.
static func hasty(left: float, zone: float, since: float) -> bool:
	return zone > 0.0 and left > 0.0 and left <= zone and since <= minf(HAND_FRESH, zone - left)


## 손이 마지막으로 친 뒤 흐른 초 (저절로 나가는 평타·4타·내닫기 기술은 뺌).
static func since_hand(p: Player, now: float) -> float:
	if p == null:
		return INF
	var c := p.get_node_or_null("SkillCaster") as SkillCaster
	return now - c.hand_at if c else INF


## 서둘렀다: 이 돌진엔 창이 없다 (내닫기로 길 밖이 살 길), 차오르던 띠가 멎는다.
static func _rush(e: Enemy, d: PilsalAnswerData) -> void:
	e.set_meta(SPENT, true)
	e.set_meta(RUSHES, int(e.get_meta(RUSHES, 0)) + 1)
	_halt_fill(e)
	BigBeatCueView.stagger(e, d.hasty_text, 0.9, LONG_PX, 0.2)


## 다리 시작: 창 열 때(OPEN_AT)와 띠 차오름 (시작 → 창 열림). 창 없는 다리(속음·헛나감 뒤 진짜)는 안 참.
static func _begin_fill(e: Enemy, d: PilsalAnswerData) -> void:
	var a := e.attack
	var leg := _leg(e)
	var left := a._timer - (PAD if leg != Leg.REAL else 0.0)
	var open := open_before(d.counter_window(e.difficulty_mode) + d.counter_grace, left, d.fill_min)
	var now := EnemyAttack.now_sec()
	e.set_meta(OPEN_AT, open)
	e.set_meta(FILL_FROM, now)
	e.set_meta(FILL_TO, now + left - open)
	var stop := 1.0
	if leg == Leg.FEINT:
		stop = d.fill_feint_stop
	elif leg == Leg.BEND:
		stop = d.fill_bend_stop
	elif not opens(leg, e.has_meta(FOOLED), e.has_meta(SPENT)):
		stop = 0.0
	e.set_meta(FILL_STOP, stop)


## 헛나감: 차오르던 띠가 그 자리에서 멎는다 (다 안 참 = 창 없음).
static func _halt_fill(e: Enemy) -> void:
	if e.has_meta(FILL_FROM):
		var k := fill_k(EnemyAttack.now_sec(), float(e.get_meta(FILL_FROM)), float(e.get_meta(FILL_TO)), float(e.get_meta(FILL_STOP, 1.0)))
		e.set_meta(FILL_STOP, minf(k, 0.999))


static func _pad(a: EnemyAttack) -> void:
	a._timer += PAD
	a._windup_total += PAD


## 반격 창을 연다: 반격 단추 + 공용 몸 번쩍.
static func _open(e: Enemy, secs: float) -> void:
	var now := EnemyAttack.now_sec()
	e.set_meta(WIN_LEG, int(e.get_meta(LEG, 0)))
	e.set_meta(WIN_FROM, now)
	e.set_meta(WIN_TO, now + secs)
	var p := MetaRef.valid(e.target) as Node
	var caster := p.get_node_or_null("SkillCaster") as SkillCaster if p else null
	if caster:
		caster.counter_shut_until = -INF
		caster.open_counter(secs)
		caster.combo.buffer(0.0)  # 기억해 둔 앞 탭이 창이 열리자마자 저절로 받아치지 않게 (12-23 검토)
		if _leg(e) == Leg.REAL:  # 띠가 다 찬 순간: 3번 단추가 불빛으로 한 번 (페인트 창엔 없음 — 띠도 안 참)
			caster.counter_beat_until_ms = GameTime.now_ms() + GLOW_MS  # 판 시계 (시뮬 시계가 있으면 그것, 단추 불빛과 같은 시계)
	if _leg(e) == Leg.REAL:
		_say_now(e, secs)
	BossCounter.flash(e, secs)


## 순수: 창 글의 크기 — 두 마디 글은 화면 너비 안에 (12-25: 크게 쓰니 '내달려라'가 잘렸다).
static func open_px(text: String) -> int:
	return OPEN_PX if text.length() < 7 else LONG_PX


## 창이 열린 순간의 글: 반격과 내닫기 둘 다 (내닫기도 살 길인데 몰랐다, 사용자 23).
static func _say_now(e: Enemy, secs: float) -> void:
	var d := BossPilsalAnswer.data_of(e)
	if d and d.open_text != "":
		BigBeatCueView.stagger(e, d.open_text, secs, open_px(d.open_text), 0.2)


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
	_begin_fill(e, d)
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
		_halt_fill(e)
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
		fb.fx.add_ring(meet, d.block_px * 0.22 if d else 60.0, 0.15, Color(1, 1, 1, 0.95))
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
	if on(e):
		_shut(e, true)
	for k in [ON, LEGS, LEG, SERIAL, MOVE_UNTIL, WIN_LEG, WIN_TO, WIN_FROM, FOOLED, SPENT, FILL_FROM, FILL_TO, FILL_STOP, OPEN_AT]:
		e.remove_meta(k)
