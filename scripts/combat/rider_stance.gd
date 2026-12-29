class_name RiderStance
extends RefCounted
## 기마의 짜임 (37, 사용자 12-29 "아직도 묵직함이 떨어져 덜 움직이다가 확 뛰게"): 선다 → 모은다 → 터진다 → 멎는다. 값은 GallopData.
##   선다: 영웅에서 stand_px쯤에 멈춰 노려본다. 볼 쪽이 많이 어긋나면 제자리에서 휙 돌지 않고 두세 걸음으로 돌아선다.
##   모은다: 돌진 예고 동안은 한 발도 나가지 않는다 (몸짓은 RiderPose). 터진다: 처음이 가장 빠르게 (ChargeRun, burst_mult·share).
##   멎는다: 발굽으로 미끄러진 뒤 brace_sec 버티고, 돌아서서 걸어 제자리로.
## 어디로 갈지는 하던 대로 정한다 (붙기 차례·대형·대장전 자리·벌어지기): 여기는 그 걸음을 무겁게 거를 뿐이다. 졸병 기마는 GallopRun이 부른다.

const META := &"rider_stance"
const WAIT := &"rider_wait"  ## 공격(EnemyAttack)에: 아직 시작하지 않는다 (EnemyAttackPhase.may_start). 멈춤(hold)이 아니라 따라붙는 내닫기 등은 그대로 산다.

var heading := Vector2.ZERO
var speed := 0.0
var standing := false
var stood := 0.0  ## 선 지 (초)
var need := 1.0  ## 이번에 서 있을 초
var ripe := false  ## 이번 공격 앞에 서서 노려보기를 마쳤나 (공격하면 다시)
var turning := false
var stroll := false  ## 중장의 걸음 (walk_mult)
var stopped := INF  ## 돌진이 멎은 지 (초)
var _waited := 0.0  ## 칠 때가 됐는데 서느라 미룬 초
var _at := -INF  ## 마지막으로 이 걸음이 돈 시각
var _crowded := 0.0  ## 영웅이 붙어 있는데 걸어 나가던 초


## 이 적의 값: 중장은 EnemyData.stance, 졸병 기마는 GallopRun의 것. 기마가 아니면 null.
static func data_of(e: Enemy) -> GallopData:
	if e == null or e.data == null:
		return null
	return e.data.stance if e.data.stance else GallopRun.data_of(e)


static func of(e: Enemy) -> RiderStance:
	var s: RiderStance = e.get_meta(META) if e.has_meta(META) else null
	if s == null:
		s = RiderStance.new()
		e.set_meta(META, s)
	return s


## 영웅 둘레 거리: 기마는 멀찍이 선다. 아니면 base.
static func ring(e: Enemy, base: float) -> float:
	return e.data.stance.stand_px if e.data and e.data.stance else base


## 서느라 공격을 아직 시작하지 않는가 (EnemyAttackPhase.may_start). 걸음이 다른 데로 넘어가 있으면 (대형 등) 붙잡지 않는다.
static func waits(a: EnemyAttack) -> bool:
	return a.has_meta(WAIT) and absf(EnemyAttack.now_sec() - float(a.get_meta(WAIT))) < 0.2


## 아직 치러 들어가지 않나 (CommanderEngage): 서서 노려본 뒤에 들어간다. 돌진은 닿으면 선 자리에서 한다 (대장전의 먼 자리에서는 들어간다).
static func holds_back(e: Enemy) -> bool:
	if e.data == null or e.data.stance == null:
		return false
	var s := of(e)
	if not s.ripe:  # 대장전에서 영웅이 계속 움직이면 서지 못한다: gate와 같은 끝 (wait_max)까지만
		return s._waited < e.data.stance.wait_max
	return e.attack.data.kind == EnemyAttackData.Kind.CHARGE and e.global_position.distance_to(e.target.global_position) <= e.attack.data.trigger_range and in_view(e)  # 화면 끝 밖에서는 못 친다 (PocketGuard.shot_ok): 들어온다


## 중장의 걸음 맨 끝 (CommanderMoves.tick): v = 하던 대로 정한 걸음. 기마가 아니면 그대로.
static func walk(e: Enemy, v: Vector2, p: Player) -> Vector2:
	var d := e.data.stance if e.data else null
	if d == null:
		return v
	var s := of(e)
	var dash := BossChaseDash.velocity_of(e) != Vector2.INF
	if dash or (v != Vector2.ZERO and BossEscortWalk.velocity_of(e) != Vector2.INF):  # 따라붙는 내닫기 (제 예고가 있다) · 호위로 대장 곁 제 자리까지 걷기
		s.heading = v.normalized() if v != Vector2.ZERO else s.heading
		s.leave()
		s._at = EnemyAttack.now_sec()
		return v
	s.stroll = true
	return s.go(e, v, p, d, CommanderMovesActs.own_speed(e), CommanderFormation.parting(e).length() > d.part_from)


## 한 틱의 걸음 + 돌진 차례 (READY일 때). urged = 서 있던 자리를 바로 비켜야 한다 (다른 큰 몸과 겹침).
func go(e: Enemy, v: Vector2, p: Node2D, d: GallopData, own: float, urged: bool) -> Vector2:
	var dt := e.get_physics_process_delta_time()
	var to := (p.global_position - e.global_position).normalized()
	if urged:
		pass  # 그림이 겹쳤다: 무엇보다 먼저 비켜 선다
	elif e.attack.is_chaining():  # 이어지는 공격: 걸어 물러나지 않고 그 자리에서 돌아선다
		v = Vector2.ZERO
	elif e.data.stance and not ranked() and settled(e, p, d):
		v = Vector2.ZERO
	_at = EnemyAttack.now_sec()
	if e.global_position.distance_to(p.global_position) > d.crowd_px or (standing and not ripe and _crowded <= 0.0):
		_crowded = 0.0
	else:
		_crowded += dt
		if _crowded >= d.crowd_sec and not urged:  # 영웅이 붙어 떨어지지 않거나 벽에 몰렸다: 등을 보이고 걷지 않고 그 자리에서 맞선다
			v = Vector2.ZERO
	var dice := e._seed_id() + e.attack.windup_serial * 7
	var out := in_ranks(v, to, dt, d, own, dice) if e.data.stance and ranked() else step(v, to, dt, d, own, urged, dice)
	if e.has_meta(MidAnswers.BEFORE):  # 끌어온 영웅을 바로 치는 답 등: 곧 지나갈 틈이라 기다리지 않는다
		e.attack.remove_meta(WAIT)
	else:
		gate(e.attack, to, dt, d, urged)
	return out


## 대장전인가: 자리와 길(BossRanks)이 그림이 안 겹치게 짜여 있어 걸음을 무겁게 거르지 않는다.
static func ranked() -> bool:
	return BossRanks.on(CommanderFormation.members)


## 순수: 대장전의 걸음. 정해진 걸음 그대로 가고, 설 때만 서서 노려본다 (돌아서는 걸음은 반의반만 움직인다).
func in_ranks(v: Vector2, to: Vector2, dt: float, d: GallopData, own: float, dice: int) -> Vector2:
	if heading == Vector2.ZERO:
		heading = to
	if v.length() >= own * 0.2:
		leave()
		_steer(v.normalized(), dt, d.step_turn_deg * 1.5)
		speed = v.length()
		return v
	if not standing:
		standing = true
		need = lerpf(d.stand_sec.x, d.stand_sec.y, FightSense.roll(dice, 37))
	var out := turn(to, dt, d) * 0.25
	stood += 0.0 if turning else dt
	ripe = ripe or stood >= need
	return out


## 여기서 서도 되나: 치러 들어가는 길이 아니고, 서는 거리 안이고, 곁에 다른 큰 몸이 없다. 남의 돌진 앞에서는 비킨다.
func settled(e: Enemy, p: Node2D, d: GallopData) -> bool:
	var dist := e.global_position.distance_to(p.global_position)
	var near := d.crowd_px if standing else room(e, d)  # 한번 서면 (돌아서며 조금 다가왔어도) 영웅이 붙기 전까지 그 자리
	if CommanderEngage.going_in(e) or not in_view(e) or dist > d.stand_px + d.settle_px or dist < near or CommanderFormation.rush_orbit(e) != Vector2.ZERO:
		return false
	for o in CommanderFormation.bodies:
		if o != e and is_instance_valid(o) and o.global_position.distance_to(e.global_position) < d.clear_px:
			return false
	return true


## 걸어 나갈 때 적어도 이만큼은 벌린다: 돌진은 달릴 길이 있게, 칼은 서 있다가 그 자리에서 칠 수 있게.
static func room(e: Enemy, d: GallopData) -> float:
	return d.near_px if e.attack.data.kind == EnemyAttackData.Kind.CHARGE else minf(e.attack.data.trigger_range * d.near_melee, d.near_px)


## 돌진을 시작할 수 있는 만큼 화면 안인가 (PocketGuard.shot_ok의 문턱보다 몸 하나쯤 안쪽: 문턱에 서서 못 치는 일이 없게).
static func in_view(e: Enemy) -> bool:
	var sp := e.get_parent() as EnemySpawner
	return sp == null or sp.pockets == null or sp.pockets.on_view(e.global_position, Enemy.ai_data().rush_screen_inset + 24.0)


## 순수: 이번 틱의 속도. to = 영웅 쪽, own = 제 걷는 빠르기, dice = 서 있을 초를 정하는 씨앗.
func step(v: Vector2, to: Vector2, dt: float, d: GallopData, own: float, urged: bool, dice: int) -> Vector2:
	if heading == Vector2.ZERO:
		heading = to
	if stopped < d.brace_sec:  # 멎은 자리에서 버티는 중 (경직이 짧은 졸병 기마)
		stopped += dt
		speed = 0.0
		return Vector2.ZERO
	var k := v.length() / maxf(own, 1.0)
	if standing:
		stood += 0.0 if turning else dt  # 돌아서는 걸음은 서서 노려본 것으로 치지 않는다
		ripe = ripe or stood >= need
		if (k < d.go_from or stood < need) and not (urged and k > 0.05):
			return turn(to, dt, d)
		leave()
	elif k < d.stop_below and not (urged and k > 0.05):
		standing = true
		stood = 0.0
		need = lerpf(d.stand_sec.x, d.stand_sec.y, FightSense.roll(dice, 37))
		return turn(to, dt, d)
	var way := v.normalized()
	_steer(way, dt, d.walk_turn_deg)
	speed = move_toward(speed, v.length() * (d.walk_mult if stroll else 1.0) * maxf(heading.dot(way), d.step_speed / maxf(own, 1.0)), d.walk_accel * dt)
	return heading * speed


## 서 있기: 볼 쪽이 turn_from도 넘게 어긋나면 작은 걸음으로 돌아선다.
func turn(to: Vector2, dt: float, d: GallopData) -> Vector2:
	var off := absf(rad_to_deg(heading.angle_to(to)))
	turning = off > (d.turn_to if turning else d.turn_from)
	if not turning:
		speed = 0.0
		return Vector2.ZERO
	_steer(to, dt, d.step_turn_deg)
	speed = d.step_speed
	return heading * speed


func _steer(to: Vector2, dt: float, deg: float) -> void:
	var lim := deg_to_rad(deg) * dt
	heading = heading.rotated(clampf(heading.angle_to(to), -lim, lim)).normalized()


func leave() -> void:
	standing = false
	turning = false
	stood = 0.0


## over = 다른 큰 몸과 그림이 겹침: 벌어진 뒤에 예고한다. 첫 공격은 서서 노려본 뒤, 돌진은 줄까지 맞을 때 (이어지는 공격은 돌아서기만 하면). wait_max초를 넘겨 미루지는 않는다.
func gate(a: EnemyAttack, to: Vector2, dt: float, d: GallopData, over: bool = false) -> void:
	a.remove_meta(WAIT)
	if a.state != EnemyAttack.State.READY:
		return
	var rush := a.data.kind == EnemyAttackData.Kind.CHARGE
	var lined := absf(rad_to_deg(heading.angle_to(to))) <= d.align_deg
	if not over and (lined or not rush) and (a.is_chaining() or ripe):
		_waited = 0.0
		return
	_waited += dt if a._cooldown <= 0.0 else 0.0
	if _waited < d.wait_max:
		a.set_meta(WAIT, EnemyAttack.now_sec())


## 공격 중의 몸 (EnemySteer.busy). 기마의 돌진이 아니면 INF.
static func busy_velocity(e: Enemy) -> Vector2:
	var d := data_of(e)
	var a := e.attack
	if d == null or a == null:
		return Vector2.INF
	var s := of(e)
	s.leave()
	s._at = EnemyAttack.now_sec()
	if a.state != EnemyAttack.State.RECOVER or e.is_charging():
		s.speed = 0.0
	s._waited = 0.0
	s._crowded = 0.0
	s.ripe = false
	a.remove_meta(WAIT)
	if a.data.kind != EnemyAttackData.Kind.CHARGE or a.state == EnemyAttack.State.WINDUP or e.is_charging() or e.charge_run != null:
		s.heading = a.aim_dir
		s.stopped = 0.0 if a.data.kind == EnemyAttackData.Kind.CHARGE and a.state == EnemyAttack.State.RECOVER else INF
		return Vector2.INF if a.data.kind != EnemyAttackData.Kind.CHARGE or a.walkup_px != 0.0 else Vector2.ZERO
	var dt := e.get_physics_process_delta_time()
	s.stopped += dt
	if s.stopped < d.brace_sec:
		return Vector2.ZERO
	var to := EnemySteer.dir_to_target(e)
	var apart := CommanderFormation.settle(e) if e.data.stance else Vector2.ZERO
	if apart != Vector2.ZERO:  # 다른 큰 몸과 그림이 겹친 채 멎었다: 돌아서기보다 먼저 걸어서 벌어진다
		s._steer(apart.normalized(), dt, d.step_turn_deg * 1.5)
		s.speed = apart.length()
		return apart
	if e.data.stance and ranked():
		return s.turn(to, dt, d) * 0.25
	if e.data.stance and s.heading.dot(to) < 0.0 and e.target and e.global_position.distance_to(e.target.global_position) < d.near_px and in_view(e):
		s.speed = move_toward(s.speed, CommanderMovesActs.own_speed(e) * d.walk_mult, d.walk_accel * dt)  # 영웅을 지나쳤다: 돌아섰다 다시 등지지 않고 가던 쪽으로 걸어 나간 뒤 한 번에 돌아선다
		return s.heading * s.speed
	return s.turn(to, dt, d)


## 몸이 볼 쪽. 이 걸음이 안 도는 동안(영웅이 쓰러짐·필살 앞 고요 등)은 ZERO: 옆으로 미끄러져 보이지 않게. busy = 공격 중 (예고·돌진은 겨눈 쪽). 기마가 아니면 ZERO.
static func face(e: Enemy, busy: bool) -> Vector2:
	if data_of(e) == null or not e.has_meta(META) or absf(EnemyAttack.now_sec() - of(e)._at) > 0.2 or BossDragRun.riding(e) or (busy and e.attack.state != EnemyAttack.State.RECOVER):
		return Vector2.ZERO
	return of(e).heading


## 순수: 돌진 길에서 간 몫 (0~1). ease 0 = 고르게, 1에 가까울수록 처음이 빠르고 끝이 느리다.
static func share(u: float, ease: float) -> float:
	return u * (1.0 + ease) - ease * u * u
