class_name PilsalLateBlow
extends RefCounted
## 반드시 맞는 필살이 시작도 못 하고 접힐 때 (BossBigBeat._abort — 영웅이 걸어서 멀리 가 우두머리가 칼을 못 뻗음):
## 그냥 접으면 걸어 도망이 살 길이 된다 (12-17 사용자: 답 아니면 내닫기로 범위 밖만). 그래서 범위를 지금 굳히고
## lock초 뒤 그 범위에 마지막 타를 떨어뜨린다 — 안이면 맞고, 밖(내닫기)이면 '피했다'. 필살은 접힌 그대로 다시 건다 (시계 pending).

const LATE := &"pilsal_late_blow"


## 걸린 반드시 맞는 타가 있으면 늦은 타를 걸고 true (호출자는 범위를 지우지 않는다 — BossPilsalAnswer.clear가 LATE를 본다).
static func start(e: Enemy) -> bool:
	if e == null or not is_instance_valid(e) or not e.has_meta(BossPilsalAnswer.MUST_HIT) or not PilsalRange.active(e) or not e.is_inside_tree():
		return false
	var p := MetaRef.valid(e.target) as Player
	var dmg: int = e.attack.damage_for(p) if e.attack and p else 0
	e.set_meta(LATE, true)
	PilsalRange.lock_now(e)
	var f := BossFrame.of(e)
	var ref: WeakRef = weakref(e)
	TickDelay.after(e, (f.pilsal_range_lock if f else 0.8) + 0.05, func() -> void: _land(ref, dmg))  # 판 시계 (TickDelay — 시뮬·멈춤 따름)
	return true


static func _land(ref: WeakRef, dmg: int) -> void:
	var o: Object = ref.get_ref()
	if not is_instance_valid(o) or not (o is Enemy):
		return
	var e: Enemy = o
	e.remove_meta(LATE)
	if e.health == null or e.health.is_dead():  # 쓰러진 대장의 늦은 타는 없다
		PilsalRange.clear(e)
		return
	var p := MetaRef.valid(e.target) as Player
	PilsalBlowFx.play(e)
	if p and not p.is_dead():
		if PilsalRange.hits(e, p):
			p.apply_hit(dmg)
		else:
			BigBeatCueView.dodged(e)
	PilsalRange.clear(e)
