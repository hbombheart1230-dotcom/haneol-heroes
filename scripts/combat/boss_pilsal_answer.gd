class_name BossPilsalAnswer
extends RefCounted
## 필살 답 (12-17 사용자: "대장마다 제 답, 화면에 보이는 것" + "필살기가 발동되면 무조건 맞는다"): PilsalAnswerData.
## 답을 하면 금빛 '기세를 꺾었다' + 그로기 (12-17 사용자: 막아냄 없음 — 필살을 멈추는 것은 답뿐).
## 필살이 걸리면 (BossBigBeat._arm → start) 답 물체를 세우고 우두머리는 time초 기를 모은다. 물체를 다 깨면 필살 접힘 + 그로기.
## 시간이 지나면 물체가 걷히고, 마지막 칼(BossPilsalDodge.last)은 피할 수 없다 — 내닫기·무적을 무시하고 어디서든 맞는다 (EnemyAttackHit.strike).
## 셈(check_time) 실패도 틀의 pilsal_must_hit이면 같은 규칙. 겉모습(어둠·답만 밝게)은 waki-fx가 GROUP·UNTIL·MUST_HIT을 보고 얹는다.

## 답 물체 그룹 (답 창 동안만).
const GROUP := &"pilsal_answer"
## 우두머리 meta: 답 창 끝 (EnemyAttack.now_sec()).
const UNTIL := &"pilsal_answer_until"
## 우두머리 meta: 답을 못 해 마지막 칼이 반드시 맞는 동안 (실패 → 마지막 칼 친 뒤 BossBigBeat._finish까지).
const MUST_HIT := &"pilsal_must_hit"
## EnemyAttack meta: 이번 타는 반드시 맞는다 (마지막 칼 예고 때 MUST_HIT에서 옮김, 치면 지움).
const ATTACK_MUST := &"pilsal_must_strike"
## 우두머리 meta: 이번 큰 필살은 범위 밖으로 내달아도 맞는다 (PilsalAnswerData.no_escape, 답을 못 했을 때).
const SURE := &"pilsal_answer_sure"
const TARGETS := &"pilsal_answer_targets"
const HINTS := &"pilsal_answer_hints"
const HINT_NOW := &"pilsal_answer_hint_now"  # 이번 창에 안내 글을 보이는 중 (남은 수 글을 다시 쓸 때 같이)
## REFLECT: 답 탄 표시 (EnemyArrow·ArrowDeflect meta) · 우두머리 meta 남은 발 수·다음 발 시각·되받은 탄이 맞음.
const SHOT := &"pilsal_answer_shot"
const SHOTS_LEFT := &"pilsal_answer_shots_left"
const NEXT_SHOT := &"pilsal_answer_next_shot"
const REFLECTED := &"pilsal_answer_reflected"
## 기록 (시험·시뮬): 답함 / 못 함.
## 작은 필살 (답 물체 없음, 범위 + 셈만) 동안 · 광폭 큰 필살을 썼음 · 기록 작은 필살 수.
const SMALL := &"pilsal_answer_small"
const BIG_FRENZY := &"pilsal_answer_big_frenzy"
const SMALLS := &"pilsal_answer_smalls"
const BIGS := &"pilsal_answer_bigs"
const NO_TARGET: Array[PilsalAnswerData.Kind] = [PilsalAnswerData.Kind.HOOK, PilsalAnswerData.Kind.BANNERS, PilsalAnswerData.Kind.COUNTER,
	PilsalAnswerData.Kind.LOB, PilsalAnswerData.Kind.VINE, PilsalAnswerData.Kind.LURE]  # 세울 적 자료가 없는 답
const OK := &"pilsal_answer_ok"
## 우두머리 meta: 답 창 동안 제자리에 선다 (PilsalAnswerData.stand_still, Enemy가 걷기를 멈춤).
const STAND := &"pilsal_answer_stand"
const FAIL := &"pilsal_answer_fail"
const RANGE_FOR := &"pilsal_answer_range_for"  # 범위 예고를 띄울 창 끝


static func data_of(e: Enemy) -> PilsalAnswerData:
	var f := BossFrame.of(e)
	var d := f.pilsal_answer if f else null
	if d == null or d.kind == PilsalAnswerData.Kind.NONE:
		return null
	if d.kind in NO_TARGET or PilsalSpecialAnswer.is_special(d):
		return d
	return d if (d.shot if d.kind == PilsalAnswerData.Kind.REFLECT else d.target) else null


static func answering(e: Enemy) -> bool:
	return e != null and is_instance_valid(e) and e.has_meta(UNTIL)


## 필살이 걸렸다 (BossBigBeat._arm): 답 물체를 세우고 창 길이(초)를 돌려준다. 답이 없는 틀이면 0.
static func start(e: Enemy, label: String) -> float:
	var d := data_of(e)
	var sp := e.get_parent() as EnemySpawner if e else null
	if d == null or sp == null:
		return 0.0
	var list: Array[Enemy] = []
	if not big(e, d):  # 작은 필살: 답 물체 없이 범위 + '삼·이·일' (12-17)
		e.set_meta(SMALL, true)
		e.set_meta(SMALLS, int(e.get_meta(SMALLS, 0)) + 1)
		e.set_meta(TARGETS, list)
		e.set_meta(UNTIL, EnemyAttack.now_sec() + d.small_time)
		PilsalRange.start(e, true)
		BigBeatCueView.shout(e, label)
		return d.small_time
	return PilsalAnswerStart.begin(e, d, sp, label)  # 답 종류마다 세우기


## 이번 필살이 큰 것인가 (COUNT = 이번이 몇 번째, BossBigBeat._arm이 먼저 셈).
static func big(e: Enemy, d: PilsalAnswerData) -> bool:
	if d.big_first and int(e.get_meta(BossBigBeat.COUNT, 1)) <= d.big_count:
		return _note_big(e)
	if BossFrenzy.on(e) and e.difficulty_level >= d.big_frenzy_level and (d.big_frenzy_every or not e.has_meta(BIG_FRENZY)):
		e.set_meta(BIG_FRENZY, true)
		return _note_big(e)
	return false


## 기록: 답 창이 선 큰 필살 수 (봇 표·시험).
static func _note_big(e: Enemy) -> bool:
	e.set_meta(BIGS, int(e.get_meta(BIGS, 0)) + 1)
	return true


## 순수 (시험): 몇 번째·광폭·난이도로 큰 것인가 (광폭 큰 것은 한 번만이라 frenzy_used).
static func big_for(nth: int, frenzy: bool, level: int, d: PilsalAnswerData, frenzy_used: bool) -> bool:
	return (d.big_first and nth <= d.big_count) or (frenzy and level >= d.big_frenzy_level and (d.big_frenzy_every or not frenzy_used))


static func open_window(e: Enemy, d: PilsalAnswerData, label: String, list: Array[Enemy]) -> float:
	e.set_meta(TARGETS, list)
	var win := d.time_for(e.difficulty_mode if d.time_by_mode else e.difficulty_level, int(e.get_meta(HINTS, 0)) + 1)
	e.set_meta(UNTIL, EnemyAttack.now_sec() + win)
	if d.stand_still:
		e.set_meta(STAND, true)
	if d.fire_run_time > 0.0:
		FuseBlast.relight(e)  # 불이 달려가 터뜨릴 통이 늘 있게 (소다)
	e.set_meta(RANGE_FOR, e.get_meta(UNTIL))
	_show_range(e, d)
	PilsalHindranceRun.start(e)  # 원소 길막기 (구루시마 태풍 12-22, 없으면 그대로)
	BigBeatCueView.shout(e, label)
	var n := int(e.get_meta(HINTS, 0))
	e.remove_meta(HINT_NOW)
	if d.hint != "" and n < d.hint_times:
		e.set_meta(HINTS, n + 1)
		e.set_meta(HINT_NOW, true)
	_top_text(e, d, list.size() + PilsalSequence.more(e), win)
	return win


## 큰 필살의 범위 예고는 답 창의 끝 무렵에만 (메인 12-23: 창 내내 영웅을 따라다녀 답 — 덩굴 밑그림·밧줄 — 을 가렸다). 창 끝이 늘었으면 (다 풀고 마무리 장면 중) 걷는다.
static func _show_range(e: Enemy, d: PilsalAnswerData) -> void:
	if d.no_escape or not e.has_meta(RANGE_FOR):
		return
	var end := float(e.get_meta(UNTIL, INF))
	if end != float(e.get_meta(RANGE_FOR)):
		PilsalRange.clear(e)
	elif not PilsalRange.active(e) and end - EnemyAttack.now_sec() <= d.range_lead:
		PilsalRange.start(e)


## 위 띠 글: 안내(처음 몇 번) + 남은 답 물체 수 (count_text). 답 창 내내 (12-17 검토: 1초 만에 사라지고 영웅을 가림).
static func _top_text(e: Enemy, d: PilsalAnswerData, n: int, secs: float) -> void:
	var parts: PackedStringArray = []
	if e.has_meta(HINT_NOW):
		parts.append(d.hint)
	if d.count_text != "" and n > 0:
		parts.append(d.count_text % n)
	if not parts.is_empty() and secs > 0.0:
		BigBeatCueView.stagger(e, "  ·  ".join(parts), secs, d.hint_px, 0.2)


## 답 물체 하나가 꺾였다 (BossFlag.on_broken 등, 다음 틀에): 남은 수 글을 새로 쓴다.
## 지연 호출용: 약한 참조로 받아 풀린 우두머리는 건너뜀 (BossFlag.on_broken).
static func recount_ref(ref: WeakRef) -> void:
	var e: Enemy = ref.get_ref() as Enemy if ref else null
	if e:
		recount(e)


static func recount(e: Enemy) -> void:
	if e == null or not is_instance_valid(e) or not answering(e):
		return
	var d := data_of(e)
	if d and d.count_text != "":
		_top_text(e, d, left(e), float(e.get_meta(UNTIL, 0.0)) - EnemyAttack.now_sec())


## 답 물체 자리.
static func spots(d: PilsalAnswerData, e: Enemy, sp: EnemySpawner) -> PackedVector2Array:
	if d.kind == PilsalAnswerData.Kind.FAR:
		var out := PackedVector2Array()
		var view := view_rect()
		if d.far_spread:
			var from := BossFlagFar.fight_center(e)
			for p in PilsalFarSpot.spread(from.lerp(e.global_position, 0.5), from, e.global_position, d,
					view.grow_individual(-45, -80, -45, -30)):  # 몸이 다 보이게 (화면 끝·위 글 띠에 안 걸림)
				out.append(sp.safe_point(p, p, 40.0, 160.0))
			return out
		var hero := MetaRef.valid(e.target) as Player
		if d.min_boss_px > 0.0 and hero:  # 대장 반대편 멀리 (소다 12-22)
			var at := PilsalFarSpot.pick(hero.global_position, hero.global_position - e.global_position, d.far_px, d.min_boss_px, view, PilsalPushPlan.space_of(e, hero), hero.global_position)
			if at.is_finite():
				return PackedVector2Array([at])
		var mid := BossFlagFar.fight_center(e) if d.far_from_hero else BossFlagFar.center_of(sp, e)
		for p in BossFlagFar.points(mid, e.global_position, d.far_px, d.count):
			out.append(away_from(clamp_into(sp.safe_point(p, p, 40.0, 160.0), view), BossFlagFar.fight_center(e), d.hero_gap, view))  # 멀리 두되 화면 안 (12-17 영상: 280px 북수가 세로 화면 밖)
		return out
	return ring(e.global_position, e.body_radius * EnemySprite.look(e) * d.ring_mult + d.ring_px, d.count)


## 지금 보이는 전장 사각 (가장자리·위 HUD·아래 단추 띠를 뺀 안쪽). 카메라가 없으면 빈 사각.
static func view_rect() -> Rect2:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return Rect2()
	var vp := tree.root.get_viewport()  # 캔버스 변환으로 (카메라를 Feedback이 못 쥔 판에서도, 12-18 와키 안내와 같은 탈)
	var r := CameraView.rect(vp)  # 흔들림 뺀 화면 (연출이 판정에 새지 않게, 12-21)
	if r.size == Vector2.ZERO:
		r = vp.get_canvas_transform().affine_inverse() * vp.get_visible_rect()
	var size := r.size
	return Rect2(r.position + Vector2(54, size.y * 0.2), r.size - Vector2(108, size.y * 0.36))


## 순수: p가 영웅에게 gap보다 가까우면 영웅에서 멀어지는 쪽으로 gap까지 밀고 다시 사각 안으로 (12-18: 화면 안에 넣다가 북수가 영웅 곁에 붙어 서 있기만 해도 베어짐).
static func away_from(p: Vector2, hero: Vector2, gap: float, r: Rect2) -> Vector2:
	var dv := p - hero
	if gap <= 0.0 or dv.length() >= gap:
		return p
	var dir := dv.normalized() if dv.length() > 1.0 else Vector2.UP
	var q := clamp_into(hero + dir * gap, r)
	if q.distance_to(hero) < gap * 0.8:  # 가장자리에 막히면 반대쪽으로
		q = clamp_into(hero - dir * gap, r)
	return q


## 순수: p를 사각 안으로 (빈 사각이면 그대로).
static func clamp_into(p: Vector2, r: Rect2) -> Vector2:
	if not r.has_area():
		return p
	return p.clamp(r.position, r.end)


## 순수: center 둘레 r에 n개, 위(머리 쪽)부터 고르게.
static func ring(center: Vector2, r: float, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in maxi(n, 1):
		out.append(center + Vector2.from_angle(-PI * 0.5 + TAU * float(i) / float(maxi(n, 1))) * r)
	return out


## 물체 대신 제 판정으로 푸는 답 가운데 지금 도는 것 (침 · 덩굴 · 대숲): won과 tick()을 갖는다.
static func _runs(e: Enemy) -> Array:
	return [PilsalLobAnswer.of(e), PilsalVineAnswer.of(e), PilsalLureAnswer.of(e)].filter(func(r: Variant) -> bool: return r != null)


## 남은 답 물체 수 (REFLECT: 되받아 맞혔으면 0, 아니면 1).
static func left(e: Enemy) -> int:
	if e.has_meta(SHOTS_LEFT):
		return 0 if e.has_meta(REFLECTED) else 1
	if PilsalSpecialAnswer.on(e):
		return PilsalSpecialAnswer.left(e)
	if e.has_meta(SMALL):
		return 1  # 작은 필살: 답 없음 — 창이 끝나면 반드시 맞음 (범위 밖으로 내닫기만 살 길)
	for run: RefCounted in _runs(e):
		return 0 if run.get(&"won") else 1
	var n := 0
	for w: Variant in e.get_meta(TARGETS, []):
		if is_instance_valid(w) and not (w as Enemy).health.is_dead():
			n += 1
	return PilsalHookAnswer.left(e, n) if PilsalHookAnswer.on(e) else n + PilsalSequence.more(e)


## 매 틱 (BossFrame.tick): 다 깼으면 성공, 시간이 다 됐으면 실패.
static func tick(e: Enemy) -> void:
	if e.health == null or e.health.is_dead():  # 필살 중에 쓰러짐: 답 물체·범위·반드시 맞음을 남기지 않는다 (12-22 검토, 12-23 창 뒤·시마즈까지)
		if answering(e) or e.has_meta(MUST_HIT) or PilsalCounterAnswer.on(e) or PilsalRange.active(e):
			clear(e)
		return
	PilsalRange.tick(e)  # 범위는 답 창 뒤 (마지막 타까지)도 따라가다 굳는다
	PilsalCounterAnswer.tick(e)  # 반격 답은 창 없이 마지막 칼 예고 동안 (12-20)
	BossFlagSweep.tick(e)  # 군기 다 꺾기: 미뤄 둔 기꺾 (12-22)
	if not answering(e):
		return
	PilsalReflectAnswer.tick(e)
	_show_range(e, data_of(e))
	for run: RefCounted in _runs(e):
		run.call(&"tick")
	if not answering(e):  # 답이 스스로 놓아줌 (let_go)
		return
	PilsalHookAnswer.tick(e)
	PilsalHindranceRun.tick(e)
	PilsalTargetRules.tick(e, data_of(e), e.get_meta(TARGETS, []))
	PilsalSequence.tick(e)
	PilsalSpecialAnswer.tick(e)
	if left(e) == 0:
		if PilsalFinishRush.hold(e, data_of(e)) or PilsalFireRun.hold(e, data_of(e)):
			return
		e.remove_meta(UNTIL)
		e.set_meta(OK, int(e.get_meta(OK, 0)) + 1)
		if PilsalHookAnswer.on(e):
			PilsalHookAnswer.snapped(e)  # 사슬 끊김 그림 (기꺾 앞)
		_clear(e)
		break_now(e)
		PilsalPayoff.play(e, data_of(e))  # 부서진 것 → 대장 (12-22). 기꺾 뒤에: 앞이면 휘청이 밀려남을 멈춘다
	elif EnemyAttack.now_sec() >= float(e.get_meta(UNTIL)):
		e.remove_meta(UNTIL)
		var big_missed := not e.has_meta(SMALL)
		if big_missed:
			e.set_meta(FAIL, int(e.get_meta(FAIL, 0)) + 1)
		_clear(e)
		fail(e, big_missed)


## 답도 벌도 없이 필살을 접는다 (죽림공이 낫을 빼고 이어감, 12-23): 기꺾·반드시 맞는 타·쓰러짐 창 없음.
static func let_go(e: Enemy) -> void:
	var b := BossBigBeat.of(e)
	if b:
		b.fold()
	else:
		clear(e)


## 우두머리에게 먹힌 답 (12-17 사용자 '나'): 금빛 '기세를 꺾었다' + 그로기, 필살 중이면 접힘. 와키 군기 셋도 (BossFlag.on_broken).
static func break_now(e: Enemy) -> void:
	PilsalRange.clear(e)
	var d := data_of(e)
	e.set_meta(BossFrameCalls.DELAY, d.call_delay if d else 0.0)  # 무너지는 장면 뒤에 졸병 (BossFrameCalls.on_groggy)
	BossPilsalDodge.open_groggy(e)
	e.remove_meta(BossFrameCalls.DELAY)
	PilsalIceSink.on_break(e)  # 모용희: 금 간 얼음이 꺼져 허리까지 빠짐 (그림만)
	PilsalPolePin.on_break(e)  # 와키: 꺾은 깃대가 옷자락을 박음 (그림만)
	_end_chain(e)


static func _end_chain(e: Enemy) -> void:
	var b := BossBigBeat.of(e)
	if b and (b.state == BossBigBeat.State.RUN or b.state == BossBigBeat.State.FIGHT):  # 와키 창 동안 싸움 (12-17)
		b.finish_now()


## 다 풀었는데 마무리 장면이 답 창보다 길면: 장면이 끝날 때까지 필살 첫 칸을 시작하지 않는다 (끝 무렵에 풀면 장면 중에 사냥개가 나오던 것, 12-22).
static func hold_back(e: Enemy, seconds: float) -> void:
	if e and e.attack:
		e.attack.hold_cue(seconds)


## 답을 아직 못 본 큰 필살인가 (답 창이 열려 있거나, 시마즈처럼 마지막 칼 앞에서야 답하는 것).
static func unjudged(e: Enemy) -> bool:
	return not e.has_meta(SMALL) and (answering(e) or PilsalCounterAnswer.on(e))


## 답을 못 본 채 접혔다 (BossBigBeat._abort): 큰 필살로 센 것을 되돌려, 다시 걸리면 또 답이 있는 큰 필살이 되게.
static func give_back(e: Enemy) -> void:
	if not unjudged(e):
		return
	var n := int(e.get_meta(BossBigBeat.COUNT, 0))
	e.set_meta(BIGS, maxi(int(e.get_meta(BIGS, 0)) - 1, 0))  # unjudged = 답 창이 섰던 큰 것
	if n > data_of(e).big_count or not data_of(e).big_first:
		e.remove_meta(BIG_FRENZY)  # 첫 필살이라 큰 것이 아니다 = 광폭 몫 (소다는 첫 필살도 작은 것, 12-23)
	e.set_meta(BossBigBeat.COUNT, maxi(n - 1, 0))


## 답 실패 (답 창 끝 · 셈 실패): 마지막 칼이 반드시 맞는다 (틀이 허락할 때). 화면 어둠은 필살 하늘.
static func fail(e: Enemy, big_missed := false) -> void:
	var f := BossFrame.of(e)
	if f == null or not (f.pilsal_must_hit or data_of(e) != null):
		return
	e.set_meta(MUST_HIT, true)
	var d := data_of(e)
	if big_missed and d and d.no_escape:  # 못 나가는 필살 (죽림공 12-23): 피할 범위를 안 띄운다 — 어디로 내달아도 맞는다
		e.set_meta(SURE, true)
	else:
		PilsalRange.start(e)
	BossPilsalSky.rise(e)
	BigBeatCueView.fail(e)
	if e.has_meta(SURE) and d.missed_text != "":
		BigBeatCueView.stagger(e, d.missed_text, 1.4, 84, 0.2)


## 마지막 칼 예고 (BossPilsalDodge.on_windup): 실패했으면 이 타는 반드시 맞는다.
static func on_final_windup(e: Enemy) -> void:
	if e.has_meta(MUST_HIT) and e.attack:
		e.attack.set_meta(ATTACK_MUST, e.get_instance_id())  # 우두머리 id (EnemyAttack은 노드가 아니라 부모가 없음 — 범위 판정에 씀)
		PilsalRange.lock_before(e, e.attack._timer)


## 타격 (EnemyAttackHit.strike): 반드시 맞는 타면 내닫기·무적·영역 밖을 무시하고 맞힌다. 아니면 null (평소 판정).
static func forced(a: EnemyAttack, player: Player) -> Variant:
	if not a.has_meta(ATTACK_MUST):
		return null
	var o: Object = instance_from_id(int(a.get_meta(ATTACK_MUST)))
	a.remove_meta(ATTACK_MUST)
	var e: Enemy = o if is_instance_valid(o) and o is Enemy else null
	var sure := e != null and e.has_meta(SURE)
	if e:
		PilsalLateBlow.blow(e, player if sure else null)  # 제 그림 마지막 타 (맞든 피하든)
	if player == null or player.is_dead():
		return EnemyAttack.Result.MISSED
	if e and not sure and not PilsalRange.hits(e, player):  # 굳은 범위 밖으로 내달아 나갔다: 살기만 (12-17)
		BigBeatCueView.dodged(e)
		PilsalRange.clear(e)
		return EnemyAttack.Result.EVADED
	if e:
		PilsalRange.clear(e)
	return EnemyAttack.Result.HIT if player._take_hit(a.damage_for(player), &"pilsal") else EnemyAttack.Result.MISSED


## 사슬 끝·접힘 (BossBigBeat._finish·_abort): 모두 지운다.
static func clear(e: Enemy) -> void:
	if e == null or not is_instance_valid(e):
		return
	e.remove_meta(UNTIL)
	e.remove_meta(MUST_HIT)
	e.remove_meta(SURE)
	if not e.has_meta(PilsalLateBlow.LATE):  # 늦은 타가 굳힌 범위를 쓰는 중
		PilsalRange.clear(e)
	PilsalReflectAnswer.clear(e)
	PilsalCounterAnswer.clear(e)
	if e.attack:
		e.attack.remove_meta(ATTACK_MUST)
	_clear(e)


static func _clear(e: Enemy) -> void:
	e.remove_meta(SMALL)
	e.remove_meta(RANGE_FOR)
	e.remove_meta(SHOTS_LEFT)  # REFLECT: 더 쏘지 않는다
	PilsalLobAnswer.clear(e)
	PilsalVineAnswer.clear(e)
	PilsalLureAnswer.clear(e)
	PilsalHindranceRun.clear(e)  # 길막기 그림·영웅 값 바로 풀기
	e.remove_meta(STAND)
	PilsalSequence.clear(e)
	PilsalSpecialAnswer.clear(e)
	PilsalHookAnswer.clear(e)  # HOOK: 갈고리·사슬 걷음 (끊기는 중이면 제 손으로)
	for w: Variant in e.get_meta(TARGETS, []):
		if is_instance_valid(w):
			(w as Node).remove_from_group(GROUP)
			if not (w as Enemy).health.is_dead():
				(w as Node).queue_free()
	e.remove_meta(TARGETS)
	e.remove_meta(PilsalFinishRush.AT)
	e.remove_meta(PilsalFireRun.AT)
