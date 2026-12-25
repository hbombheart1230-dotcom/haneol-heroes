class_name BossHeldPose
extends RefCounted
## 3D 대장이 공격 밖에서 자세를 잡고 버티는 그림 (12-25 구루시마: 바람 = 칼을 치켜들고 숨을 들이켬, 물살 필살 = 칼을 뒤로 뺌). 그림만 — 판정·시간은 부른 쪽.
## 동작 하나의 앞부분을 raise초에 걸쳐 to초 칸까지 틀고 거기서 버틴다. 걸어 둔 시간이 지나거나 drop하면 평소 자세로.

const META := &"boss_held_pose"  # [동작, 부터, 까지, 시작 때, 드는 초, 끝 때]


static func hold(e: Enemy, key: String, from: float, to: float, raise: float, seconds: float) -> void:
	var now := EnemyAttack.now_sec()
	e.set_meta(META, [key, from, to, now, maxf(raise, 0.01), now + seconds])


static func drop(e: Enemy) -> void:
	e.remove_meta(META)


## 지금 버티는 동작의 시각 (동작 시작부터 초). 버티지 않으면 -1.
static func at(e: Enemy) -> float:
	if not e.has_meta(META):
		return -1.0
	var m: Array = e.get_meta(META)
	var now := EnemyAttack.now_sec()
	if now >= float(m[5]):
		e.remove_meta(META)
		return -1.0
	var k := clampf((now - float(m[3])) / float(m[4]), 0.0, 1.0)
	return lerpf(float(m[1]), float(m[2]), 1.0 - (1.0 - k) * (1.0 - k)) + (0.012 * sin(now * 34.0) if k >= 1.0 else 0.0)  # 버티는 떨림


## EnemySprite3D.sync가 먼저 묻는다: 이 자세가 앞서면 틀고 true.
static func drive(e: Enemy, rig: Node, face: Vector2) -> bool:
	var t := at(e)
	if t < 0.0 or (e.attack and e.attack.state != EnemyAttack.State.READY) or e.is_stunned():
		return false
	var key := String((e.get_meta(META) as Array)[0])
	if not rig.has_anim(key):
		return false
	rig.set_facing(face, e.get_physics_process_delta_time())
	rig.play_body(key, false, maxf(t, 0.0), 0.0)
	return true
