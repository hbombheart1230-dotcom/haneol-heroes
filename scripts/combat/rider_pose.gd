class_name RiderPose
extends RefCounted
## 말 탄 중장의 돌진 몸짓 (35, RiderFxData.pose): 예고 동안 뒷발을 몸 밑에 모아 낮추고 → 간 거리만큼 한 걸음을 크게 뻗고 → 앞발로 버티며 선다.
## 예전에는 트윈이 몸을 옮기는 동안 velocity가 0이라 달리기 재생이 0.15배로 떨어져 선 말이 그대로 미끄러졌다. 그림만.


## 달리기 동작 한 바퀴의 몫 (순수). ready = 예고 진행 0~1, gone = 돌진에서 간 거리의 몫 0~1 (아직이면 0 아래), after = 멈춘 뒤 초.
static func at(d: RiderFxData, ready: float, gone: float, after: float) -> float:
	if gone < 0.0:
		var k := smoothstep(0.0, 0.45, ready)
		return lerpf(maxf(d.pose.x - 0.17, 0.0), d.pose.x, k)
	if after <= 0.0:
		return lerpf(d.pose.y, d.pose.z, clampf(gone, 0.0, 1.0))
	var b := clampf(after / maxf(d.brake, 0.01), 0.0, 1.0)
	return lerpf(d.pose.z, d.pose.w, 1.0 - (1.0 - b) * (1.0 - b))


## 달리기 동작 한 바퀴의 초: 3D 동작은 구운 시트의 길이로 늘려 쓴다 (EnemySprite3D.durations → ClipSlicer).
static func loop(e: EnemyData) -> float:
	return maxf(EnemyMotion.loop_sec(e.sprite_sheet, "run"), 0.1)


## 돌진 트윈이 간 거리의 몫 (Enemy._charge_to: QUAD·EASE_OUT). 돌진 중이 아니면 -1.
static func covered(e: Enemy, seconds: float) -> float:
	if not e.is_charging():
		return -1.0
	var u := clampf(e._charge_tw.get_total_elapsed_time() / maxf(seconds, 0.01), 0.0, 1.0)
	return 1.0 - (1.0 - u) * (1.0 - u)


## EnemySprite3D.sync가 묻는다: 돌진이면 제 자세를 틀고 true.
static func drive(e: Enemy, rig: Node, anim: String, face: Vector2) -> bool:
	var d := e.data.rider if e.data else null
	if d == null:
		return false
	var fx := RiderFx.of(e)  # 달리는 발굽의 땅
	var a := e.attack
	if a == null or a.data == null or a.data.kind != EnemyAttackData.Kind.CHARGE or a.state == EnemyAttack.State.READY or anim != "run":
		return false
	var delta := e.get_physics_process_delta_time()
	rig.set_facing(face, delta)
	if a.state == EnemyAttack.State.WINDUP:
		rig.play_body("run", false, at(d, a.windup_ratio(), -1.0, 0.0) * loop(e.data), 1.0)
		return true
	var gone := covered(e, a.data.charge_time)
	var after := a.recover_ratio() * a._recover_total - a.data.charge_time
	if fx:
		fx.pin(d.pose.w)
	if gone < 0.0 and after > d.brake:  # 버틴 뒤에는 선 자세로 숨을 고른다 (제자리 달리기 없게)
		rig.play_body("idle", false, -1.0, 1.0)
	else:
		rig.play_body("run", false, at(d, 1.0, maxf(gone, 0.0) if gone >= 0.0 else 1.0, 0.0 if gone >= 0.0 else maxf(after, 0.001)) * loop(e.data), 1.0)
	return true
