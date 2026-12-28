class_name RiderFx
extends Node
## 말 탄 중장의 땅 (35, RiderFxData): 달리는 발굽이 닿는 틀마다 땅이 뒤로 튀고, 돌진은 지나간 길이 갈리고 (SnowWake), 멈춘 자리에서 땅이 답한다 (BossHitFx).
## 적에 붙어 3D 몸의 달리기 동작 시계를 읽는다. 눈길(SnowWake)은 몸 아래, 발굽은 적마다 하나·돌진마다 하나 (그리기 둘씩). 판정·때는 읽기만. 시뮬에는 없음.

const META := &"rider_fx"
const IDLE := 0.6  ## 이만큼 서 있으면 흙을 마르게 놓아 준다

var enemy: Enemy
var data: RiderFxData
var wake: SnowWake
var _phase := 0.0
var _still := 0.0
var _lead := 1.0  # 먼저 닿는 쪽


static func of(e: Enemy) -> RiderFx:
	var n := MetaRef.live(e, META) as RiderFx
	if n or e.data == null or e.data.rider == null or GameTime.clock.is_valid() or not e.is_inside_tree():
		return n
	n = RiderFx.new()
	n.enemy = e
	n.data = e.data.rider
	e.set_meta(META, n)
	e.add_child(n)
	return n


## 치는 순간 (EnemyActions.on_attack_result): 돌진이면 길을 갈고 true — 부르는 쪽은 군대 공용 띠·터짐을 안 그린다.
static func strike(e: Enemy) -> bool:
	var d := e.attack.data if e.attack else null
	var n := of(e) if d and d.kind == EnemyAttackData.Kind.CHARGE else null
	var road := SnowWake.lay(e.get_parent(), n.data.palette) if n else null
	if road == null:
		return false
	var k := n.data
	road._thick = Vector2.ZERO  # 꽉 찬 흰 획 없이 처음부터 갈린 길로 눕는다
	road._far = k.bank
	road._mats[0].set_shader_parameter("bare", k.palette.ink.lerp(k.palette.deep, 0.35))
	road._path.append({"at": e.global_position, "born": 0.0, "far": 0.0})  # 첫 틀에 백 px 가까이 가므로 떠난 자리부터 잇는다
	road.follow(e, e.attack.aim_dir, d.charge_time + 0.05, d.width * k.plough_half, k.plough_big)
	Feedback.shake_to(k.shake.x)
	e.create_tween().tween_callback(n._stand.bind(d)).set_delay(d.charge_time)
	return true


## 멈춘 자리: 앞발이 버티며 땅이 답한다 (벽에 일찍 멎었으면 그 자리). 돌진이 끊겼거나 기절·죽음이면 없음.
func _stand(d: EnemyAttackData) -> void:
	if enemy.health.is_dead() or enemy.is_stunned() or enemy.attack.state != EnemyAttack.State.RECOVER or enemy.attack.data != d:
		return
	BossHitFx.play(FxWeightData.data().hit(data.stop, FxWeightData.tier_of(enemy, d)), enemy.global_position + enemy.attack.aim_dir * data.stop_px, d.width * data.stop_k)
	Feedback.shake_to(data.shake.y)


func _exit_tree() -> void:
	_let_go()


func _let_go() -> void:
	if is_instance_valid(wake):
		wake.done()
	wake = null


func _ready_wake() -> bool:
	if not is_instance_valid(wake) or wake._done >= 0.0:
		wake = SnowWake.lay(enemy.get_parent(), data.palette)
		if wake:
			wake._wide = 0.0  # 발굽 자리는 여기서 정한다
	return wake != null


func _physics_process(delta: float) -> void:
	var rig := EnemySprite3D.rig_of(enemy)
	if rig == null or not is_instance_valid(rig):
		return
	if rig.body_anim() != "run":
		_phase = 0.0  # 달리기는 늘 처음부터 다시 돈다 (Live3DRig.play_body)
		_rest(delta)
		return
	var was := _phase
	_phase = fposmod(_phase + delta * float(rig.body_speed()) * data.strides / RiderPose.loop(enemy.data), 1.0)
	var v := enemy.velocity
	if v.length() < 40.0 or enemy.is_charging():
		_rest(delta)
		return
	_still = 0.0
	for i in 2:
		if passed(was, _phase, data.beats[i]) and _ready_wake():
			for side: float in [-1.0, 1.0]:  # 내닫는 말은 두 발을 거의 함께 디딘다
				_kick(v.normalized(), data.hoof_at[i], side, i, 0.0 if side == _lead else 0.05)
			_lead = -_lead


func _rest(delta: float) -> void:
	_still += delta
	if _still > IDLE:
		_let_go()


## 돌진 몸짓(RiderPose)이 달리기 동작을 제 자리(한 바퀴의 몫)로 틀었다: 이어 달릴 때 발굽이 그 자리부터 맞게.
func pin(k: float) -> void:
	_phase = fposmod(k * data.strides, 1.0)


## 걸음 시계가 from → to로 가며 mark를 지났나 (순수, 한 바퀴 넘어감 포함).
static func passed(from: float, to: float, mark: float) -> bool:
	return mark > from and mark <= to if to >= from else mark > from or mark <= to


func _kick(way: Vector2, along: float, side: float, which: int, late: float) -> void:
	var k := EnemySprite.look(enemy)
	var at := enemy.global_position + (way * along + way.orthogonal() * side * data.hoof_side) * k * Vector2(1.0, 0.7) + Vector2(0.0, data.hoof_down * k)
	wake._heading = (-way + way.orthogonal() * side * VfxRng.range_f(0.15, 0.5)).normalized()  # 뒤로 찬다
	wake._side = side
	wake.kick(at, wake._heading, VfxRng.range_f(data.kick_px.x, data.kick_px.y) * (1.0 if which else 0.75), VfxRng.range_f(data.kick_big.x, data.kick_big.y), late)
