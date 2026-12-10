class_name EliteBrace
extends RefCounted
## 정예 버티기 (사용자 12-09 승인, 적장 위협 고치기 3 — 정예가 맞는 동안 35% 묶여 있던 것):
##   개별 멈춤은 짧게 (CommanderThreatData.elite_freeze_scale, EnemyHalt.freeze_scale),
##   예고 중엔 멈추지 않고 떨기만 (elite_windup_brace, EnemyHalt.keeps_going),
##   streak_shove초 넘게 이어 맞으면 (사이 streak_gap초 안) 멈춤을 털고 짧은 밀쳐내기 (shove) — shove_lock초에 한 번.
## 기절(기술이 거는 붙잡기)은 털지 않는다 — 영웅 기술의 몫. 우두머리·중간 우두머리는 해당 없음.

const START := &"brace_streak_start"
const LAST := &"brace_streak_last"
const SHOVED := &"brace_shoved_at"
## 밀쳐내기로 바꿔 끼우기 전 공격 (친 뒤·끊긴 뒤 되돌림).
const BEFORE := &"brace_before"


static func applies(e: Enemy) -> bool:
	return CommanderKit.tier_of(e) == CommanderKit.Tier.ELITE and CommanderKit.data().stagger_on


## 맞을 때 (EnemyDamage.on_damaged, 살아 있을 때): 연타 길이를 재고, 넘으면 밀쳐낸다.
static func on_hit(e: Enemy) -> void:
	if not applies(e) or e.attack == null:
		return
	var d := CommanderKit.data()
	var now := EnemyAttack.now_sec()
	var start := streak_start(float(e.get_meta(START, now)), float(e.get_meta(LAST, -INF)), now, d.streak_gap)
	e.set_meta(START, start)
	e.set_meta(LAST, now)
	restore_if_dropped(e)
	if not should_shove(start, float(e.get_meta(SHOVED, -INF)), now, d) or d.shove == null:
		return
	var a := e.attack
	var p := MetaRef.valid(e.target) as Player
	if p == null or e.is_stunned() or a.state != EnemyAttack.State.READY or a.is_chaining():
		return
	var before := a.data
	if not AttackSwap.to(a, d.shove):
		return
	e._freeze_left = 0.0  # 멈춤을 털고
	a.hold_left = 0.0
	if not a.begin_windup(e.global_position, p):
		AttackSwap.restore(a, before)
		return
	e.set_meta(BEFORE, before)
	e.set_meta(SHOVED, now)
	e.set_meta(START, now)
	EnemyActions.on_windup(e)


## 친 뒤 (EnemyActions.on_attack_result): 밀쳐내기였으면 원래 공격으로 — 회복이 끝나면 미뤄 둔 그 공격이 바로 나오게
## (차례 한 칸 되돌림, 밀쳐내기가 이어치기를 열지 않게: 독립 검토 — 큰 공격 없이 피한 자리 이어치기만 나가던 것).
static func on_strike(e: Enemy) -> void:
	if e.has_meta(BEFORE) and e.attack:
		var a := e.attack
		AttackSwap.restore(a, e.get_meta(BEFORE))
		e.remove_meta(BEFORE)
		a._skip_follow = true
		if a.patterns.size() > 1 and not a.pick_by_range:
			a._pattern_index = posmod(a._pattern_index - 1, a.patterns.size())


## 밀쳐내기 예고가 끊겨 준비로 돌아왔으면 원래 공격으로.
static func restore_if_dropped(e: Enemy) -> void:
	if e.has_meta(BEFORE) and e.attack and e.attack.state == EnemyAttack.State.READY:
		AttackSwap.restore(e.attack, e.get_meta(BEFORE))  # 아직 안 친 차례 그대로 (되돌림·이어치기 손대지 않음)
		e.remove_meta(BEFORE)


## 순수 로직: 이번 맞음까지 이어진 연타의 시작 시각 (앞 맞음이 gap초보다 오래면 지금부터 새로).
static func streak_start(start: float, last: float, now: float, gap: float) -> float:
	return now if now - last > gap else start


## 순수 로직: 연타가 streak_shove초를 넘었고, 지난 밀쳐내기에서 shove_lock초 지났나.
static func should_shove(start: float, shoved_at: float, now: float, d: CommanderThreatData) -> bool:
	return now - start >= d.streak_shove and now - shoved_at >= d.shove_lock
