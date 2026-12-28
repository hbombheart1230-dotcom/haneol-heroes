class_name BossFlag
extends RefCounted
## 깃발 A (BossFlagData, 틀의 flag가 걸린 우두머리만): 군기를 세울 때 알림, 영웅이 꺾으면 무력화 게이지를 break_cut만큼 깎는다.

## 이 우두머리가 군기를 세운 수 (알림 크기).
const PLANTED := &"boss_flag_planted"
const TOLD := &"boss_flag_told"  # 알림을 띄운 횟수
const TOLD_TICK := &"boss_flag_told_tick"
## 꺾은 수 (시뮬 기록).
const BROKEN := &"boss_flag_broken"
## 이 적의 죽음은 영웅이 꺾은 것이 아님 (중간 우두머리 처치 연출의 부하 정리 BossStaging·적 화살 FriendlyFire): 꺾기 몫 없음.
## 수명이 다한 군기(Lifetime)는 queue_free만 해 killed가 나지 않는다.
const NO_CREDIT := &"kill_no_credit"
## 우두머리마다 마지막 막힘 먹 튐 시각 (초, 틈 BossArmorFx.GAP).
const BLOCK_AT := &"boss_flag_block_at"
## 이 군기 둘레는 영웅을 늦추지 않음 (우두머리가 꽂은 것, 12-22 사용자 '응 고쳐' — EnemyAura).
const NO_SLOW := &"boss_flag_no_slow"


static func data_of(e: Enemy) -> BossFlagData:
	var f := BossFrame.of(e)
	return f.flag if f else null


## 우두머리 e가 군기 w를 세웠다 (EnemyActions.plant). 세운 수·꺾은 수는 깃발 A가 꺼져 있어도 센다 (시뮬 비교).
static func on_plant(e: Enemy, w: Enemy) -> void:
	e.remove_meta(PLANT_FOR)
	if w == null or BossFrame.of(e) == null:
		return
	var n := int(e.get_meta(PLANTED, 0)) + 1
	e.set_meta(PLANTED, n)
	BossFlagSweep.on_plant(e, live(e).size() - 1)  # 다 꺾기 한 판 (12-22): 살아 있던 게 없으면 새로
	if e.data and e.data.is_boss:
		w.set_meta(NO_SLOW, true)  # 와키가 꽂은 군기 둘레는 영웅을 늦추지 않는다 (12-22, 아군 빨라짐은 그대로)
	if BossFrame.of(e).flag_far_px > 0.0:
		BossFlagGuide.track(e, w)  # 멀리 군기: 와키까지 줄 + 화면 밖이면 가장자리 붓 화살표
	var ref: WeakRef = weakref(e)  # 대장이 군기보다 먼저 지워질 수 있다
	w.killed.connect(func(fw: Enemy) -> void:
		var o := ref.get_ref() as Enemy
		if not fw.has_meta(NO_CREDIT):  # 영웅이 꺾었을 때만 (정리·적 화살은 아님)
			if o and BossFlagSweep.applies(o):  # 군기가 필살의 힘인 와키만 (다른 대장이 세운 방패·판자·사냥개도 이 길로 온다)
				o.set_meta(PilsalPolePin.FROM, fw.global_position)  # 마지막 것이면 이 깃대가 날아가 옷자락을 박는다
			on_broken(o)
		elif o:
			o.remove_meta(PilsalPolePin.FROM)  # 마지막이 영웅 손이 아니면 옛 깃대가 날지 않게
			BossFlagSweep.on_gone(o, false)
		if o and o.health and not o.health.is_dead():
			EnemyDamage.update_mult(o))  # 남은 수로 막는 배율이 바뀐다
	var d := data_of(e)
	var once := int(e.get_meta(TOLD_TICK, -1)) != Engine.get_physics_frames()  # 한 번에 셋을 꽂아도 알림은 하나 (셋이 겹쳐 떴다, 12-28)
	if d and once and not e.has_meta(BossFlagFar.REFILL):
		var told := int(e.get_meta(TOLD, 0)) + 1
		e.set_meta(TOLD, told)
		e.set_meta(TOLD_TICK, Engine.get_physics_frames())
		var f := BossFrame.of(e)
		if f.flag_powers_pilsal and f.flag_hint != "":  # 군기 = 필살의 힘 (12-17): 알림 글도 그 뜻으로
			d = d.duplicate() as BossFlagData
			d.prompt_text = f.flag_hint
		BossFlagPrompt.show_for(e, d, told <= d.prompt_full_times)


## 영웅이 군기를 꺾었다: 게이지를 크게 깎는다.
static func on_broken(e: Enemy) -> void:
	if e == null or not is_instance_valid(e) or e.health == null or e.health.is_dead():
		return
	e.set_meta(BROKEN, int(e.get_meta(BROKEN, 0)) + 1)
	var d := data_of(e)
	if not BossFlagSweep.on_gone(e, true) and d:  # 다 꺾었으면 기꺾 + 그로기 (게이지 깎기와 두 번 걸리지 않게)
		BossBreak.cut_share(e, d.break_cut)
	PilsalAnswerText.recount_ref.call_deferred(weakref(e))  # 남은 군기 수 글 (12-18), 꺾인 군기가 빠진 뒤 — 약한 참조 (그 사이 우두머리가 풀리면 형 변환 오류, 20.12 레인)
	# 군기가 필살의 힘 (flag_powers_pilsal): 모으는 중에 다 꺾으면 답 (BossPilsalAnswer.tick → 기꺾), 그 밖엔 필살만 막힘 (pilsal_blocked).


## 필살을 위해 군기 꽂기로 바꿔 둔 동안 · 그렇게 한 수 (기록).
const PLANT_FOR := &"flag_plant_for_pilsal"  # 이때까지 (EnemyAttack.now_sec)
const PLANTS_FOR := &"flag_plants_for_pilsal"

## 군기가 필살의 힘인데 살아 있는 군기가 없다 → 필살을 시작하지 못한다 (BossBigBeat._can_start, 다시 꽂을 때까지).
static func pilsal_blocked(e: Enemy) -> bool:
	var f := BossFrame.of(e)
	return f != null and f.flag_powers_pilsal and not BossFrame.guarded(e)


## 필살 차례인데 군기가 없어 막혔다 (BossBigBeat, 12-23 메인 "군기부터 꽂고 바로 필살로"): 다음 공격을 군기 꽂기로 바꾼다.
## 꽂기는 제 예고가 그대로 있는 평소 공격이라 피할 수 있다. 쉬는 중(READY)일 때만, 같은 종류 연속 문(AttackSwap)은 지킨다.
static func plant_for_pilsal(e: Enemy) -> bool:
	var a := e.attack
	if a == null or a.state != EnemyAttack.State.READY or a.is_chaining() or not pilsal_blocked(e):
		return false
	var plant := plant_attack(e)
	if plant == null:
		return false
	if a.data != plant:
		if not AttackSwap.to(a, plant):
			return false
		e.set_meta(PLANTS_FOR, int(e.get_meta(PLANTS_FOR, 0)) + 1)
	DrawnMoveDue.forced(a, plant)  # 저절로 골라진 꽂기도 필살 앞이면 밀려나지 않게 (지옥)
	e.set_meta(PLANT_FOR, EnemyAttack.now_sec() + BossFrame.of(e).pilsal_plant_hold)  # 매 틱 다시 불려 이어진다 (안 불리면 저절로 풀림)
	return true


## 필살을 위해 군기 꽂기를 끼워 둔 동안인가 (광폭 새 기술이 덮지 않는다).
static func planting_for_pilsal(e: Enemy) -> bool:
	return e.has_meta(PLANT_FOR) and EnemyAttack.now_sec() < float(e.get_meta(PLANT_FOR))


## 군기 꽂기 공격 (세울 적이 있는 공격): 지금 목록 먼저, 없으면 자료의 기본 목록.
static func plant_attack(e: Enemy) -> EnemyAttackData:
	var lists: Array = [e.attack.patterns if e.attack else [], e.data.patterns if e.data else []]
	for l: Array in lists:
		for x in l:
			if x is EnemyAttackData and (x as EnemyAttackData).spawn_on_strike != null:
				return x
	return null


## 살아 있는 군기 (답 물체 — BossPilsalAnswer.start, Kind.BANNERS).
static func live(e: Enemy) -> Array[Enemy]:
	var out: Array[Enemy] = []
	BossFrame.guarded(e)  # 죽은 것 걸러냄
	for w: WeakRef in e.get_meta(BossFrame.PLANTS, []):
		var p := w.get_ref() as Enemy
		if p and is_instance_valid(p):
			out.append(p)
	return out


## 막는 상태에서 맞음 (BossFrame.on_hit, BossArmorFx '막힘' 글과 같은 틈): 회색·흰 먹 획이 몸에서 튄다. 난수 없음 (시뮬 씨앗 그대로).
static func on_blocked_hit(e: Enemy) -> void:
	var d := data_of(e)
	if d == null or d.block_strokes <= 0 or GameTime.clock.is_valid():
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(e.get_meta(BLOCK_AT, -INF)) < BossArmorFx.GAP:
		return
	e.set_meta(BLOCK_AT, now)
	var c := e.global_position + Vector2(0, -e.body_radius * e.size_mult * 0.6)
	var k := BossFrame.guard_strength(e, BossFrame.of(e))  # 남은 군기가 적을수록 약하게 (12-22)
	var n := maxi(roundi(d.block_strokes * k), 1)
	for i in n:
		var dir := Vector2.from_angle(-PI * 0.5 + (float(i) - (n - 1) * 0.5) * 0.7)
		var a := c + dir * d.block_stroke_px * 0.3
		Feedback.vfx_stroke(a, a + dir * d.block_stroke_px * (0.7 + 0.3 * float(i % 2)), d.block_stroke_width * (1.0 - 0.2 * float(i % 2)),
			d.block_stroke_life, Color(d.block_color, d.block_color.a * (0.35 + 0.65 * k)))
