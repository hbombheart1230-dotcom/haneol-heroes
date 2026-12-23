class_name PilsalWaitTally
extends RefCounted
## 걸린 필살이 열리지 않고 기다린 시간을 까닭별로 (12-23 '필살 늘려': 갈다합이 80초 넘는 판에도 2번에 머무는 까닭 찾기). 시험 판만.
## 한 틱에 까닭 하나 (위에서부터 먼저 걸리는 것): gap 필살 사이 쉼·외침 뒤 미룸 / busy 필살이 도는 중 / retry 다시 보기 기다림 /
## phase 단계 전환 / roar 외침 / stun 기절 / chase 따라붙는 내닫기 / atk 공격 중(쉬는 때 아님) / far 시작 거리 밖 / flag 군기 없음 / rest 그로기 뒤 쉼 / quiet 조용해지기.

const KEYS := ["gap", "busy", "retry", "phase", "roar", "stun", "chase", "atk", "far", "flag", "rest", "quiet", "none"]


static func tick(e: Enemy, r: Dictionary, dt: float) -> void:
	var bb := BossBigBeat.of(e)
	if bb == null or bb.clock == null:
		return
	r["pw_frz"] = float(r.get("pw_frz", 0.0)) + (dt if BossFrenzy.on(e) else 0.0)
	if not bb.clock.pending:
		return
	var k := "pw_" + why(e, bb)
	r[k] = float(r.get(k, 0.0)) + dt


static func why(e: Enemy, bb: BossBigBeat) -> String:
	var a := e.attack
	if bb.clock.gap_left > 0.0:
		return "gap"
	if bb.state != BossBigBeat.State.WAIT:
		return "busy"
	if bb.left > 0.0:
		return "retry"
	if e.has_meta(BossPhases.PENDING) or e.phase_invuln > 0.0:
		return "phase"
	if BossFrenzyRoar.roaring(e):
		return "roar"
	if e.is_stunned():
		return "stun"
	if bb.chase_busy.is_valid() and bool(bb.chase_busy.call()):
		return "chase"
	if a.state != EnemyAttack.State.READY or a.is_chaining():
		return "atk"
	if a.start_check.is_valid() and not bool(a.start_check.call(e.global_position)):
		return "far"
	if BossFlag.pilsal_blocked(e):
		return "flag"
	if BossFrame.resting(e):
		return "rest"
	if e.has_meta(PilsalQuiet.WAITED):
		return "quiet"
	return "none"


static func line(hero: String, r: Dictionary) -> String:
	var parts := PackedStringArray()
	for k: String in KEYS:
		if float(r.get("pw_" + k, 0.0)) >= 0.05:
			parts.append("%s %.1f" % [k, float(r["pw_" + k])])
	return "[vs-pilwait] %s frenzy %.1f | %s" % [hero, float(r.get("pw_frz", 0.0)), " ".join(parts)]
