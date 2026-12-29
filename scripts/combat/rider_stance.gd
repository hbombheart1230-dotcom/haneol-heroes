class_name RiderStance
extends RefCounted
## 기마의 짜임 (37, 사용자 12-29 "아직도 묵직함이 떨어져 덜 움직이다가 확 뛰게"): 선다 → 모은다 → 터진다 → 멎는다. 값은 GallopData.
##   선다: 영웅에서 stand_px쯤에 멈춰 노려본다. 볼 쪽이 많이 어긋나면 제자리에서 휙 돌지 않고 두세 걸음으로 돌아선다.
##   모은다: 돌진 예고 동안은 한 발도 나가지 않는다 (몸짓은 RiderPose). 터진다: 처음이 가장 빠르게 (ChargeRun, burst_mult·share).
##   멎는다: 발굽으로 미끄러진 뒤 brace_sec 버티고, 돌아서서 걸어 제자리로.
## 어디로 갈지는 하던 대로 정한다 (붙기 차례·대형·대장전 자리·벌어지기): 여기는 그 걸음을 무겁게 거를 뿐이다. 졸병 기마는 GallopRun이 부른다.

const META := &"rider_stance"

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


## 아직 치러 들어가지 않나 (CommanderEngage): 돌진은 선 자리에서 하고, 칼은 서서 노려본 뒤에 들어간다.
static func holds_back(e: Enemy) -> bool:
	if e.data == null or e.data.stance == null:
		return false
	var s := of(e)
	return e.attack.data.kind == EnemyAttackData.Kind.CHARGE or not s.ripe


## 중장의 걸음 맨 끝 (CommanderMoves.tick): v = 하던 대로 정한 걸음. 기마가 아니면 그대로.
static func walk(e: Enemy, v: Vector2, p: Player) -> Vector2:
	var d := e.data.stance if e.data else null
	if d == null:
		return v
	var s := of(e)
	if BossChaseDash.velocity_of(e) != Vector2.INF:  # 따라붙는 내닫기 (제 예고가 있다)
		s.heading = v.normalized() if v != Vector2.ZERO else s.heading
		s.leave()
		return v
	s.stroll = true
	return s.go(e, v, p, d, CommanderMovesActs.own_speed(e), CommanderFormation.parting(e).length() > d.part_from)


## 한 틱의 걸음 + 돌진 차례 (READY일 때). urged = 서 있던 자리를 바로 비켜야 한다 (다른 큰 몸과 겹침).
func go(e: Enemy, v: Vector2, p: Node2D, d: GallopData, own: float, urged: bool) -> Vector2:
	var dt := e.get_physics_process_delta_time()
	var to := (p.global_position - e.global_position).normalized()
	if e.attack.is_chaining():  # 이어지는 공격: 걸어 물러나지 않고 그 자리에서 돌아선다
		v = Vector2.ZERO
	elif e.data.stance and settled(e, p, d):
		v = Vector2.ZERO
	var out := step(v, to, dt, d, own, urged, e._seed_id() + e.attack.windup_serial * 7)
	gate(e.attack, to, dt, d)
	return out


## 여기서 서도 되나: 치러 들어가는 길이 아니고, 서는 거리 안이고, 곁에 다른 큰 몸이 없다. 대장전은 제 자리(BossRanks)까지, 남의 돌진 앞에서는 비킨다.
func settled(e: Enemy, p: Node2D, d: GallopData) -> bool:
	if CommanderEngage.going_in(e) or absf(e.global_position.distance_to(p.global_position) - d.stand_px) > d.settle_px or BossRanks.on(CommanderFormation.members) \
			or CommanderFormation.rush_orbit(e) != Vector2.ZERO or FightSense.on_screen(e.get_parent() as EnemySpawner, e.global_position) == 0:
		return false
	for o in CommanderFormation.bodies:
		if o != e and is_instance_valid(o) and o.global_position.distance_to(e.global_position) < d.clear_px:
			return false
	return true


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
		if k < d.go_from or (stood < need and not urged):
			return turn(to, dt, d)
		leave()
	elif k < d.stop_below:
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


## 첫 공격은 서서 노려본 뒤, 돌진은 줄까지 맞을 때 (이어지는 공격은 돌아서기만 하면). wait_max초를 넘겨 미루지는 않는다.
func gate(a: EnemyAttack, to: Vector2, dt: float, d: GallopData) -> void:
	if a.state != EnemyAttack.State.READY:
		return
	var rush := a.data.kind == EnemyAttackData.Kind.CHARGE
	var lined := absf(rad_to_deg(heading.angle_to(to))) <= d.align_deg
	if (lined or not rush) and (a.is_chaining() or (ripe and (standing or not rush))):
		_waited = 0.0
		return
	_waited += dt if a._cooldown <= 0.0 else 0.0
	if _waited < d.wait_max:
		a.hold(dt * 1.5)


## 공격 중의 몸 (EnemySteer.busy). 기마의 돌진이 아니면 INF.
static func busy_velocity(e: Enemy) -> Vector2:
	var d := data_of(e)
	var a := e.attack
	if d == null or a == null:
		return Vector2.INF
	var s := of(e)
	s.leave()
	s.speed = 0.0
	s._waited = 0.0
	s.ripe = false
	if a.data.kind != EnemyAttackData.Kind.CHARGE or a.state == EnemyAttack.State.WINDUP or e.is_charging() or e.charge_run != null:
		s.heading = a.aim_dir
		s.stopped = 0.0 if a.data.kind == EnemyAttackData.Kind.CHARGE and a.state == EnemyAttack.State.RECOVER else INF
		return Vector2.INF if a.data.kind != EnemyAttackData.Kind.CHARGE or a.walkup_px != 0.0 else Vector2.ZERO
	var dt := e.get_physics_process_delta_time()
	s.stopped += dt
	return s.turn(EnemySteer.dir_to_target(e), dt, d) if s.stopped >= d.brace_sec else Vector2.ZERO


## 몸이 볼 쪽. busy = 공격 중 (예고·돌진은 겨눈 쪽). 기마가 아니면 ZERO.
static func face(e: Enemy, busy: bool) -> Vector2:
	if data_of(e) == null or not e.has_meta(META) or (busy and e.attack.state != EnemyAttack.State.RECOVER):
		return Vector2.ZERO
	return of(e).heading


## 순수: 돌진 길에서 간 몫 (0~1). ease 0 = 고르게, 1에 가까울수록 처음이 빠르고 끝이 느리다.
static func share(u: float, ease: float) -> float:
	return u * (1.0 + ease) - ease * u * u
