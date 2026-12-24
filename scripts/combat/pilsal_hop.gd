class_name PilsalHop
extends RefCounted
## 필살 마지막 타 앞에 대장이 뛰어 자리를 옮긴다 (12-23, 오이당 = 멀리 · 소다 = 영웅 곁): 옮겨 서는 것 자체가 예고 (PilsalShape.hops).
## 범위가 굳는 순간에 맞춰 내려앉는다. 뛰는 동안에도 범위가 영웅을 따라가므로 갈 자리도 매 틱 다시 읽는다. 판정·맞음은 그대로 (뜬 동안도 맞는다).
## 굳을 때까지 시간이 모자라면 (접힌 필살의 늦은 타는 바로 굳는다) 굳은 뒤까지 SHORT초에 마저 뛴다 — 순간 이동하지 않게.

const LIFT := &"pilsal_hop_lift"  # 몸 그림이 떠 있는 높이 (EnemyLeap.lift가 읽음)
const FROM := &"pilsal_hop_from"  # {at 뛴 자리, t0, t1}
const DONE := &"pilsal_hop_done"
const SHORT := 0.3


## 매 틱 (PilsalRange.tick, 굳은 뒤에도).
static func tick(e: Enemy) -> void:
	var f := BossFrame.of(e)
	if f == null or not PilsalShape.hops(f.pilsal_range_kind) or not e.has_meta(PilsalRange.LOCK_AT) or e.has_meta(DONE):
		return
	var now := EnemyAttack.now_sec()
	var end := float(e.get_meta(PilsalRange.LOCK_AT))
	if not e.has_meta(FROM):
		if end - now > f.pilsal_hop_time:
			return
		e.set_meta(FROM, {"at": e.global_position, "t0": now, "t1": maxf(end, now + minf(SHORT, f.pilsal_hop_time))})
		var shout := e.data.boss_feel.phase_anim if e.data and e.data.boss_feel else &""
		if shout != &"" and f.pilsal_sweep == null:  # 칼을 휘두르는 대장은 그 공격의 치켜든 자세 그대로 뛴다 (12-24)
			EnemySprite.show_pose(e, shout, f.pilsal_hop_time)
	var hop: Dictionary = e.get_meta(FROM)
	var k := clampf((now - float(hop["t0"])) / maxf(float(hop["t1"]) - float(hop["t0"]), 0.01), 0.0, 1.0)
	e.global_position = (hop["at"] as Vector2).lerp(goal(e, f), k * k * (3.0 - 2.0 * k))
	e.set_meta(LIFT, height(k, f.pilsal_hop_px))
	if k >= 1.0:
		clear(e)
		e.set_meta(DONE, true)
		if Feedback.instance:
			Feedback.instance.play(&"e_heavy", 0.0, 0.8)
			Feedback.instance.add_trauma(Feedback.instance.feel.poise_trauma * 1.3)


## 내려앉을 자리 (걸을 수 있는 곳 안).
static func goal(e: Enemy, f: BossFrameData) -> Vector2:
	var to: Vector2 = e.get_meta(PilsalRange.CENTER) + PilsalShape.stand(f.pilsal_range_kind, e.get_meta(PilsalRange.DIR), PilsalRange.exit_of(e), f.pilsal_range_size)
	var sp := e.get_parent() as EnemySpawner
	return WalkArea.clamp_point(sp.walk_area, to) if sp and sp.walk_area.size() >= 3 else to


## 순수: k(0~1) 때의 높이. 오를 땐 빠르고 꼭대기에서 머물다 뚝 떨어진다.
static func height(k: float, top: float) -> float:
	return top * sin(PI * pow(clampf(k, 0.0, 1.0), 0.8))


static func clear(e: Enemy) -> void:
	e.remove_meta(LIFT)
	e.remove_meta(FROM)
	e.remove_meta(DONE)
