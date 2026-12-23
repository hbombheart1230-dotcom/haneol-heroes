class_name PilsalHop
extends RefCounted
## 필살 마지막 타 앞에 대장이 뛰어 자리를 옮긴다 (12-23, 오이당 = 멀리 · 소다 = 영웅 코앞): 옮겨 서는 것 자체가 예고 (PilsalShape.hops).
## 범위가 굳는 순간에 맞춰 내려앉는다. 뛰는 동안에도 범위가 영웅을 따라가므로 갈 자리도 매 틱 다시 읽는다. 판정·맞음은 그대로 (뜬 동안도 맞는다).

const LIFT := &"pilsal_hop_lift"  # 몸 그림이 떠 있는 높이 (EnemyLeap.lift가 읽음)
const FROM := &"pilsal_hop_from"


## 매 틱 (PilsalRange.tick, 굳기 전).
static func tick(e: Enemy) -> void:
	var f := BossFrame.of(e)
	if f == null or not PilsalShape.hops(f.pilsal_range_kind) or not e.has_meta(PilsalRange.LOCK_AT):
		return
	var left := float(e.get_meta(PilsalRange.LOCK_AT)) - EnemyAttack.now_sec()
	if left > f.pilsal_hop_time:
		return
	if not e.has_meta(FROM):
		e.set_meta(FROM, e.global_position)
		var shout := e.data.boss_feel.phase_anim if e.data and e.data.boss_feel else &""
		if shout != &"":
			EnemySprite.show_pose(e, shout, f.pilsal_hop_time)
	var k := clampf(1.0 - left / maxf(f.pilsal_hop_time, 0.01), 0.0, 1.0)
	var to: Vector2 = e.get_meta(PilsalRange.CENTER) + PilsalShape.stand(f.pilsal_range_kind, e.get_meta(PilsalRange.DIR), PilsalRange.exit_of(e), f.pilsal_range_size)
	e.global_position = (e.get_meta(FROM) as Vector2).lerp(to, k * k * (3.0 - 2.0 * k))
	e.set_meta(LIFT, height(k, f.pilsal_hop_px))
	if k >= 1.0:
		clear(e)
		if Feedback.instance:
			Feedback.instance.play(&"e_heavy", 0.0, 0.8)
			Feedback.instance.add_trauma(Feedback.instance.feel.poise_trauma * 1.3)


## 순수: k(0~1) 때의 높이. 오를 땐 빠르고 꼭대기에서 머물다 뚝 떨어진다.
static func height(k: float, top: float) -> float:
	return top * sin(PI * pow(clampf(k, 0.0, 1.0), 0.8))


static func clear(e: Enemy) -> void:
	e.remove_meta(LIFT)
	e.remove_meta(FROM)
