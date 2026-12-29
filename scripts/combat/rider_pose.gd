class_name RiderPose
extends RefCounted
## 말 탄 중장의 돌진 몸짓 (35, RiderFxData.pose): 예고 동안 뒷발을 몸 밑에 모아 낮추고 → 간 거리만큼 한 걸음을 크게 뻗고 → 앞발로 버티며 선다.
## 예전에는 트윈이 몸을 옮기는 동안 velocity가 0이라 달리기 재생이 0.15배로 떨어져 선 말이 그대로 미끄러졌다. 그림만.

## 맞아 움찔·넘어짐·날아감은 제 동작이 먼저.
const LYING := ["hit", "down", "fly"]


## 달리기 동작 한 바퀴의 몫 (순수). ready = 예고 진행 0~1, gone = 돌진에서 실제 간 거리의 몫 0~1 (아직이면 0 아래),
## after = 끝을 지나 버티기 시작한 뒤 초 (도중에 끊기면 그 자세에서 버틴다).
static func at(d: RiderFxData, ready: float, gone: float, after: float) -> float:
	if gone < 0.0:
		var k := smoothstep(0.0, d.paw_span.x, ready)
		return lerpf(maxf(d.pose.x - 0.17, 0.0), d.pose.x, k) - d.paw_swing * paw(d, ready)
	var stride := lerpf(d.pose.y, d.pose.z, clampf(gone, 0.0, 1.0))
	if after <= 0.0:
		return stride
	var b := clampf(after / maxf(d.brake, 0.01), 0.0, 1.0)
	return lerpf(stride, d.pose.w, 1.0 - (1.0 - b) * (1.0 - b))


## 앞발 긁기 (순수): 0 = 모은 자세, 1 = 앞발을 내밀었다. 천천히 내밀고 확 긁어 당긴다. 긁는 때 밖이면 0 (마지막은 멎는다).
static func paw(d: RiderFxData, ready: float) -> float:
	if d.paws <= 0 or ready <= d.paw_span.x or ready >= d.paw_span.y:
		return 0.0
	var f := fposmod((ready - d.paw_span.x) / (d.paw_span.y - d.paw_span.x) * d.paws, 1.0)
	return smoothstep(0.0, 0.55, f) * (1.0 - smoothstep(0.6, 0.85, f))


## 달리기 동작 한 바퀴의 초: 3D 동작은 구운 시트의 길이로 늘려 쓴다 (EnemySprite3D.durations → ClipSlicer).
static func loop(e: EnemyData) -> float:
	return maxf(EnemyMotion.loop_sec(e.sprite_sheet, "run"), 0.1)


## EnemySprite3D.sync가 묻는다: 돌진이면 제 자세를 틀고 true.
static func drive(e: Enemy, rig: Node, anim: String, face: Vector2) -> bool:
	var d := e.data.rider if e.data else null
	if d == null:
		return false
	var fx := RiderFx.of(e)  # 달리는 발굽의 땅
	var a := e.attack
	if a == null or a.data == null or anim in LYING:
		return false
	var going := fx != null and fx.riding(a)
	if not going and (a.state != EnemyAttack.State.WINDUP or a.data.kind != EnemyAttackData.Kind.CHARGE or anim != "run"):
		return false
	rig.set_facing(face, e.get_physics_process_delta_time())
	if not going:
		rig.play_body("run", false, at(d, a.windup_ratio(), -1.0, 0.0) * loop(e.data), 1.0)
		return true
	fx.pin(d.pose.w)
	fx.measure()
	if fx.run != RiderFx.Run.GOING and fx.after > d.brake:  # 버틴 뒤에는 선 자세로 숨을 고른다 (제자리 달리기 없게)
		if e.velocity.length() > EnemyMotionData.get_default().idle_below:  # 버틴 뒤 돌아서는 걸음 (RiderStance)
			rig.play_body("run", false, -1.0, EnemySprite3D.run_rate(e, rig.data))
		else:
			rig.play_body("idle", false, -1.0, 1.0)
	else:
		rig.play_body("run", false, at(d, 1.0, fx.gone, fx.after) * loop(e.data), 1.0)
	return true
