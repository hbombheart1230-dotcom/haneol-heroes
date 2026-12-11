class_name BossMomentum
extends RefCounted
## 기세 (BossFrameData.momentum_stacks, 12-11 무력화 중심 '가'): 보스 틀 우두머리의 큰 수를 아슬하게 피할 때마다 한 칸,
## 다 차면 금빛 '기세를 꺾었다!' + 그로기 (필살 마지막 칼 피하기와 같은 길: BossPilsalDodge.OPEN → BossFrame.open_break).
## 아슬하게 피함 = 있는 판정 그대로: 친 결과가 회피(EVADED — 칠 때 칼 안에서 내닫기 무적, 또는 칼 안에서 막 빠져나감,
## EnemyAttackHit)이고, 내닫기가 칠 때 앞 read_window초(내닫기 읽기 창, BossFrameRead) 안에 시작했을 때.
## 큰 수 = BigHit.is_big이고 빠른 작은 수(frame_hp_frac 몫 피해)·필살 사슬이 아님. 필살 마지막 칼은 BossPilsalDodge가 바로 그로기.

const STACKS := &"boss_momentum"


## 공격이 친 뒤 (EnemyActions.on_strike).
static func on_strike(e: Enemy, r: EnemyAttack.Result) -> void:
	var f := BossFrame.of(e)
	if f == null or f.momentum_stacks <= 0 or r != EnemyAttack.Result.EVADED or e.attack == null:
		return
	var d := e.attack.last_struck
	var p := MetaRef.valid(e.target) as Player
	if not big(e, d) or p == null or not p.dashed_within(f.read_window) or BossBreak.broken(e):
		return
	var n := int(e.get_meta(STACKS, 0)) + 1
	if n < f.momentum_stacks:
		e.set_meta(STACKS, n)
		return
	e.set_meta(STACKS, 0)
	e.set_meta(BossPilsalDodge.OPEN, true)
	BossBreak.open(e)  # 그로기
	e.remove_meta(BossPilsalDodge.OPEN)
	BigBeatCueView.dodge_success(e)


static func stacks(e: Enemy) -> int:
	return int(e.get_meta(STACKS, 0))


## 기세 칸이 차는 큰 수인가.
static func big(e: Enemy, d: EnemyAttackData) -> bool:
	if d == null or d.frame_hp_frac > 0.0 or not BigHit.is_big(d):
		return false
	var b := BossBigBeat.of(e)
	return b == null or not b.in_chain(d)
