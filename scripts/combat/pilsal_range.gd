class_name PilsalRange
extends RefCounted
## 필살 범위 (12-17 사용자 "필살 범위를 각각 예고 주고 그 밖으로 내닫기로 뛰쳐나가면 살려는 드릴게"): 반드시 맞는 마지막 타의 실제 범위.
## 기 모으는 동안 영웅을 따라다니다가 치기 lock초 전에 굳는다 (북 + 테 번쩍). 칠 때 굳은 범위 밖이면 피해 없음·그로기 없음·작은 '피했다'.
## 굳을 때 영웅에서 가장 가까운 범위 끝까지 exit px — 걸어서는 못 나가고 내닫기 한 번이면 나가게 (넷 다, 셈은 boss_pilsal_plan_12-17.md):
## 반응 0.25초·굳은 뒤 0.8초 → 걸어서 최대 216 (순신) < 280 < 내닫기 최소 340 (광개토).
## 모양 (BossFrameData.pilsal_range_kind): 1 원 (영웅 둘레) · 2 돌진 띠 (우두머리→영웅 줄을 따라 긴 띠, 옆으로 나감) ·
## 3 쓸기 띠 (그 줄을 가로지르는 띠, 앞뒤로 나감) · 4 반쪽 · 5 엇갈린 두 줄 · 6 가로지르는 띠 · 7 한 자리만 삶 · 8 등 뒤만 삶 · 9 골목 둘만 삶 · 10 금 셋 · 11 두 번 떨어짐 · 12 접힘 (12-23, 셈은 PilsalShape).

enum Kind { NONE, CIRCLE, CHARGE, SWEEP, HALF, CROSS, LANE, POCKET, FAN, PAIR, RAYS, TWICE, FOLD }

const CENTER := &"pilsal_range_center"
const DIR := &"pilsal_range_dir"
## 새 모양 (PilsalShape): 살 곳 끝까지 (좁은 곳에서는 틀 값보다 짧다) · 트인 살 곳들 (영웅에서 벡터, 예고 화살·봇이 봄).
const EXIT := &"pilsal_range_exit"
const FELL := &"pilsal_range_fell"  # 11: 살 곳 쪽에 먼저 떨어졌다 (이제 거기가 산다)
const OUTS := &"pilsal_range_outs"
const RANGE_FOR := &"pilsal_answer_range_for"  # 범위 예고를 띄울 창 끝
const LOCK_AT := &"pilsal_range_lock_at"
const LOCKED := &"pilsal_range_locked"
const VIEW := &"pilsal_range_view"
const HIT_AT := &"pilsal_range_hit_at"  # [예고 번호, 가운데, 살 곳까지 px]: 걷힌 뒤에 그리는 그림이 읽는다 (struck)
const DODGED := &"pilsal_range_dodged"  # 기록 (시험·영상)
## 작은 필살 '삼·이·일' (12-17): 이미 띄운 수 (남은 시간은 PilsalTime).
const COUNTED := &"pilsal_range_counted"
const COUNT_FROM := &"pilsal_range_count_from"  # 이때부터 셈 ('못 숨었다!' 같은 까닭 글을 먼저 읽게)
const READ := 0.9


static func kind_of(e: Enemy) -> int:
	var f := BossFrame.of(e)
	return f.pilsal_range_kind if f else 0


static func active(e: Enemy) -> bool:
	return e != null and is_instance_valid(e) and e.has_meta(CENTER)


## 순수: p가 범위 안인가 (center = 굳을 때 영웅 자리, dir = 우두머리→영웅 단위, exit = 가장 가까운 끝까지).
static func inside(kind: int, center: Vector2, dir: Vector2, exit: float, p: Vector2, size: float = 0.0) -> bool:
	if PilsalShape.made(kind):
		return PilsalShape.inside(kind, center, dir, exit, p, size)
	var d := p - center
	match kind:
		Kind.CIRCLE:
			return d.length() < exit
		Kind.CHARGE:
			return absf(d.dot(dir.orthogonal())) < exit
		Kind.SWEEP:
			return absf(d.dot(dir)) < exit
	return true


## 범위를 띄운다 (답 창 열림·셈 실패 — 반드시 맞는 필살이 걸린 동안). 모양이 없는 틀이면 아무것도 안 함.
static func start(e: Enemy, countdown: bool = false) -> void:
	if countdown and kind_of(e) != Kind.NONE:
		e.set_meta(COUNTED, 0)
	if kind_of(e) == Kind.NONE or active(e):
		return
	var p := MetaRef.valid(e.target) as Player
	e.remove_meta(DIR)
	_put(e, p)
	e.remove_meta(LOCKED)
	e.remove_meta(LOCK_AT)
	var v := PilsalRangeView.make(e)
	if v:
		e.set_meta(VIEW, v)


## 예고를 보일 때인가: 마지막 타까지 pilsal_range_show초 안 (앞 타들의 원과 겹치지 않게). 굳었거나 시마즈 반격(제 박자)이면 늘.
static func shown(e: Enemy) -> bool:
	var f := BossFrame.of(e)
	return e.has_meta(LOCKED) or PilsalCounterAnswer.on(e) or f == null or PilsalTime.left(e) <= f.pilsal_range_show


## 영웅 자리에 놓는다 (굳기 전 매 틱).
static func _put(e: Enemy, p: Player) -> void:
	e.set_meta(CENTER, p.global_position if p else e.global_position)
	var f := BossFrame.of(e)
	if p == null or not PilsalShape.made(kind_of(e)):
		e.set_meta(DIR, _dir(e, p))
		return
	var like := f.pilsal_range_prefer
	if e.has_meta(PilsalHop.FROM):  # 이미 뛰었다: 내려앉을 쪽을 바꾸지 않는다 (막히지 않는 한)
		like = PackedFloat32Array([rad_to_deg((e.get_meta(DIR) as Vector2).angle())])
	var at := PilsalShape.place(f.pilsal_range_kind, p.global_position, e.global_position, like, f.pilsal_range_exit,
		e.get_meta(DIR, Vector2.ZERO), PilsalPushPlan.space_of(e, p), f.pilsal_range_size)
	e.set_meta(DIR, at["dir"])
	e.set_meta(EXIT, at["exit"])
	e.set_meta(OUTS, at["outs"])


## 큰 필살의 범위 예고는 답 창의 끝 무렵에만 (메인 12-23: 창 내내 영웅을 따라다녀 답 — 덩굴 밑그림·밧줄 — 을 가렸다). 창 끝이 늘었으면 (다 풀고 마무리 장면 중) 걷는다.
static func near_end(e: Enemy, d: PilsalAnswerData) -> void:
	if d.no_escape or not e.has_meta(RANGE_FOR):
		return
	var end := float(e.get_meta(BossPilsalAnswer.UNTIL, INF))
	if end != float(e.get_meta(RANGE_FOR)):
		clear(e)
	elif not active(e) and end - EnemyAttack.now_sec() <= d.range_lead:
		start(e)


## 살 곳 끝까지 (px).
static func exit_of(e: Enemy) -> float:
	var f := BossFrame.of(e)
	return float(e.get_meta(EXIT, f.pilsal_range_exit if f else 280.0))


## 살 곳의 크기 (모양마다: 7 반지름 px · 8 반각 도).
static func size_of(e: Enemy) -> float:
	var f := BossFrame.of(e)
	return f.pilsal_range_size if f else 0.0


static func _dir(e: Enemy, p: Player) -> Vector2:
	if p == null or p.global_position.distance_squared_to(e.global_position) < 1.0:
		return Vector2.DOWN
	return (p.global_position - e.global_position).normalized()


## 마지막 타 예고 (BossPilsalAnswer.on_final_windup): left초 뒤 친다 → lock초 전에 굳힌다.
static func lock_before(e: Enemy, left: float) -> void:
	if not active(e):
		return
	var f := BossFrame.of(e)
	e.set_meta(LOCK_AT, EnemyAttack.now_sec() + maxf(left - (f.pilsal_range_lock if f else 0.8), 0.0))


## 매 틱 (BossPilsalAnswer.tick 밖에서도 — BossFrame.tick): 굳기 전엔 영웅을 따라간다.
static func tick(e: Enemy) -> void:
	_countdown(e)  # 셈은 범위가 없는 필살 (못 숨은 죽림공)에도 (12-24 사용자 "예고가 안 보여, 카운트도")
	if not active(e):
		return
	if e.has_meta(LOCKED):
		PilsalHop.tick(e)  # 늦은 타: 바로 굳었으면 마저 뛴다
		_first_fall(e)
		return
	var p := MetaRef.valid(e.target) as Player
	if p:
		_put(e, p)
		PilsalHop.tick(e)
	if (kind_of(e) == Kind.CIRCLE or PilsalShape.made(kind_of(e))) and e.attack and e.attack.has_meta(BossPilsalAnswer.ATTACK_MUST) \
			and e.attack.data.kind != EnemyAttackData.Kind.CHARGE:  # 돌진은 제 자리에서 (갈로한 12-22: 영웅 자리에서 560px 더 달려 화면 밖까지 가던 것)
		e.attack.aim_origin = e.get_meta(CENTER)  # 원 필살: 마지막 타의 제 예고·물보라가 범위와 같은 자리에 (걸어 나가도 거기 떨어져 맞는 것이 보임)
	if e.has_meta(LOCK_AT) and EnemyAttack.now_sec() >= float(e.get_meta(LOCK_AT)):
		e.set_meta(LOCKED, true)
		var v := MetaRef.live(e, VIEW) as PilsalRangeView
		if v:
			v.lock()
		PilsalShapeFx.creep(e)
		if Feedback.instance:
			Feedback.instance.play_db(&"gugak_buk", 9.0, 1.1)  # 굳음: 북 한 번 (지금 내달아라)
		var word := PilsalCounterAnswer.lock_text(e)
		if word != "" and int(e.get_meta(COUNTED, 0)) >= 3:  # 굳는 때가 '일'과 겹친다: 셈을 지우지 않고 같이
			word = "%s · %s" % [Loc.t("일"), Loc.t(word)]
		BigBeatCueView.stagger(e, word, 0.8, 84 if word.length() < 6 else PilsalCounterAnswer.LONG_PX, 0.2)  # 12-17 검토 둘 다: 굳을 때 무엇을 할지 글로 (빨강 아님)


## 두 번 떨어지는 필살 (11, 오시와케): 굳고 pilsal_range_first초 뒤 살 곳 쪽에 먼저 떨어진다. 그때 거기 있으면 다치고 (끝타보다 약하게), 그 뒤로는 산다.
static func _first_fall(e: Enemy) -> void:
	var f := BossFrame.of(e)
	if f == null or f.pilsal_range_kind != Kind.TWICE or e.has_meta(FELL) or EnemyAttack.now_sec() < float(e.get_meta(LOCK_AT)) + f.pilsal_range_first:
		return
	e.set_meta(FELL, true)
	var p := MetaRef.valid(e.target) as Player
	if p and not p.is_dead() and not inside(Kind.HALF, e.get_meta(CENTER), e.get_meta(DIR), exit_of(e), p.global_position):
		p.apply_hit(maxi(roundi(p.health.max * f.pilsal_first_frac), 1), &"pilsal_first")
	if Feedback.instance:
		Feedback.instance.play(&"e_bow", 0.0, 0.7)
		Feedback.instance.add_trauma(Feedback.instance.feel.poise_trauma)


## 지금 굳힌다 (PilsalLateBlow: 접히는 필살의 늦은 타).
static func lock_now(e: Enemy) -> void:
	if active(e) and not e.has_meta(LOCKED):
		e.set_meta(LOCK_AT, EnemyAttack.now_sec())
		tick(e)


## 답을 놓친 큰 필살도 센다 (BossPilsalAnswer.fail). told = 까닭 글이 떠 있음.
static func count(e: Enemy, told: bool) -> void:
	e.set_meta(COUNTED, 0)
	e.set_meta(COUNT_FROM, EnemyAttack.now_sec() + (READ if told else 0.0))


## 반드시 맞는 타 3·2·1초 전에 큰 붓 글 '삼'·'이'·'일' (늦게 시작했으면 남은 수부터).
static func _countdown(e: Enemy) -> void:
	if not e.has_meta(COUNTED):
		return
	var n := int(e.get_meta(COUNTED, 0))
	if n >= 3:
		return
	var left := PilsalTime.left(e)
	if left <= 3.0 - float(n) and left > 0.0 and EnemyAttack.now_sec() >= float(e.get_meta(COUNT_FROM, 0.0)):
		n = clampi(3 - ceili(left), n, 2)
		e.set_meta(COUNTED, n + 1)
		BigBeatCueView.stagger(e, ["삼", "이", "일"][n], 0.85, 110, 0.2)  # 위 띠 (영웅을 가리지 않게)
		if Feedback.instance:
			Feedback.instance.play_db(&"gugak_buk", 9.0, 0.9 + 0.1 * float(n))


## 반드시 맞는 타가 칠 때 (BossPilsalAnswer.forced): 영웅이 범위 안이면 true. 범위가 없으면 늘 true.
static func hits(e: Enemy, p: Player) -> bool:
	if not active(e) or p == null:
		return true
	var hit := inside(kind_of(e), e.get_meta(CENTER), e.get_meta(DIR), exit_of(e), p.global_position, size_of(e))
	if not hit:
		e.set_meta(DODGED, int(e.get_meta(DODGED, 0)) + 1)
	return hit


## 반드시 맞는 마지막 타가 지금 친다 (BossPilsalAnswer.forced, 범위를 걷기 직전): 뒤이어 그리는 치는 그림이 읽을 맞은 자리와 살 곳까지의 거리를 남긴다.
## 늦은 타(PilsalLateBlow)는 적지 않는다 — 그때 예고 번호는 이미 다음 평소 공격의 것이다 (독립 검토 12-25).
static func note_hit(e: Enemy) -> void:
	if active(e) and e.attack:  # 못 나가는 필살은 굳은 범위 없이 가운데만 영웅 자리로 정해져 있다 (PilsalLateBlow.blow)
		e.set_meta(HIT_AT, [e.attack.windup_serial, e.get_meta(CENTER), exit_of(e)])


## 이번 타가 필살의 굳은 범위로 친 것이면 [가운데, 살 곳까지 px], 아니면 빈 배열.
static func struck(e: Enemy) -> Array:
	var was: Array = e.get_meta(HIT_AT, [])
	return was.slice(1) if not was.is_empty() and e.attack and int(was[0]) == e.attack.windup_serial else []


static func clear(e: Enemy) -> void:
	if e == null or not is_instance_valid(e):
		return
	var v := MetaRef.live(e, VIEW) as PilsalRangeView
	if v:
		v.queue_free()
	PilsalShapeFx.drop(e)
	PilsalHop.clear(e)
	for k in [CENTER, DIR, EXIT, OUTS, FELL, LOCK_AT, LOCKED, VIEW, COUNTED, COUNT_FROM]:
		e.remove_meta(k)
