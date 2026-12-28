class_name RiderFx
extends Node
## 말 탄 중장의 땅 (35, RiderFxData): 달리는 발굽이 닿는 틀마다 땅이 뒤로 튀고, 돌진은 지나간 길이 갈리고 (SoilWake), 멈춘 자리에서 땅이 답한다 (BossHitFx).
## 적에 붙어 3D 몸의 달리기 동작 시계를 읽는다. 흙은 몸 아래, 적마다 SoilWake 하나 (그리기 둘). 판정·때는 읽기만. 시뮬에는 없음.

const META := &"rider_fx"
const IDLE := 0.6  ## 이만큼 서 있으면 흙을 마르게 놓아 준다
const LOOP := 1.1667  ## 달리기 동작 한 바퀴 (초)

var enemy: Enemy
var data: RiderFxData
var wake: SoilWake
var _phase := 0.0
var _still := 0.0
var _foot := 1.0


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
	if n == null or not n._ready_wake():
		return false
	var k := n.data
	n.wake.follow(e, e.attack.aim_dir, d.charge_time + 0.05, d.width * k.plough_half, k.plough_big)
	n._still = 0.0
	Feedback.shake_to(k.shake.x)
	var to := e.global_position + e.attack.aim_dir * d.length
	if e.data.boss_feel:
		to = EnemyActions.charge_stop(e, to)
	BossHitFx.play(FxWeightData.data().hit(k.stop, FxWeightData.tier_of(e, d)), to, d.width * k.stop_k, 0.0, null, d.charge_time * 0.75)
	e.create_tween().tween_callback(Feedback.shake_to.bind(k.shake.y)).set_delay(d.charge_time)
	return true


func _exit_tree() -> void:
	_let_go()


func _let_go() -> void:
	if is_instance_valid(wake):
		wake.done()
	wake = null


func _ready_wake() -> bool:
	if not is_instance_valid(wake) or wake._done >= 0.0:
		wake = SoilWake.make(enemy.get_parent(), data.palette)
	return wake != null


func _physics_process(delta: float) -> void:
	var rig := EnemySprite3D.rig_of(enemy)
	if rig == null or not is_instance_valid(rig):
		return
	var v := enemy.velocity
	var going: bool = rig.body_anim() == "run" and v.length() > 40.0 and not enemy.is_charging()
	if not going:
		_still += delta
		if _still > IDLE:
			_let_go()
			_phase = 0.0
		return
	_still = 0.0
	var was := _phase
	_phase = fposmod(_phase + delta * float(rig.body_speed()) * data.strides / LOOP, 1.0)
	for i in 2:
		if passed(was, _phase, data.beats[i]) and _ready_wake():
			_kick(v.normalized(), data.hoof_at[i], i)


## 걸음 시계가 from → to로 가며 mark를 지났나 (순수, 한 바퀴 넘어감 포함).
static func passed(from: float, to: float, mark: float) -> bool:
	return mark > from and mark <= to if to >= from else mark > from or mark <= to


func _kick(way: Vector2, along: float, which: int) -> void:
	_foot = -_foot
	var k := EnemySprite.look(enemy)
	var at := enemy.global_position + (way * along + way.orthogonal() * _foot * data.hoof_side) * k * Vector2(1.0, 0.7)
	wake.kick(at, SoilWake.splay(way, _foot), VfxRng.range_f(data.kick_px.x, data.kick_px.y) * (1.0 if which else 0.75), VfxRng.range_f(data.kick_big.x, data.kick_big.y))
