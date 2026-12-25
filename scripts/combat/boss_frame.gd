class_name BossFrame
extends RefCounted
## 보스 틀 (BossFrameData, BossFeelData.frame): 틀이 걸린 우두머리의 받는 피해 배율·필살 피해·막는 상태·광폭 돌아옴.
## 틀이 없으면(null) 여기 함수는 모두 지금 규칙을 돌려준다 — 다른 우두머리는 그대로.
##   받는 피해: 그로기 groggy_mult / 휘청 1 / 체크 check_armor / 평소 armor, 그로기가 아니면 세운 것이 살아 있는 동안 × guard_mult.
##   필살 사슬(BossBigBeat.in_chain)은 영웅 최대 체력 × pilsal_hit_frac, 몫을 정한 수(frame_hp_frac)는 그 몫,
##   큰 수(BigHit.is_big)는 × big_hit_frac, 작은 수는 데이터 피해 그대로.

## 세운 것들 (WeakRef 배열, EnemyActions.plant).
const PLANTS := &"boss_frame_plants"
## 무력화가 그로기인가 (체크 안에 깸, BossBreak.open).
const GROGGY := &"boss_frame_groggy"
## 그로기가 열릴 때 체력 (groggy_cap).
const HP0 := &"boss_frame_hp0"
## 광폭 무적이 끝나 돌아왔다 (BossFrenzyShove가 한 번 민다).
const RETURNED := &"boss_frame_returned"
## 마지막으로 건 받는 피해 배율 (바뀌면 EnemyDamage.update_mult).
const LAST_MULT := &"boss_frame_mult"
## 지금 맞는 피해가 사임당 알에서 깬 벌레 (BranchRuleEgg) 것 (summon_begin~summon_end 사이만): 갑옷 없이 제 몫. 함께 싸우기로 불려 온 영웅은 쓰지 않는다 (12-24).
const SUMMON := &"boss_frame_summon"
## 그로기가 끝난 시각 (쉼, groggy_rest_max): 그 뒤 우두머리가 칠 때까지 게이지가 안 깎인다.
const REST := &"boss_frame_rest"
const REST_N := &"boss_frame_rest_strikes"  # 쉼 시작 때 친 횟수 (늘면 그 뒤에 침 — 시계와 무관, 검토 12-13)
const PATH := "res://data/combat/boss_frame.tres"  # 기본 틀 (preload 아님: 틀 → 무리 부르기 → 적 데이터 → 이 스크립트 고리를 끊음)


static func of(e: Enemy) -> BossFrameData:
	if e == null or not is_instance_valid(e) or e.data == null or e.data.boss_feel == null:
		return null
	return e.data.boss_feel.frame


## 받는 체력 피해 배율 (BossBreak.mult가 틀이 있을 때 부른다).
static func hp_mult(e: Enemy, f: BossFrameData) -> float:
	if BossBreak.broken(e):
		if e.has_meta(GROGGY):
			return f.groggy_mult
		return guard(e, f)
	if e.has_meta(SUMMON):
		return guard(e, f)  # 깬 벌레: 갑옷·셈 갑옷 없이 (막는 상태는 그대로)
	return (f.check_armor if BossBreakCheck.checking(e) else f.armor) * guard(e, f)


## 깬 벌레 피해 앞뒤 (SkillContext.hit·탄): 틀 우두머리에 표시를 붙이고 받는 피해 배율을 새로 건다. 다른 적은 아무것도 안 함.
static func summon_begin(en: Enemy) -> void:
	if en == null or not is_instance_valid(en) or en.is_queued_for_deletion() or of(en) == null:
		return
	en.set_meta(SUMMON, true)
	EnemyDamage.update_mult(en)


static func summon_end(en: Enemy) -> void:
	if en == null or not is_instance_valid(en) or not en.has_meta(SUMMON):
		return
	en.remove_meta(SUMMON)
	EnemyDamage.update_mult(en)


## 깬 벌레 한 대가 그로기 상한(groggy_cap)을 넘지 않게 피해를 자른다 (그로기 아니면 그대로). 갑옷 없는 큰 한 대가 상한을 훌쩍 넘던 것.
static func summon_clamp(en: Enemy, dmg: int) -> int:
	var f := of(en)
	if f == null or not en.has_meta(GROGGY) or not BossBreak.broken(en):
		return dmg
	var left := f.groggy_cap * en.health.max - (float(en.get_meta(HP0, en.health.current)) - en.health.current)
	return clampi(dmg, 0, maxi(floori(left / maxf(f.groggy_mult, 0.01)), 0))


## 막는 상태 배율 (세운 것이 살아 있으면 guard_mult — guard_by_left가 있으면 남은 수로, 아니면 1).
static func guard(e: Enemy, f: BossFrameData) -> float:
	if f.guard_mult >= 1.0 or not guarded(e):
		return 1.0
	return guard_for((e.get_meta(PLANTS, []) as Array).size(), f)


## 순수: 남은 수 n의 막는 배율.
static func guard_for(n: int, f: BossFrameData) -> float:
	if n <= 0 or f.guard_mult >= 1.0:
		return 1.0
	if f.guard_by_left.is_empty():
		return f.guard_mult
	return f.guard_by_left[mini(n, f.guard_by_left.size() - 1)]


## 막힘 글자·먹 튐 세기 0~1 (가장 센 막기 = 1, 12-22 남은 수로 약해짐).
static func guard_strength(e: Enemy, f: BossFrameData) -> float:
	var lo := f.guard_mult
	for v in f.guard_by_left:
		lo = minf(lo, v)
	return clampf((1.0 - guard(e, f)) / maxf(1.0 - lo, 0.01), 0.0, 1.0)


## 이 우두머리가 세운 것이 하나라도 살아 있나. 죽은 것은 지운다.
static func guarded(e: Enemy) -> bool:
	if e == null or not e.has_meta(PLANTS):
		return false
	var live: Array = []
	for w: WeakRef in e.get_meta(PLANTS):
		var p := w.get_ref() as Enemy
		if p and is_instance_valid(p) and p.health and not p.health.is_dead():
			live.append(w)
	e.set_meta(PLANTS, live)
	return not live.is_empty()


## 우두머리가 w를 세웠다 (EnemyActions.plant).
static func note_plant(e: Enemy, w: Enemy) -> void:
	var f := of(e)
	if f == null or w == null or f.guard_mult >= 1.0:
		return
	AnswerSplit.tag(w)  # 한 번의 넓은 베기가 답 물건을 여럿 못 쓸게 (12-23)
	var list: Array = e.get_meta(PLANTS, [])
	list.append(weakref(w))
	e.set_meta(PLANTS, list)
	EnemyDamage.update_mult(e)


## 우두머리 공격이 영웅 p에게 줄 피해 (EnemySetup이 EnemyAttack.hit_damage에 건다). 틀이 없으면 큰 한 방(BigHit) 그대로.
static func hit_damage(e: Enemy, d: EnemyAttackData, p: Player) -> int:
	var f := of(e)
	if f == null:
		return BigHit.damage(e, d, p)
	if d == null:
		return 0
	var b := BossBigBeat.of(e)
	if b and p and p.health and b.in_chain(d):  # 필살 사슬: 몫만 (데이터 피해로 올리지 않음 — 사슬 합을 몫으로 맞춤, 12-14 '다 맞으면 50%')
		return roundi(p.health.max * chain_frac(f, d) * level_mult(f, e.difficulty_mode))
	if d.frame_hp_frac > 0.0 and p and p.health:  # 몫을 따로 정한 수 (몰아치기 다음 타·욕심 벌 털기)
		return maxi(d.damage, roundi(p.health.max * d.frame_hp_frac * float(d.get_meta(&"band_damage", 1.0))))
	if f.big_hit_frac > 0.0 and p and p.health and BigHit.is_big(d):  # 큰 수: 영웅 최대 체력 대비 (빠른 작은 수는 데이터 피해)
		return maxi(d.damage, roundi(p.health.max * f.big_hit_frac * float(d.get_meta(&"band_damage", 1.0))))
	return d.damage


## 필살 사슬 한 타의 몫 (영웅 최대 체력 대비): 타마다 제 몫(frame_hp_frac)이 있으면 그것, 없으면 pilsal_hit_frac
## (메인 12-16 필살 고조: 앞 타 작게·마지막 타 크게 — 피하기 시험 틀만이던 것을 모든 틀로).
static func chain_frac(f: BossFrameData, d: EnemyAttackData) -> float:
	return d.frame_hp_frac if d.frame_hp_frac > 0.0 else f.pilsal_hit_frac


## 고른 난이도의 필살 몫 배율 (표에 없는 단계는 마지막 값, 빈 표면 1).
static func level_mult(f: BossFrameData, mode: int) -> float:
	var t := f.pilsal_level_mult
	return 1.0 if t.is_empty() else t[clampi(mode, 0, t.size() - 1)]


## 체크 동안 게이지 깎기 배율 (깎는 영웅 id).
static func check_k(e: Enemy, f: BossFrameData, cc: bool = false) -> float:
	if cc and f.check_cc_k > 0.0 and BossCheckWindows.simple(f) and not BossCheckWindows.on(f):
		return f.check_cc_k  # 막대: 묶임 몫은 따로 (영웅 차이는 HeroData.break_cc_mult)
	var h := BossBreak.hero_of(e)
	var id: StringName = h.id if h else &""
	return f.check_k.get(id, f.check_k_default)


## 무력화 길이 (BossBreak.open, 틀이 있을 때): 체크 안이면 그로기, 아니면 휘청.
static func open_break(e: Enemy, f: BossFrameData) -> float:
	var momentum := e.has_meta(BossMomentum.GROGGY_NEXT)
	e.remove_meta(BossMomentum.GROGGY_NEXT)
	if BossBreakCheck.checking(e) or BossPilsalDodge.opening(e) or momentum:  # 체크 안에 깸 / 필살 마지막 칼을 피함 / 그림 도구가 건 그로기 (GROGGY_NEXT)
		e.set_meta(GROGGY, true)
		e.set_meta(HP0, e.health.current)
		return f.groggy_time
	e.remove_meta(GROGGY)
	return f.frenzy_break_time if raging(e) else f.plain_break_time


## 광폭 외침이 끝나 돌아온 뒤인가.
static func raging(e: Enemy) -> bool:
	return e.has_meta(RETURNED)


## 무력화 게이지가 몇 배로 큰가 (깎는 몫을 이 값으로 나눈다 — 묶임·군기 몫은 게이지 크기의 비율이라 크기만 키우면 안 먹음). 필살 앞 체크 동안은 1.
static func gauge_mult(e: Enemy) -> float:
	var f := of(e)
	return maxf(f.frenzy_gauge_mult, 0.01) if f and raging(e) and not BossBreakCheck.checking(e) else 1.0


## 받은 피해 뒤 (BossBreak.on_damage): 그로기가 최대 체력의 groggy_cap만큼 깎였으면 일찍 끝낸다.
static func on_damage(e: Enemy, f: BossFrameData) -> void:
	if not e.has_meta(GROGGY) or not BossBreak.broken(e):
		return
	# 깬 벌레 한 대는 상한 안에서 정수로 잘려 (summon_clamp) 상한에 한 점 못 미칠 수 있다 — 한 점(× groggy_mult)도 더 못 들어가면 닿은 것 (12-22, 체력 1246)
	if float(e.get_meta(HP0, e.health.current)) - e.health.current > f.groggy_cap * e.health.max - maxf(f.groggy_mult, 1.0):
		e.set_meta(BossBreak.UNTIL, EnemyAttack.now_sec())  # BossBreak.tick이 끝을 처리
		e._stun_left = minf(e._stun_left, 0.05)


## 무력화가 끝났다 (BossBreak.tick).
static func end_break(e: Enemy) -> void:
	var f := of(e)
	if e.has_meta(GROGGY):
		BossGroggyBurst.on_groggy_end(e)  # 그로기 끝 밀쳐내기 (화면 끝까지)
	if e.has_meta(GROGGY) and f and f.groggy_rest_max > 0.0:
		e.set_meta(REST, EnemyAttack.now_sec())
		e.set_meta(REST_N, e.attack.strikes if e.attack else 0)
	e.remove_meta(GROGGY)
	e.remove_meta(HP0)


## 그로기 뒤 쉼 중인가: 그로기가 끝난 뒤 아직 한 번도 치지 않았고 groggy_rest_max가 안 지났다. 풀리면 표시를 지운다.
static func resting(e: Enemy) -> bool:
	if not e.has_meta(REST):
		return false
	var f := of(e)
	var since := EnemyAttack.now_sec() - float(e.get_meta(REST))
	var struck := e.attack != null and e.attack.strikes > int(e.get_meta(REST_N, 0))  # 쉼 뒤에 한 번이라도 침
	if f == null or struck or since >= f.groggy_rest_max:
		e.remove_meta(REST)
		e.remove_meta(REST_N)
		return false
	return true


## 매 물리 틱 (BossBreak.tick): 배율이 바뀌었으면 (군기가 쓰러짐·체크 끝) 받는 피해 배율을 새로.
static func tick(e: Enemy, f: BossFrameData) -> void:
	if guarded(e):
		BossGuardTether.tick(e)  # 군기 → 우두머리 먹 줄 (막는 원인)
	BossFrenzyMark.tick(e)  # 광폭 외침 동안 먹 고리
	BossHitSpot.tick(e)  # 맞은 데만 번쩍: 마름 (12-23)
	Brace.restore_if_dropped(e)  # 버티기 털기가 끊겼으면 원래 공격으로
	BossDebuff.tick(e)  # 걸어 둔 디버프 (쇠사슬 끌기 등)
	BossPilsalAnswer.tick(e)  # 필살 답 창 (12-17): 다 깼나·시간 끝났나
	PilsalMix.tick(e)  # 섞은 필살의 물살·뒤따르는 포격 (12-25)
	BossPilsalDodge.tick(e, f)  # 필살 마지막 칼: 늦은 다시 겨눔·피하기 판정 자리
	BossFrameStep.tick(e, f)  # 회복 끝에 옆으로 비켜 섬
	BossReentry.tick(e)  # 빠졌다가 다시 들어오기: 노려봄 끝·영웅 읽기 (12-23)
	BossGroggyBurst.tick(e, f)  # 그로기 끝 밀쳐내기: 걸 틈이 나면 예고
	var m := hp_mult(e, f)
	if not is_equal_approx(m, float(e.get_meta(LAST_MULT, -1.0))):
		e.set_meta(LAST_MULT, m)
		EnemyDamage.update_mult(e)


## 맞음 (EnemyDamage): 버티기 연타, 막는 상태면 '막힘' (BossArmorFx, 틈마다 한 번).
static func on_hit(e: Enemy) -> void:
	var f := of(e)
	BossPilsalDodge.on_hit(e)  # 필살 피한 뒤 받아치기 창 (12-17 시험 '가')
	if f and BossBreakCheck.checking(e):
		BossCheckWindows.on_hit(e, f)  # 창 모드 ('지금' 틀): 창 밖 맞음은 곧장 털기
	elif f:
		Brace.on_hit(e)  # 버티기 (BossFrameData.brace): 쉬지 않고 때리면 털어 냄
	if f and not BossBreak.broken(e) and guard(e, f) < 1.0 and not GuardIcon.shows(e):  # 머리 위 방패면 몸 위 글자·획 없음 (12-17)
		BossArmorFx.on_blocked_hit(e)
		BossFlag.on_blocked_hit(e)  # 깃발 A: 회색·흰 먹 튐


## 광폭 무적이 끝났다 (BossFrenzyRoar.tick): 빨라지고, 밀고 당기기 한 번.
static func on_frenzy_return(e: Enemy, f: BossFrameData) -> void:
	e.move_speed *= BossSpeedAfter.move_ratio(e) if BossSpeedAfter.active() else f.frenzy_speed_mult  # 12-22 '광폭 뒤 빠르기' (틀 값은 1)
	e.set_meta(RETURNED, true)
