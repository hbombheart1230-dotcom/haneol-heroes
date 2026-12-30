class_name RiderFx
extends Node
## 말 탄 중장의 땅 (35, RiderFxData): 달리는 발굽이 닿는 틀마다 땅이 뒤로 튀고, 돌진은 지나간 길이 갈리고 (SnowWake), 멈춘 자리에서 땅이 답한다 (BossHitFx).
## 적에 붙어 3D 몸의 달리기 동작 시계를 읽는다. 눈길(SnowWake)은 몸 아래, 발굽은 적마다 하나·돌진마다 하나 (그리기 둘씩). 판정·때는 읽기만. 시뮬에는 없음.

const META := &"rider_fx"
const IDLE := 0.6  ## 이만큼 서 있으면 흙을 마르게 놓아 준다

var enemy: Enemy
var data: RiderFxData
var wake: SnowWake
## 지금 돌진 (RiderPose가 읽는다): 달리는 중 · 끝까지 가서 섬 · 도중에 끊김.
enum Run { NONE, GOING, STOOD, CUT }
const LONG := 5.0  ## 길은 몸이 설 때 놓는다 (이 초는 넘지 않게)
var run := Run.NONE
var road: SnowWake
var move: EnemyAttackData
var gone := 0.0
var after := 0.0  ## 달리는 끝을 지났거나 끊긴 뒤 초
var _from := Vector2.ZERO
var _base := Vector2.ZERO
var _way := Vector2.DOWN
var _phase := 0.0
var _still := 0.0
var _dug := 0.0  # 예고에서 마지막으로 본 긁기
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


## 달리기 시작 (ChargeRun.launch): 길을 갈고 true — 부르는 쪽은 군대 공용 띠·터짐을 안 그린다.
static func launch(e: Enemy, r: ChargeRun) -> bool:
	var n := of(e)
	return n != null and n._start(r)


func _start(r: ChargeRun) -> bool:
	if is_instance_valid(road):
		road.done()
	road = SnowWake.lay(enemy.get_parent(), data.palette)
	if road == null:
		return false
	road._thick = Vector2.ZERO  # 꽉 찬 흰 획 없이 처음부터 갈린 길로 눕는다
	road._far = data.bank
	road._mats[0].set_shader_parameter("bare", data.palette.ink.lerp(data.palette.deep, 0.35))
	road._path.append({"at": r.from, "born": 0.0, "far": 0.0})  # 첫 틀에 멀리 가므로 떠난 자리부터 잇는다
	road.follow(enemy, enemy.attack.aim_dir, LONG, wide(r.d) * data.plough_half, data.plough_big)
	move = r.d
	_from = r.from
	_base = r.base
	_way = enemy.attack.aim_dir
	gone = 0.0
	after = 0.0
	run = Run.GOING
	Feedback.shake_to(data.shake.x)
	return true


## 그림의 폭: 판정 폭이되 말이 낼 만한 데까지.
func wide(d: EnemyAttackData) -> float:
	return minf(d.width, data.wide_max)


## 몸이 실제로 간 만큼 (순수): 떠난 자리 0 → 달리는 끝 1. 끝을 지나 미끄러지는 동안도 1.
static func share(from: Vector2, base: Vector2, at: Vector2) -> float:
	var way := base - from
	return clampf((at - from).dot(way) / maxf(way.length_squared(), 1.0), 0.0, 1.0)


## 지금 자리로 간 몫을 다시 잰다 (몸짓이 한 틱 늦지 않게 RiderPose도 부른다).
func measure() -> void:
	if run == Run.GOING:
		gone = maxf(gone, share(_from, _base, enemy.global_position))


## 돌진 몸짓을 아직 이 그림이 맡나: 달리는 동안과 버티는 동안은 공격 칸이 바뀌어도.
func riding(a: EnemyAttack) -> bool:
	return run != Run.NONE and a.state == EnemyAttack.State.RECOVER and (run == Run.GOING or after <= data.brake or move == a.data)


## 돌진 예고에 앞발이 긁어 당기는 틀마다 그 발밑의 땅이 뒤로 튄다 (RiderPose.paw, 있는 발굽 먼지 하나).
func _dig() -> void:
	var a := enemy.attack
	var rush := a != null and a.data != null and a.state == EnemyAttack.State.WINDUP and a.data.kind == EnemyAttackData.Kind.CHARGE
	var now := RiderPose.paw(data, a.windup_ratio()) if rush else 0.0
	if rush and _dug >= 0.6 and now < 0.6 and _ready_wake():
		_still = 0.0
		_kick(a.aim_dir, data.hoof_at.x, _lead, 0, 0.0)
	_dug = now


## 달리는 몸을 지켜본다: 트윈이 제 끝까지 가면 선 것, 누가 끊었으면 (맞아 멈춤·기절·죽음·다른 공격) 끊긴 것.
## 공격 칸(attack.data)은 안 본다: 협공(FoePairs)은 맞은 틱에 원래 공격으로 되돌리지만 몸은 아직 미끄러진다.
func _watch(delta: float) -> void:
	if run == Run.NONE:
		return
	if run != Run.GOING:
		after += delta
		return
	measure()
	if gone >= 1.0:
		after += delta  # 미끄러지는 동안 이미 앞발로 버틴다
	var tw := enemy._charge_tw
	if enemy.health.is_dead() or enemy.is_stunned() or tw == null or enemy.attack.state == EnemyAttack.State.WINDUP:
		run = Run.CUT
		if is_instance_valid(road):
			road.done()
	elif not tw.is_valid():
		run = Run.STOOD
		if is_instance_valid(road):
			road._left = 0.001  # 다음 틀에 마지막 눈을 밀고 놓는다
		_stand()


## 선 자리: 앞발이 버티며 땅이 답한다 (벽에 일찍 섰으면 그 자리).
func _stand() -> void:
	BossHitFx.play(FxWeightData.data().hit(data.stop, FxWeightData.tier_of(enemy, move)), enemy.global_position + _way * data.stop_px, wide(move) * data.stop_k)
	Feedback.shake_to(data.shake.y)


func _exit_tree() -> void:
	_let_go()
	if is_instance_valid(road):
		road.done()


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
	_watch(delta)
	_dig()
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
