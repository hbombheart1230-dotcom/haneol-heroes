class_name EnemyRetreat
extends Node
## 물러나 흩어짐 (EnemyData.defeat_retreat, 사용자 12-05 '가'): 기록상 살아남은 장수(와키자카·시마즈·이만주·모용희·도도)의 망령은
## 쓰러뜨려도 죽지 않는다 — 등을 돌려 retreat_time초 동안 영웅 반대쪽으로 retreat_px 물러나며 먹 안개로 옅어져 사라진다.
## 새 그림 없음: 달리는 동작(있으면, 영웅 반대 방향)·이동·투명, 반쯤에 군대별 흩어짐 모양(Feedback.enemy_dissolved).
## 죽는 순간의 일(killed 신호·처치 연출·승리)은 EnemyDeathPose와 같이 그 순간에 일어난다 — 몸만 남는다. 시간은 GameTime.now_ms.

var enemy: Enemy
var _start_ms: int = 0
var _from := Vector2.ZERO
var _away := Vector2.UP
var _burst := false


## 물러나는 장수면 시작하고 true. 아니면 false (부른 쪽이 죽는 동작으로).
static func begin(e: Enemy) -> bool:
	if e == null or e.data == null or not e.data.defeat_retreat:
		return false
	leave(e)
	return true


## 살아서 떠남 (Lifetime: 부른 기마 졸병의 때가 다함, 39): 같은 모습으로 달아난다. 하던 예고는 거두고, 겨눔·남은 적 수에서 바로 빠진다.
static func ride_off(e: Enemy) -> void:
	if e.attack:
		e.attack.cancel()
	e.health.damageable = false  # 이미 걸려 있던 기술·대장 쓰러짐 정리가 떠나는 몸을 처치로 세지 않게
	e.remove_from_group(Enemy.GROUP)
	leave(e)


static func leave(e: Enemy) -> void:
	var r := EnemyRetreat.new()
	r.name = "Retreat"
	r.enemy = e
	r._start_ms = GameTime.now_ms()
	r._from = e.global_position
	var p := MetaRef.valid(e.target) as Node2D
	var off := e.global_position - p.global_position if p else Vector2.ZERO
	r._away = off.normalized() if off.length_squared() > 1.0 else Vector2.UP
	e.set_meta(EnemyDeathPose.META, r)  # 남은 몸 표시 (Enemy._draw: 이름표·막대 없이 그림만, 스포너: 살아 있는 수에서 뺌)
	e.add_child(r)
	r._still(e)


## 진행 (순수, 시험용): 0 → 1.
static func progress(elapsed_ms: int, total_s: float) -> float:
	return clampf(float(elapsed_ms) / maxf(total_s * 1000.0, 1.0), 0.0, 1.0)


## 물러난 거리: 빠르게 출발해 느려짐 (k 0~1).
static func offset(k: float, px: float) -> float:
	return px * (1.0 - (1.0 - k) * (1.0 - k))


func _still(e: Enemy) -> void:
	EnemyHitLean.clear(e)  # 맞아 넘어간 채 달아나지 않게
	e.set_physics_process(false)
	e.velocity = Vector2.ZERO
	e.collision_layer = 0
	e.collision_mask = 0
	for n in e.find_children("*", "Area2D", true, false):
		(n as Area2D).set_deferred("monitoring", false)
		(n as Area2D).set_deferred("monitorable", false)
	var sheet := e.data.sprite_sheet
	if e.sprite and sheet and sheet.has_anim("run") and EnemySprite3D.rig_of(e) == null:  # 등을 돌려 달아나는 쪽 (영웅 반대; 3D 몸은 지금 자세 그대로)
		e.sprite.play(StringName("run_%d" % sheet.dir_index(_away)))
		e.sprite.speed_scale = 1.0
	var rig := EnemySprite3D.rig_of(e)
	if rig:  # 3D 몸: 물리가 꺼져 EnemySprite3D.sync가 안 돈다 → 여기서 등을 돌려 달리게 (검토 ef15f1a6)
		rig.set_facing(_away, 100.0)
		rig.set_upper("", false, false, 1.0, 100.0)
		rig.play_body("run", true, 0.0, 1.0)
	if e.sprite:
		e.sprite.rotation = 0.0
		e.sprite.modulate = Color.WHITE
	e.queue_redraw()


func _process(_delta: float) -> void:
	if not is_instance_valid(enemy):
		return
	var k := progress(GameTime.now_ms() - _start_ms, enemy.data.retreat_time)
	enemy.global_position = _from + _away * offset(k, enemy.data.retreat_px)
	if enemy.sprite:
		enemy.sprite.modulate.a = 1.0 - k
	if k >= 0.5 and not _burst:
		_burst = true
		Feedback.enemy_dissolved(enemy)  # 먹 안개로 흩어짐 (군대별 모양)
	if k >= 1.0:
		enemy.queue_free()
