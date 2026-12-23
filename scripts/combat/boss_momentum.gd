class_name BossMomentum
extends RefCounted
## 기세 (BossFrameData.momentum_stacks, 12-11): 보스 틀 우두머리의 큰 수를 아슬하게 피할 때마다 한 칸,
## 다 차면 짧은 휘청 (plain_break_time, 받는 피해 배율 없음, 한지빛 '휘청!' — BossBreak.open의 셈 밖 길).
## 12-23 사용자 "기꺾이 왜 걸리는지 모르겠다": 금빛 '기세를 꺾었다!' + 그로기는 필살의 답으로만 (예전엔 기세가 차면 그로기).
## 답 창·필살(외침~쓰러짐 창)·셈·광폭 외침·단계 무적 동안엔 칸이 차지 않고 휘청도 열리지 않는다.
## 아슬하게 피함 = 있는 판정 그대로: 친 결과가 회피(EVADED — 칠 때 칼 안에서 내닫기 무적, 또는 칼 안에서 막 빠져나감,
## EnemyAttackHit)이고, 내닫기가 칠 때 앞 read_window초(내닫기 읽기 창, BossFrameRead) 안에 시작했을 때.
## 큰 수 = (BigHit.is_big이고 빠른 작은 수(frame_hp_frac 몫 피해)가 아님, 또는 momentum_big)이고 필살 사슬이 아님.

const STACKS := &"boss_momentum"
## 다음 무력화는 그로기 (BossFrame.open_break가 보고 지움). 게임은 더 걸지 않는다 — 그림 도구(tools/shots)가 그로기를 열 때만.
const GROGGY_NEXT := &"momentum_groggy_next"
## 기세로 열린 휘청 수 (시험·시뮬 기록).
const COUNT := &"momentum_staggers"


## 공격이 친 뒤 (EnemyActions.on_strike).
static func on_strike(e: Enemy, r: EnemyAttack.Result) -> void:
	var f := BossFrame.of(e)
	if f == null or f.momentum_stacks <= 0 or r != EnemyAttack.Result.EVADED or e.attack == null:
		return
	var d := e.attack.last_struck
	var p := MetaRef.valid(e.target) as Player
	if not big(e, d) or p == null or not p.dashed_within(f.read_window) or blocked(e):
		return
	var n := int(e.get_meta(STACKS, 0)) + 1
	if n < f.momentum_stacks:
		e.set_meta(STACKS, n)
		return
	e.set_meta(STACKS, 0)
	if SwingThrough.defers(e):  # 이어치기 예고 중: 친 뒤에 (끝까지 휘두름)
		SwingThrough.later(e, &"momentum", _stagger.bind(e))
	else:
		_stagger(e)


## 기세로 휘청을 열 수 없는 때: 이미 무력화, 필살(외침~쓰러짐 창)·답 창·셈·마지막 칼 판정, 광폭 외침·단계 무적.
static func blocked(e: Enemy) -> bool:
	return BossBreak.broken(e) or BossBigBeat.active(e) or BossPilsalAnswer.answering(e) or BossBreakCheck.checking(e) \
		or BossPilsalDodge.opening(e) or BossFrenzyRoar.roaring(e) or e.phase_invuln > 0.0


static func _stagger(e: Enemy) -> void:
	if not is_instance_valid(e) or blocked(e):  # 미룬 사이 필살·답이 열렸으면 버림 (그로기 길로 새지 않게)
		return
	e.remove_meta(GROGGY_NEXT)
	BossBreak.open(e)
	if BossBreak.broken(e):
		e.set_meta(COUNT, int(e.get_meta(COUNT, 0)) + 1)


static func stacks(e: Enemy) -> int:
	return int(e.get_meta(STACKS, 0))


## 기세 칸이 차는 큰 수인가.
static func big(e: Enemy, d: EnemyAttackData) -> bool:
	if d == null or not (d.momentum_big or (d.frame_hp_frac <= 0.0 and BigHit.is_big(d))):
		return false
	var b := BossBigBeat.of(e)
	return b == null or not b.in_chain(d)
