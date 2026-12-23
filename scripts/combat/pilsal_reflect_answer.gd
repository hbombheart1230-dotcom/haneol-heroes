class_name PilsalReflectAnswer
extends RefCounted
## 필살 답 REFLECT (오시와케 신호 불화살): 기 모으는 동안 느리고 큰 불화살을 count발 쏜다. 내달아 몸으로 받으면 튕겨내기(ArrowDeflect)로
## 되날아가고, 그렇게 reflect_need번 우두머리를 맞히면 답이다 (사용자 23 "두세 개 정도": 한 발이면 패다가 저절로 풀렸다).
## 불화살은 높이 떠서 나와 reflect_min_px부터 낮아진다: 대장에게 붙어 패는 손 위로는 지나가고, 물러난 손만 되받는다 (붙어 패기 저절로 39%).
## 풀림은 BossPilsalAnswer.REFLECTED로 알린다 (left가 읽음).

const HITS := &"pilsal_reflect_hits"
const COUNT_AT := &"pilsal_reflect_count_at"  # 푸는 법 글 뒤 수 글로 바꾸는 때
const HINT_SEC := 1.8
const OVER := &"pilsal_reflect_over"
const OVER_PX := 60.0


## 답 창을 연 뒤 (푸는 법 글이 이미 떠 있으면 HINT_SEC초 뒤 수 글로).
static func start(e: Enemy, d: PilsalAnswerData) -> void:
	e.set_meta(BossPilsalAnswer.SHOTS_LEFT, d.count)
	e.set_meta(BossPilsalAnswer.NEXT_SHOT, EnemyAttack.now_sec() + d.shot_first)
	e.remove_meta(BossPilsalAnswer.REFLECTED)
	e.set_meta(HITS, 0)
	PilsalReflectView.make(e, d.reflect_min_px)
	if e.has_meta(BossPilsalAnswer.HINT_NOW):
		e.set_meta(COUNT_AT, EnemyAttack.now_sec() + HINT_SEC)
	else:
		_show(e, d)


static func tick(e: Enemy) -> void:
	if e.has_meta(COUNT_AT) and EnemyAttack.now_sec() >= float(e.get_meta(COUNT_AT)):
		_show(e, BossPilsalAnswer.data_of(e))
	_shoot_due(e)


## 아직 높이 뜬 불화살이 영웅 위로 지나간다: 너무 가까워서 못 받는 것 (EnemyArrow.step, 발마다 한 번).
static func passes_over(a: EnemyArrow) -> void:
	if a.has_meta(OVER) or not a.has_meta(BossPilsalAnswer.SHOT) or a.target.is_dashing() or a.global_position.distance_to(a.target.global_position) > OVER_PX:
		return
	a.set_meta(OVER, true)
	PilsalWhy.say(BossPilsalAnswer.data_of(MetaRef.valid(a.shooter) as Enemy), a.target.global_position + PilsalWhy.BELOW)


## 되받은 답 탄이 우두머리를 맞혔다 (ArrowDeflect._hit).
static func hit(e: Enemy) -> void:
	var d := BossPilsalAnswer.data_of(e)
	if d == null or not BossPilsalAnswer.answering(e) or not e.has_meta(HITS):
		return
	var n := int(e.get_meta(HITS)) + 1
	e.set_meta(HITS, n)
	if n >= d.reflect_need(e.difficulty_mode):
		e.set_meta(BossPilsalAnswer.REFLECTED, true)
	_show(e, d)


## 위 띠 글 '되받아쳐라 1/2' (답 창 끝까지).
static func _show(e: Enemy, d: PilsalAnswerData) -> void:
	e.remove_meta(COUNT_AT)
	var secs := float(e.get_meta(BossPilsalAnswer.UNTIL, 0.0)) - EnemyAttack.now_sec()
	if d and secs > 0.0:
		var word := Loc.t("되받아쳐라 %d/%d") % [int(e.get_meta(HITS, 0)), d.reflect_need(e.difficulty_mode)]
		var teach := e.has_meta(BossPilsalAnswer.HINT_NOW)  # 처음 몇 번은 푸는 법을 창 끝까지 같이 (12-24: 1.8초 뒤 수만 남아 어떻게인지 사라짐)
		BigBeatCueView.stagger(e, Loc.t(d.hint) + "\n" + word if teach else word, secs, d.hint_px if teach else 76, 0.2)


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
	a.add_to_group(BossPilsalAnswer.GROUP)
	e.get_parent().add_child(a)
	if Feedback.instance:
		Feedback.instance.play(d.shot.strike_sfx if d.shot.strike_sfx != &"" else &"e_bow", 0.0, 0.8)


static func clear(e: Enemy) -> void:
	for k in [BossPilsalAnswer.SHOTS_LEFT, BossPilsalAnswer.REFLECTED, HITS, COUNT_AT]:
		e.remove_meta(k)
