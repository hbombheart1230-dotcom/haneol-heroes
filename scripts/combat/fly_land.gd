class_name FlyLand
extends RefCounted
## 띄워진·크게 날아간 몸이 땅에 닿는 순간 (12-30: 졸병은 누운 채 땅 위에서 한 틀 만에 서고, 3D 몸은 한 자세로 얼어 뜬 채 미끄러지다 내려왔다).
## 나는 동작은 솟아 눕는 데까지만 있다 → 앞쪽에서 펴지고, 떨어지는 동안 거꾸로 되감아 몸을 세우며 발부터 닿는다. 닿으면 짧게 눌린다.
## 그림만 — 높이·날아가는 시간·판정은 AirJuggle·EnemyLaunch 그대로. 값은 AirJuggleData "내려앉음".

const DOWN := &"fly_down"  ## 닿은 때 (게임 초)
const UP := &"fly_up"  ## 나는 동작 중


## 나는 동작의 몫 0~1 (순수): out까지 다 펴지고, back부터 점점 빠르게 되감아 1에서 0 (떨어지는 속도가 붙는다).
static func cell(progress: float, out: float, back: float) -> float:
	if progress < back:
		return clampf(progress / maxf(out, 0.001), 0.0, 1.0)
	var k := clampf((progress - back) / maxf(1.0 - back, 0.001), 0.0, 1.0)
	return 1.0 - k * k


## 나는 진행 (0~1): 띄워진 몸은 오르내림(EnemyAir.arc), 아니면 날아간 몫.
static func phase(e: Enemy) -> float:
	var a := AirJuggle.of(e)
	return a.arc() if a and a.active() and a.disabled else e.launch.progress()


## 지금 보일 몫. 죽은 몸은 되감지 않는다 (서면서 사라지지 않게).
static func share(e: Enemy, progress: float) -> float:
	var d := AirJuggleData.get_default()
	return progress if e.health == null or e.health.is_dead() else cell(progress, d.fly_out, d.fly_back)


## 3D 몸: 나는 동작은 첫 자세부터 떠 있다 → 닿기 섞는 시간만큼 앞서 선 자세로 섞기 시작해, 닿는 때 발이 땅에 있다.
static func drive(e: Enemy, rig: Node, clip: Dictionary) -> void:
	var d := AirJuggleData.get_default()
	var a := AirJuggle.of(e)
	var left: float = a.left() if a and a.active() and a.disabled else e.launch.left()
	var p := phase(e)
	var ahead: float = minf((rig.data as Live3DHeroData).blend_time, left / maxf(1.0 - p, 0.001) * 0.5)
	var dead := e.health != null and e.health.is_dead()
	if not dead and p > 0.0 and left <= ahead:
		rig.play_body("idle", false, -1.0, 1.0)
		rig.pin_body(FlyCell.KEY, 0.0)
		return
	if not dead:
		p /= maxf(1.0 - ahead * (1.0 - p) / maxf(left, 0.001), 0.001)  # 되감기는 섞기 시작할 때 끝난다
	rig.play_body(FlyCell.KEY, false, share(e, minf(p, 1.0)) * d.fly_open_3d * (float(clip["end"]) - float(clip.get("start", 0.0))), 0.0)


## 동작을 고를 때마다: 나는 동작이 끝난 순간을 적는다 (넘어짐·맞음으로 이어지면 그 동작이 제 몸짓을 한다).
static func track(e: Enemy, anim: String) -> void:
	if anim == "fly":
		e.set_meta(UP, true)
	elif e.has_meta(UP) and e.launch.lift() <= 0.0:  # 벽에 막혀 남은 높이를 떨어지는 동안은 아직 안 닿았다
		e.remove_meta(UP)
		if anim == "idle" or anim == "run":
			e.set_meta(DOWN, EnemyAttack.now_sec())


## 닿은 뒤 눌림 (발 기준). 끝나면 표시를 지운다.
static func squash(e: Enemy) -> Vector2:
	if not e.has_meta(DOWN):
		return Vector2.ONE
	var d := AirJuggleData.get_default()
	var k := (EnemyAttack.now_sec() - float(e.get_meta(DOWN))) / maxf(d.touch_time, 0.001)
	if k >= 1.0 or k < 0.0:
		e.remove_meta(DOWN)
		return Vector2.ONE
	return d.touch_squash.lerp(Vector2.ONE, k * k)
