class_name PilsalReflectAnswer
extends RefCounted
## 필살 답 REFLECT (오시와케 신호 불화살): 기 모으는 동안 느리고 큰 불화살을 count발 쏜다. 내달아 몸으로 받으면 튕겨내기(ArrowDeflect)로
## 되날아가고, 그렇게 reflect_need번 우두머리를 맞히면 답이다 (사용자 23 "두세 개 정도": 한 발이면 패다가 저절로 풀렸다).
## 대장에게서 reflect_min_px 물러난 손만 되받는다 (붙어 패기 저절로 39%). 재는 것은 **내닫기를 시작한 자리** — 불화살을 어디서 만나든 (in_place).
## 12-24: 불화살이 날아온 거리로 재니 글대로 불화살 쪽으로 내달으면 아직 높아서 지나갔고, 서 있으면 낮아지는 순간 맞았다 (사용자 "기꺾 안 걸려").
## 풀림은 BossPilsalAnswer.REFLECTED로 알린다 (left가 읽음).

const HITS := &"pilsal_reflect_hits"
const COUNT_AT := &"pilsal_reflect_count_at"  # 푸는 법 글 뒤 수 글로 바꾸는 때
const HINT_SEC := 1.8
## 남은 발을 다 되받아도 모자란다 (Late): 안 되는 답을 더 시키지 않는다.
const LATE := &"pilsal_reflect_late"
enum Late { NO, SHOTS, NONE }  # 아직 됨 · 모자라지만 불화살은 더 온다 · 올 것도 없다
const PAST_PX := 120.0  # 이만큼 지나간 불화살은 놓친 것으로 본다 (뒤쫓아 내달아 되받으면 수 글이 돌아온다)
const LATE_PX := 76
## 지옥: 불이 꺼져 오는 화살 (화살 meta) · 이번 창에서 몇 번째인가 (대장 meta, 0부터).
const DUD := &"pilsal_reflect_dud"
const DUD_NTH := &"pilsal_reflect_dud_nth"
const OVER := &"pilsal_reflect_over"
const OVER_PX := 60.0
## 내닫는 몸이 불화살에 닿는 덤 (px): 곁에 왔을 때 옆·뒤로 내달아도 받아진다. AFTER_DASH = 막 끝난 내닫기도 받는 시간(초).
const CATCH_PX := 60.0
const AFTER_DASH := 0.1
const COUNT_PX := 96  # 하나라도 되받은 뒤의 수 글
const MARK_PX := 120  # 대장 곁 1/2
const GOLD := Color(1.0, 0.82, 0.35)


## 답 창을 연 뒤 (푸는 법 글이 이미 떠 있으면 HINT_SEC초 뒤 수 글로).
static func start(e: Enemy, d: PilsalAnswerData) -> void:
	e.set_meta(BossPilsalAnswer.SHOTS_LEFT, d.count)
	e.set_meta(BossPilsalAnswer.NEXT_SHOT, EnemyAttack.now_sec() + d.shot_first)
	e.remove_meta(BossPilsalAnswer.REFLECTED)
	e.set_meta(HITS, 0)
	e.remove_meta(LATE)
	e.remove_meta(DUD_NTH)
	if not d.dud_shots.is_empty():
		e.set_meta(DUD_NTH, d.dud_shots[mini(int(FightRng.f() * d.dud_shots.size()), d.dud_shots.size() - 1)])
	PilsalReflectView.make(e, d.reflect_min_px)
	if e.has_meta(BossPilsalAnswer.HINT_NOW):
		e.set_meta(COUNT_AT, EnemyAttack.now_sec() + HINT_SEC)
	else:
		_show(e, d)  # '꺾어라!' 머리 글이 곧바로 덮으므로 그 뒤에 한 번 더 (지옥 둘째부터 수가 안 보였다, 12-28)
		e.set_meta(COUNT_AT, EnemyAttack.now_sec() + PilsalTell.DATA.head_secs)


static func tick(e: Enemy) -> void:
	if e.has_meta(COUNT_AT) and EnemyAttack.now_sec() >= float(e.get_meta(COUNT_AT)):
		_show(e, BossPilsalAnswer.data_of(e))
	_shoot_due(e)
	_drop_count(e)


## 셀 수 없게 되면 '되받아쳐라'를 거둔다: 불화살이 더 오면 '내달려라'(내달으면 안 맞는다), 다 갔으면 글 없이 굳을 때의 글을 기다린다. 지옥처럼 푸는 법을 안 말하는 판은 수만 거둔다.
static func _drop_count(e: Enemy) -> void:
	var now := late(e)
	if now == int(e.get_meta(LATE, Late.NO)):
		return
	e.set_meta(LATE, now)
	if now == Late.NO:
		_show(e, BossPilsalAnswer.data_of(e))
		return
	e.remove_meta(COUNT_AT)
	var secs := float(e.get_meta(BossPilsalAnswer.UNTIL, 0.0)) - EnemyAttack.now_sec()
	if now == Late.SHOTS and secs > 0.0 and HintRule.tells(e):
		BigBeatCueView.stagger(e, "내달려라", secs, LATE_PX, 0.2)
	else:
		BigBeatCueView.dismiss(e)


## 되받은 수 + 아직 안 쏜 발 + 날아오는 발 + 되날아가는 획이 푸는 수에 닿는가 (글만 고른다: 판정은 그대로).
static func late(e: Enemy) -> Late:
	var d := BossPilsalAnswer.data_of(e)
	if d == null or not e.has_meta(HITS) or e.has_meta(BossPilsalAnswer.REFLECTED):
		return Late.NO
	var more := int(e.get_meta(BossPilsalAnswer.SHOTS_LEFT, 0))
	if int(e.get_meta(DUD_NTH, -1)) >= d.count - more:
		more -= 1  # 아직 안 쏜 꺼진 발
	var want := d.reflect_need(e.difficulty_mode) - int(e.get_meta(HITS))
	if more >= want or not e.is_inside_tree():
		return Late.NO
	var coming := more
	var back := 0
	for n in e.get_tree().get_nodes_in_group(BossPilsalAnswer.GROUP):
		if n.is_queued_for_deletion():
			continue
		if n is EnemyArrow and n.shooter == e and not n.has_meta(DUD):
			var off: Vector2 = n.target.global_position - n.global_position if is_instance_valid(n.target) else Vector2.ZERO
			coming += 0 if off.dot(n.direction) < 0.0 and off.length() > PAST_PX else 1
		elif n is ArrowDeflect and n.shooter_ref.get_ref() == e and not n.hit_done:
			back += 1
	if coming + back >= want:
		return Late.NO
	return Late.SHOTS if coming > 0 else Late.NONE


## 지금 이 영웅이 불화살을 되받을 자리인가: 대장에게서 px 물러나 있다 (내닫는 중이면 내닫기를 시작한 자리가). 바닥 금빛(PilsalReflectView)·불화살 높이·판정이 다 이것을 본다.
static func in_place(boss: Variant, p: Player, px: float) -> bool:
	var e := MetaRef.valid(boss) as Enemy
	if e == null:
		return true
	var at := p.dash_start_position() if p.in_dash_link(AFTER_DASH) else p.global_position  # 내닫는 중엔 시작한 자리만: 곁에서 아무 쪽으로나 튀어 나간 내닫기는 아님
	return at.distance_to(e.global_position) >= px


## 못 받은 까닭 (발마다 한 번, EnemyArrow.step): 높이 뜬 채 머리 위로 = 너무 가까움 · 낮은데 곁을 지나감 = 불화살로 내달아야.
static func watch(a: EnemyArrow, low: bool) -> void:
	if a.has_meta(OVER) or not a.has_meta(BossPilsalAnswer.SHOT):
		return
	var off := a.target.global_position - a.global_position
	if not low and off.length() <= OVER_PX:
		_say(a, false)
	elif low and a.traveled > 60.0 and off.dot(a.direction) < 0.0 and off.length() < 200.0:
		_say(a, true)


## 물러났는데 서서 맞았다.
static func stood(a: EnemyArrow) -> void:
	if not a.has_meta(OVER):
		_say(a, true)


static func _say(a: EnemyArrow, stood_there: bool) -> void:
	a.set_meta(OVER, true)
	var e := MetaRef.valid(a.shooter) as Enemy
	var d := BossPilsalAnswer.data_of(e)
	PilsalWhy.say(e, d, a.target.global_position + PilsalWhy.BELOW, d.why_text_2 if d and stood_there else "")


## 되받은 답 탄이 우두머리를 맞혔다 (ArrowDeflect._hit).
static func hit(e: Enemy) -> void:
	var d := BossPilsalAnswer.data_of(e)
	if d == null or not BossPilsalAnswer.answering(e) or not e.has_meta(HITS):
		return
	var n := int(e.get_meta(HITS)) + 1
	e.set_meta(HITS, n)
	if n >= d.reflect_need(e.difficulty_mode):
		e.set_meta(BossPilsalAnswer.REFLECTED, true)
	if int(e.get_meta(LATE, Late.NO)) == Late.NO:
		_show(e, d)
	_mark(e, n, d.reflect_need(e.difficulty_mode))


## 되받은 불화살이 꽂힌 대장 곁(영웅 반대쪽)에 크게 '1/2' (12-24: 위 띠 작은 글만으로는 셈이 안 보였다).
static func _mark(e: Enemy, n: int, need: int) -> void:
	var fb := Feedback.instance
	if fb == null or fb.fx == null or GameTime.clock.is_valid():
		return
	var p := MetaRef.valid(e.target) as Node2D
	var side := 1.6 if p and p.global_position.y < e.global_position.y else -2.2  # 영웅 반대쪽: '받아치기!' 글과 겹치지 않게
	PilsalWhy.word(fb.fx, e.global_position + Vector2(0, e.body_radius * EnemySprite.look(e) * side), "%d/%d" % [mini(n, need), need], GOLD, MARK_PX, 2.0)
	fb.add_trauma(0.25)


## 위 띠 글 '되받아쳐라 1/2' (답 창 끝까지).
static func _show(e: Enemy, d: PilsalAnswerData) -> void:
	e.remove_meta(COUNT_AT)
	var secs := float(e.get_meta(BossPilsalAnswer.UNTIL, 0.0)) - EnemyAttack.now_sec()
	if d and secs > 0.0:
		var word := (Loc.t("되받아쳐라 %d/%d") if HintRule.tells(e) else "%d/%d") % [int(e.get_meta(HITS, 0)), d.reflect_need(e.difficulty_mode)]
		var teach := e.has_meta(BossPilsalAnswer.HINT_NOW)  # 푸는 법을 보이는 판이면 창 끝까지 같이 (12-24: 1.8초 뒤 수만 남아 어떻게인지 사라짐)
		if int(e.get_meta(HITS, 0)) > 0:  # 하나 되받았으면 푸는 법은 안다: 수만 크게
			BigBeatCueView.stagger(e, word, secs, COUNT_PX, 0.2)
			return
		BigBeatCueView.stagger(e, Loc.t(d.hint) + "\n" + word if teach else word, secs, d.hint_px if teach else 76, 0.2)


## 꺼진 화살에 내달았다: 재만 흩어진다. 되날아가지 않고 세지도 않는다.
static func snuff(a: EnemyArrow) -> void:
	for i in 3:
		var way := a.direction.rotated((i - 1) * 0.7)
		Feedback.vfx_stroke(a.global_position, a.global_position + way * (70.0 - 12.0 * absf(i - 1)), 15.0, 0.35, Color(0.34, 0.33, 0.32, 0.9))
	if Feedback.instance:
		Feedback.instance.play(&"mat_ink", 0.0, 0.7)


## 때가 된 답 탄을 영웅에게 쏜다.
static func _shoot_due(e: Enemy) -> void:
	var n := int(e.get_meta(BossPilsalAnswer.SHOTS_LEFT, 0))
	if n <= 0 or EnemyAttack.now_sec() < float(e.get_meta(BossPilsalAnswer.NEXT_SHOT, INF)):
		return
	var d := BossPilsalAnswer.data_of(e)
	var p := MetaRef.valid(e.target) as Player
	if d == null or p == null or e.get_parent() == null:
		return
	e.set_meta(BossPilsalAnswer.SHOTS_LEFT, n - 1)
	e.set_meta(BossPilsalAnswer.NEXT_SHOT, EnemyAttack.now_sec() + d.shot_every)
	var a := EnemyArrow.new()
	var from := e.global_position + Vector2(0, -e.body_radius * EnemySprite.look(e) * 0.5)
	a.direction = (p.global_position - from).normalized()
	a.setup(p, from, d.shot)
	a.shooter = e
	a.volley_key = "pilsal_answer_%d_%d" % [e.get_instance_id(), roundi(EnemyAttack.now_sec() * 1000.0)]  # 발마다 따로: 남은 발 수로 지었더니 셋째 필살부터 같은 열쇠가 되받기 상한에 걸려 안 튕겼다
	a.visual_scale = d.shot_scale
	a.low_from = d.reflect_min_px
	a.set_meta(BossPilsalAnswer.SHOT, true)
	if d.count - n == int(e.get_meta(DUD_NTH, -1)):
		a.set_meta(DUD, true)
		a.set_meta(OVER, true)  # 못 받은 까닭을 말하지 않는다: 안 받는 것이 맞다
	a.add_to_group(BossPilsalAnswer.GROUP)
	e.get_parent().add_child(a)
	if Feedback.instance:
		Feedback.instance.play(d.shot.strike_sfx if d.shot.strike_sfx != &"" else &"e_bow", 0.0, 0.8)


static func clear(e: Enemy) -> void:
	for k in [BossPilsalAnswer.SHOTS_LEFT, BossPilsalAnswer.REFLECTED, HITS, COUNT_AT, DUD_NTH, LATE]:
		e.remove_meta(k)
