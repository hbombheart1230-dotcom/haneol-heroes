class_name EnemyStatus
extends RefCounted
## 적 상태 이상 규칙 (모든 적 공통, 세기는 EnemyData.stun_scale로 종류마다): 기절·느리게.
## 상태 값(_stun_left·_slow_*)은 Enemy에 그대로 (시너지·시험이 읽는다), 여기는 거는 규칙만.
## enemy.gd에서 나눔 (400줄, 동작 같음).


## 기절: 그동안 움직이지도 공격하지도 않는다. 기절에 약한 적(stun_scale 1 이상)은 예고 공격이 끊긴다.
static func stun(e: Enemy, seconds: float) -> void:
	if BossFrenzyRoar.roaring(e):  # 광폭 외침 중엔 기절이 걸리지 않는다 (무적·채우기)
		return
	if BossBreak.immune(e):  # 우두머리: 묶임 면역 — 그 몫이 무력화 게이지를 깎는다 (무력화 동안만 걸림)
		BossBreak.on_stun(e, seconds)
		return
	seconds = BossBreak.cap_cc(e, seconds)  # 무력화 창에 건 묶임은 창 끝 조금 뒤까지만
	var ai := Enemy.ai_data()
	var boss := e.data != null and e.data.is_boss
	var scale := (1.0 if BossBreak.broken(e) else ai.boss_cc_scale) if boss else (e.data.stun_scale if e.data else 1.0)
	if EnemyHalt.keeps_going(e):  # 우두머리 예고 중: 기절이 예고를 멈추지 않게 (EnemyAIData.boss_windup_stun_keep)
		scale *= ai.boss_windup_stun_keep
	if seconds > 0.0 and scale > 0.0 and CcResist.applies(e):  # 우두머리·중간 우두머리·정예: 거듭 걸리면 점점 짧게 (안 걸린 기절은 안 셈)
		scale *= CcResist.of(e).take(EnemyAttack.now_sec(), ai)
	if boss and e.poise and seconds > 0.0 and not BossBreak.applies(e):  # 줄어서 안 걸린 몫 일부는 휘청 게이지로 (기절 영웅 개성 = 큰 틈을 빨리).
		# 몫은 기본 배수(boss_cc_scale)로만 셈: 예고 중 버린 기절·거듭 줄어든 몫이 더 채우지 않게 (검토 2026-12-01).
		# 게이지가 차면 예고 중이어도 휘청 (공격 취소) — 피해로 찰 때와 같은 규칙.
		var lost := seconds * maxf(1.0 - ai.boss_cc_scale, 0.0)
		EnemyHits.on_poise(e, e.poise.add_gauge(lost * ai.boss_cc_to_poise * e.poise.gauge_max))
	if seconds * scale <= 0.0:
		return
	e._stun_left = maxf(e._stun_left, seconds * scale)
	e._stop_charge()
	if e.attack and scale >= 1.0 and e.attack.is_busy():
		e.attack.cancel()
	e._update_damage_mult()
	e.queue_redraw()


## 느리게: factor(0~1)배 속도로 seconds초. 더 강한 느려짐이 이긴다. 보스·정예도 stun_scale만큼 짧게.
static func slow(e: Enemy, factor: float, seconds: float) -> void:
	if BossBreak.immune(e):  # 우두머리: 느려짐 면역 — 무력화 게이지로
		BossBreak.on_slow(e, factor, seconds)
		return
	var t := BossBreak.cap_cc(e, seconds * (1.0 if BossBreak.broken(e) else (e.data.stun_scale if e.data else 1.0)))
	if t <= 0.0:
		return
	if factor < e._slow_factor or e._slow_left <= 0.0:
		e._slow_factor = clampf(factor, 0.05, 1.0)
	if t >= e._slow_left:
		e._slow_total = t  # 느려짐 표시의 남은 시간 비율
	e._slow_left = maxf(e._slow_left, t)
