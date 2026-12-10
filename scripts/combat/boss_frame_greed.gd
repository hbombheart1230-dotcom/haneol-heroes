class_name BossFrameGreed
extends RefCounted
## 욕심 벌 (BossFrameData.greed_*, 12-10 적장 이빨 — 틀이 걸린 우두머리만): 영웅이 내닫지 않고 greed_time초 넘게 쉬지 않고 때리면
## 우두머리가 몸 둘레를 털어 낸다 (greed_attack: 충격파, 짧은 붉은 예고, 영웅 체력 몫 피해, 밀치기만 — 묶기·기절 없음).
## 정예 버티기(EliteBrace, feat/commander-threat)와 같은 꼴 — 두 갈래가 들어오면 한 모듈로 합친다:
##   연타: 맞음 사이가 greed_gap초 안이면 이어지고, 그 사이 내닫기를 시작했거나 내닫는 중이면 새로 (streak_start).
##   털기: 연타가 greed_time초를 넘고 지난 털기에서 greed_cooldown초 지났으면 (should_shove), 쉬는 중(READY, 이어치기 차례 아님)이고
##     무력화·기절·체크·광폭 외침·단계 무적·큰 박자·붙잡기가 아니며 영웅이 무적(내닫기·회피·맞은 뒤)이 아니고 털기 거리 안일 때만
##     다음 공격 자리에 끼워(AttackSwap 문) 바로 예고. 친 뒤(on_strike)·끊겨 준비로 돌아오면(restore_if_dropped) 원래 공격으로.
## 틀이 없거나 greed_attack이 비면 아무것도 안 함.

const START := &"greed_streak_start"
const LAST := &"greed_streak_last"
const SHOVED := &"greed_shoved_at"
## 털기로 바꿔 끼우기 전 공격 (친 뒤·끊긴 뒤 되돌림).
const BEFORE := &"greed_before"
## 무력화 체크 셈 동안 낸 털기 (BossBigBeat가 이 동안 필살이 시작된 것으로 안 본다). 값 = 끼워 둔 큰 박자 공격.
const PUNISH := &"greed_check_punish"
## 턴 수 (시험·시뮬 기록).
const COUNT := &"greed_shrugs"


## 맞을 때 (BossFrame.on_hit, 피해가 들어간 맞음만): 연타 길이를 재고, 넘으면 털어 낸다.
static func on_hit(e: Enemy, f: BossFrameData) -> void:
	if f == null or f.greed_attack == null or e.attack == null:
		return
	var p := MetaRef.valid(e.target) as Player
	var now := EnemyAttack.now_sec()
	var last := float(e.get_meta(LAST, -INF))
	var dashed := p != null and (p.is_dashing() or p.dashed_within(now - last))
	var start := streak_start(float(e.get_meta(START, now)), last, now, f.greed_gap, dashed)
	e.set_meta(START, start)
	e.set_meta(LAST, now)
	restore_if_dropped(e)
	if not should_shove(start, float(e.get_meta(SHOVED, -INF)), now, f) or p == null or not allowed(e, p, f):
		return
	var a := e.attack
	var before := a.data
	if not AttackSwap.to(a, f.greed_attack):  # 바로 전 공격과 같은 꼴이면 이번엔 거름 (같은 공격 연속 금지)
		return
	if not a.begin_windup(e.global_position, p):
		AttackSwap.restore(a, before)
		return
	e.set_meta(BEFORE, before)
	e.set_meta(SHOVED, now)
	e.set_meta(START, now)
	e.set_meta(COUNT, int(e.get_meta(COUNT, 0)) + 1)
	EnemyActions.on_windup(e)


## 무력화 체크 셈 동안 창 밖 맞음 (BossCheckWindows.on_hit): 연타 길이·쿨다운 없이 곧장 털기. 큰 박자 잠금·멈춤을 잠깐 풀고 끼운 뒤,
## 친 뒤·끊긴 뒤 큰 박자 공격과 잠금을 되돌린다. 우두머리가 준비(뒤로 내닫는 중 포함)이고 영웅이 무적이 아니며 털기 거리 안일 때만.
static func punish_now(e: Enemy, f: BossFrameData, atk: EnemyAttackData = null) -> bool:
	var a := e.attack
	var p := MetaRef.valid(e.target) as Player
	if atk == null and f:
		atk = f.greed_attack  # 셈 시작 밀치기는 check_shove_attack을 넘긴다
	if f == null or atk == null or a == null or p == null or p.is_dead() or p.is_invulnerable() or e.has_meta(BEFORE):
		return false
	if a.state != EnemyAttack.State.READY or a.is_chaining() or BossBreak.broken(e) or e.is_stunned():
		return false
	if e.global_position.distance_to(p.global_position) > atk.trigger_range:
		return false
	var lock: Variant = a.get_meta(BossBigBeat.LOCK) if a.has_meta(BossBigBeat.LOCK) else null
	a.remove_meta(BossBigBeat.LOCK)
	var before := a.data
	if not AttackSwap.to(a, atk) or not a.begin_windup(e.global_position, p):
		AttackSwap.relock(a, before, lock != null)  # 잠금을 잠깐 푼 것을 되돌림
		return false
	e.set_meta(BEFORE, before)
	e.set_meta(PUNISH, before)
	if atk == f.greed_attack:  # 셈 시작 밀치기는 털기 수에 안 셈
		e.set_meta(COUNT, int(e.get_meta(COUNT, 0)) + 1)
	BossFrameStep.stop(e)
	EnemyActions.on_windup(e)
	return true


## 털어도 되는 때 (우두머리·영웅 상태와 거리).
static func allowed(e: Enemy, p: Player, f: BossFrameData) -> bool:
	var a := e.attack
	if a == null or a.state != EnemyAttack.State.READY or a.is_chaining() or a.hold_left > 0.0 or p.is_dead():
		return false
	if BossBreak.broken(e) or e.is_stunned() or BossBreakCheck.checking(e) or BossFrenzyRoar.roaring(e) or e.phase_invuln > 0.0 \
			or BossBigBeat.active(e):
		return false
	if p.is_invulnerable():  # 내닫기·회피·맞은 뒤 무적: 서 있는 것만 벌한다
		return false
	return e.global_position.distance_to(p.global_position) <= f.greed_attack.trigger_range


## 친 뒤 (EnemyActions.on_attack_result): 털기였으면 원래 공격으로, 털기가 이어치기를 열지 않게.
static func on_strike(e: Enemy) -> void:
	if e.has_meta(BEFORE) and e.attack:
		AttackSwap.restore(e.attack, e.get_meta(BEFORE))
		e.remove_meta(BEFORE)
		e.attack._skip_follow = true
		_relock(e)


## 털기 예고가 끊겨 준비로 돌아왔으면 원래 공격으로 (맞을 때와 매 틱 BossFrame.tick).
static func restore_if_dropped(e: Enemy) -> void:
	if e.has_meta(BEFORE) and e.attack and e.attack.state == EnemyAttack.State.READY:
		AttackSwap.restore(e.attack, e.get_meta(BEFORE))
		e.remove_meta(BEFORE)
		_relock(e)
	if e.has_meta(PUNISH) and not e.has_meta(BEFORE) and e.attack and e.attack.state == EnemyAttack.State.READY:
		e.remove_meta(PUNISH)  # 털기가 끝나 준비로: 큰 박자가 다시 본다


## 체크 셈 털기 뒤: 끼워 뒀던 큰 박자 공격을 다시 끼우고 잠근다 (restore는 같은 종류면 다른 것을 골라 버릴 수 있어 직접).
static func _relock(e: Enemy) -> void:
	if not e.has_meta(PUNISH):
		return
	var d := e.get_meta(PUNISH) as EnemyAttackData
	var b := BossBigBeat.of(e)
	if b and b.state == BossBigBeat.State.RUN and d == b.data.attack:
		AttackSwap.relock(e.attack, d)


## 순수 로직: 이번 맞음까지 이어진 연타의 시작 시각 (앞 맞음이 gap초보다 오래거나 그 사이 내닫았으면 지금부터 새로).
static func streak_start(start: float, last: float, now: float, gap: float, dashed: bool = false) -> float:
	return now if now - last > gap or dashed else start


## 순수 로직: 연타가 greed_time초를 넘었고, 지난 털기에서 greed_cooldown초 지났나.
static func should_shove(start: float, shoved_at: float, now: float, f: BossFrameData) -> bool:
	return now - start >= f.greed_time and now - shoved_at >= f.greed_cooldown
