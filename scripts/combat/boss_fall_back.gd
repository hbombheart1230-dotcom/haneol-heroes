class_name BossFallBack
extends RefCounted
## 물러섰다 다시 뛰어듦 (BossFrameCalls 체력 문턱 등장): 우두머리가 영웅 반대쪽으로 fall_back_px 물러나 fall_back_time초 서 있고
## (공격도 쉼), 끝나면 멀어진 거리 때문에 따라붙는 내닫기(BossChaseDash, 붉은 예고)로 다시 뛰어든다. 걸음은 EnemyTraits.adjust가 여기로.

const META := &"boss_fall_back"


static func start(e: Enemy, c: BossFrameCallsData) -> void:
	var p := MetaRef.valid(e.target) as Node2D
	var away := (e.global_position - p.global_position).normalized() if p else Vector2.UP
	if away == Vector2.ZERO:
		away = Vector2.UP
	BossChaseDash.interrupt(e)
	var until := EnemyAttack.now_sec() + c.fall_back_time
	if e.attack and SwingThrough.defers(e):  # 예고 중: 그 공격은 끝까지 치고, 친 뒤 남은 물러남 동안 쉼
		SwingThrough.later(e, &"fall_hold", func() -> void: e.attack.hold(maxf(until - EnemyAttack.now_sec(), 0.0)))
	elif e.attack:
		e.attack.hold(c.fall_back_time)
	e.set_meta(META, {"from": e.global_position, "away": away, "px": c.fall_back_px, "until": until,
		"speed": e.move_speed * c.fall_back_speed_mult})


static func active(e: Enemy) -> bool:
	if not e.has_meta(META):
		return false
	if EnemyAttack.now_sec() >= float((e.get_meta(META) as Dictionary)["until"]):
		e.remove_meta(META)
		return false
	return true


## 걸음 (EnemyTraits.adjust 맨 앞): 물러날 거리가 남았으면 영웅 반대쪽으로, 다 물러났으면 섬.
static func steer(e: Enemy, chase: Vector2) -> Vector2:
	if not active(e):
		return chase
	var m: Dictionary = e.get_meta(META)
	var gone := e.global_position.distance_to(m["from"])
	return (m["away"] as Vector2) * float(m["speed"]) if gone < float(m["px"]) else Vector2.ZERO
