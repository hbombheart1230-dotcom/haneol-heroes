class_name PilsalAnswerStart
extends RefCounted
## 필살 답 세우기 (BossPilsalAnswer.start에서 나눔 12-23): 답 종류마다 물체·판정을 세우고 답 창을 연다. 새 답은 여기에 갈래 하나.


## 큰 필살이 걸렸다: 세우고 창 길이(초)를 돌려준다. 세울 수 없으면 0.
static func begin(e: Enemy, d: PilsalAnswerData, sp: EnemySpawner, label: String) -> float:
	var list: Array[Enemy] = []
	if d.kind == PilsalAnswerData.Kind.COUNTER:  # 시마즈 돌진 반격 (12-20): 처음부터 반드시 맞음, 닿기 직전 반격 (PilsalCounterAnswer)
		return PilsalCounterAnswer.start(e, d)
	if d.kind == PilsalAnswerData.Kind.VINE:  # 묵포공: 덩굴 밑그림을 따라 걸어 먹으로 (12-23)
		PilsalVineAnswer.start(e, d)
		return BossPilsalAnswer.open_window(e, d, label, list)
	if d.kind == PilsalAnswerData.Kind.TRAP:  # 이만주: 제 덫에 걸리게 (12-23)
		BossPilsalAnswer.open_window(e, d, label, list)
		PilsalTrapAnswer.start(e, d)
		return PilsalTrapAnswer.longest(d.trap, e.difficulty_mode) + 1.0
	if d.kind == PilsalAnswerData.Kind.LURE:  # 죽림공: 굵은 대숲 뒤로 (12-22)
		var win := BossPilsalAnswer.open_window(e, d, label, list)
		PilsalLureAnswer.start(e, d, win)
		return win
	if d.kind == PilsalAnswerData.Kind.LOB:  # 오이당: 빈 자리에 떨어지는 침 (12-22)
		PilsalLobAnswer.start(e, d)
		return BossPilsalAnswer.open_window(e, d, label, list)
	if d.kind == PilsalAnswerData.Kind.REFLECT:  # 세울 것 없음: 탄을 쏜다 (tick)
		var secs := BossPilsalAnswer.open_window(e, d, label, list)
		PilsalReflectAnswer.start(e, d)
		return secs
	if d.kind == PilsalAnswerData.Kind.BANNERS:  # 와키: 꽂혀 있는 군기가 답 물체 (없으면 필살이 시작되지 않음 — BossFlag.pilsal_blocked)
		if BossFlag.live(e).is_empty():
			return 0.0
		BossFlagFar.refill(e)  # 미리 꺾여 모자란 군기를 채워 늘 같은 수로 (12-25)
		list = BossFlag.live(e)
		if list.is_empty():
			return 0.0
		AnswerMark.ensure(e)  # 공용 답 표식: 산 군기 모두 (12-18 메인)
		return BossPilsalAnswer.open_window(e, d, label, list)
	if PilsalSpecialAnswer.is_special(d):  # 올가미 감기 (갈로한 12-22): 세울 물체 없음
		PilsalSpecialAnswer.start(e, d)
		return BossPilsalAnswer.open_window(e, d, label, list)
	if PilsalHookAnswer.is_hook(d):  # hook_at초에 갈고리, 비켜서면 사슬이 답 물체 (PilsalHookAnswer)
		PilsalHookAnswer.start(e, d)
		return BossPilsalAnswer.open_window(e, d, label, list)
	var hero := MetaRef.valid(e.target) as Player
	if d.one_by_one and hero:  # 하나씩, 깨면 반대편에 다음 것 (모용희 도장 12-22)
		list = PilsalSequence.start(e, d, sp, hero)
	else:
		for at in PilsalAnswerSpots.spots(d, e, sp):
			var w := sp.spawn_at(d.target, at)
			if w:
				dress(e, w, d)
				list.append(w)
	if list.is_empty():
		return 0.0
	var stood := PackedVector2Array()
	for w in list:
		stood.append(w.global_position)
		if d.horn_calls:
			PilsalHornView.make(w, e)
	e.set_meta(PilsalFinishRush.SPOTS, stood)
	if d.mark_targets:
		AnswerMark.ensure(e)  # 공용 답 표식: 답 물체마다 (시마즈 북수·소다 화약통 12-18 메인)
	clear_around(e, list, d.clear_px)
	return BossPilsalAnswer.open_window(e, d, label, list)


## 세운 답 물체 w에 규칙을 입힌다: 그룹 · 타 수·번지는 불·터짐 (소다) · 치는 시간·곁에서만 (PilsalChainGauge) · 부서진 자리 기억 · 남은 수 글.
static func dress(e: Enemy, w: Enemy, d: PilsalAnswerData) -> void:
	w.add_to_group(BossPilsalAnswer.GROUP)
	if d.aim_first_px > 0.0 and d.aim_first_dwell <= 0.0:  # 머문 뒤부터면 PilsalChainGauge.dwell이 건다
		w.set_meta(RangedAim.AIM_FIRST, d.aim_first_px)
	AnswerSplit.tag(w)  # 넓은 베기 한 번에 하나만 온 피해 (AnswerSplit, 12-23)
	PilsalTargetRules.attach(w, d, e.difficulty_mode)
	var p := MetaRef.valid(e.target) as Player
	if p:
		PilsalChainGauge.attach(w, d, p)
	var er: WeakRef = weakref(e)
	var wr: WeakRef = weakref(w)
	w.health.died.connect(func(_n: Node) -> void:
		var be := er.get_ref() as Enemy
		var bw := wr.get_ref() as Enemy
		if be and bw:
			PilsalPayoff.note(be, bw.global_position)
			if d.ice_sink:
				PilsalIceSink.crack(be, d.ice_sink)
		if d.count_text != "":  # 쓰러질 때마다 남은 수 글 (시마즈 북수 12-18)
			PilsalAnswerText.recount_ref.call_deferred(er))


## 답 물체 둘레 px 안의 졸병을 바깥으로 한 번 민다 (죽이지 않음, 대장·답 물체는 그대로). 민 수.
## 줄 선 대형(궁수 줄)은 밀려도 제 자리로 돌아오니 대형 가운데를 그만큼 옮긴다 — 밀려난 자리에서 다시 선다 (대형마다 한 번).
static func clear_around(e: Enemy, list: Array[Enemy], px: float, impulse: float = 320.0) -> int:
	var n := 0
	var moved: Array[FormationBrain] = []
	if px <= 0.0 or not e.is_inside_tree():
		return n
	for x in e.get_tree().get_nodes_in_group(Enemy.GROUP):
		var en := x as Enemy
		if en == null or en == e or list.has(en) or en.health == null or en.health.is_dead() or (en.data and en.data.is_boss):
			continue
		for w in list:
			var off := en.global_position - w.global_position
			if off.length() <= px:
				var fb := en.formation
				if fb and not moved.has(fb):
					moved.append(fb)
					var step := (off.normalized() if off.length() > 1.0 else Vector2.DOWN) * (px - off.length() + 60.0)  # 이 줄꾼이 통에서 멀어지는 쪽으로 줄 전체가
					fb.anchor = fb.spawner.bounded(fb.anchor + step) if fb.spawner else fb.anchor + step
				en.shove((off.normalized() if off.length() > 1.0 else Vector2.RIGHT.rotated(n * 2.4)) * impulse)
				n += 1
				break
	return n
