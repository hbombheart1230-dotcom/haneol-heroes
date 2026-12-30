class_name ChargeRun
extends RefCounted
## 졸병·정예·중장 돌진의 달리는 몸 (12-28 사용자 "잡몹들한테 왜 맞는지 모르게 맞는"): 예고가 끝나는 순간 띠 전체를 한꺼번에 치지 않고,
## 몸이 띠를 달려가 앞머리가 영웅에 닿는 때에 친다. 닿기 전에 띠 밖으로 나가거나 내닫는 중이면 피한 것 (EnemyAttackHit 규칙 그대로),
## 몸이 이미 지나간 자리는 안 맞고, 달리다 맞아 멈추면 (Enemy._stop_charge) 거기서 끝. 띠의 자리·폭·예고·피해는 그대로.
## 대장(is_boss)은 EnemySetup이 ON 표시를 달지 않는다 — 늦게 닿을 때만 제 길로 (BossRun).
##   EnemyAttackPhase.land → LAUNCHED → EnemyActions → launch, 그 뒤 Enemy._physics_process가 매 틱 tick, 끝나면 _finish.

const ON := &"charge_run"
## 끝에서 미끄러지는 시간 바닥 (초).
const SLIDE_MIN := 0.04

var d: EnemyAttackData
var from := Vector2.ZERO
var base := Vector2.ZERO  # 달리는 끝 (띠 끝, 벽이면 그 앞)
var stop := Vector2.ZERO  # 빗나갔을 때 미끄러짐까지의 끝 (벽이면 그 앞)
var open := Vector2.ZERO  # 막히지 않았을 때 달리는 끝
var time := 0.15
var ease := 0.0  # 처음이 빠르고 끝이 느린 정도 (기마, RiderStance.share). 0 = 고르게
var skid := 0.0  # 기마가 발굽으로 더 미끄러지는 px
var elapsed := 0.0
var rooted := false  # 몸이 달리지 않는 것 (BossRun의 물결)
var _rear := -INF  # 지난 틱 몸 뒤꿈치 (띠 위 거리): 그보다 뒤는 이미 지나간 자리
var _fresh := true
var burst := false  # 터짐을 이미 그렸나 (ChargeFx)
var flashed := false  # 병종 번쩍(TroopHitFx)도
var rang := false  # 땅이 울렸나 (SlamBeat)
var art := {}  # 떠날 때 그은 것 (StrikeLift: 맞으면 닿는 그림과 함께 막 위로)


static func deferred(a: EnemyAttack) -> bool:
	return a.data.kind == EnemyAttackData.Kind.CHARGE and a.has_meta(ON)


## 몸이 맞힐 수 있게 달리는 중 (띠를 남기는 동안). 죽거나 기절·띄워져 멈춘 몸은 아니다.
static func running(e: Enemy) -> bool:
	return e.charge_run != null and (e._charge_tw != null or e.charge_run.rooted) and e.attack.state == EnemyAttack.State.RECOVER \
		and not e.is_stunned() and not e.health.is_dead()


## 달리는 몸을 방금 내닫기로 피했다 (LandingRead: 예고 중에 피한 것과 같이 센다).
## from = 내닫기를 시작한 자리: 몸이 닿는 틀에 띠 안에서 내닫던 것도 (회피 신호는 그 틀에 난다, 달리는 중).
static func just_evaded(e: Enemy, from: Vector2) -> bool:
	var a := e.attack
	if a.state != EnemyAttack.State.RECOVER or not (deferred(a) or e.charge_run != null):
		return false
	if e.charge_run != null and (e._charge_tw != null or e.charge_run.rooted):  # 끝 틱에는 트윈이 먼저 끝나 있을 수 있다 (미끄러짐 없는 돌진·벽 앞): 그래도 아직 달리는 셈이다 (36)
		return a._evaded or a.contains(from)
	return e.is_charging() and a._evaded


## 예고가 끝났다: 소리·길 그림을 내고 몸이 달리기 시작한다 (아직 안 쳤다).
static func launch(e: Enemy) -> void:
	var a := e.attack
	var r := ChargeRun.new()
	r.d = a.data
	TellSound.strike(e, r.d)
	r.from = e.global_position
	r.base = a.charge_end()
	r.open = r.base
	var ride := RiderStance.data_of(e)
	r.skid = ride.skid_px if ride else 0.0
	var end := r.base + a.aim_dir * (r.d.miss_overshoot + r.d.slide_px + r.skid)
	r.stop = EnemyActions.charge_stop(e, end) if e.data and e.data.boss_feel else end
	if r.from.distance_to(r.stop) < r.from.distance_to(r.base):
		r.base = r.stop
	r.time = maxf(r.d.charge_time * (ride.burst_mult if ride else 1.0) * clampf(r.from.distance_to(r.base) / maxf(r.d.length, 1.0), 0.1, 1.0), 0.01)
	if ride:  # 끝의 빠르기가 미끄러짐으로 이어지게 (툭 끊기지 않게) — 남는 빠르기는 처음에 몰린다
		var slip := 2.0 * r.base.distance_to(r.stop) / minf(ride.skid_sec, maxf(r._rest() - r.time, SLIDE_MIN))
		r.ease = clampf(1.0 - slip * r.time / maxf(r.from.distance_to(r.base), 1.0), 0.0, 0.9)
	e.charge_run = r
	r._go(e, r.stop)
	ChargeFx.launch(e, r)  # 떠날 때는 길만 (36)
	BossBinds.raise_walls(e, r.d)


## 몸이 지금 있는 자리 (띠 위).
func body_at() -> Vector2:
	return from.lerp(base, RiderStance.share(clampf(elapsed / time, 0.0, 1.0), ease))


## 달린 뒤 다음 예고까지 (초, 달리는 때 포함).
func _rest() -> float:
	return d.recovery if d.miss_recovery <= 0.0 else minf(d.recovery, d.miss_recovery)


## 남은 띠를 달리고 (기마가 아니면 고르게), 끝에서 to까지 미끄러지며 선다.
func _go(e: Enemy, to: Vector2) -> void:
	e._stop_charge()
	var left := maxf(time - elapsed, 0.01)
	var speed := from.distance_to(base) / time
	MountStride.note_charge(e, base, time, speed)
	e._charge_tw = e.create_tween()
	if ease > 0.0:
		e._charge_tw.tween_method(func(u: float) -> void: e.global_position = from.lerp(base, RiderStance.share(u, ease)), clampf(elapsed / time, 0.0, 1.0), 1.0, left)
	else:
		e._charge_tw.tween_property(e, "global_position", base, left)
	var slide := base.distance_to(to)
	if slide > 1.0:
		var t := clampf(2.0 * slide / maxf(speed * (1.0 - ease), 1.0), SLIDE_MIN, maxf(_rest() - time, SLIDE_MIN))  # 다음 예고 전에 선다
		e._charge_tw.tween_property(e, "global_position", to, t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	e._charge_tw.tween_callback(ChargeFx.stood.bind(e, self))


## 멈춤(개별 히트스톱) 동안 몸도 선다.
func hold(e: Enemy) -> void:
	if e._charge_tw and e._charge_tw.is_valid():
		e._charge_tw.pause()


func tick(e: Enemy, delta: float) -> void:
	var a := e.attack
	if a == null or a.state != EnemyAttack.State.RECOVER:  # 기절 등으로 공격이 끊겼다
		e.charge_run = null
		return
	if a.data != d:  # 달리는 사이 공격이 바뀌었다: 다른 꼴로 치지 않는다
		e.charge_run = null
		return
	if e._charge_tw == null and not rooted:  # 맞아서 멈춘 몸: 못 닿았다
		_finish(e, EnemyAttack.Result.MISSED)
		return
	if e._charge_tw and e._charge_tw.is_valid() and not e._charge_tw.is_running():
		e._charge_tw.play()
	elapsed += 0.0 if _fresh else delta
	_fresh = false
	a._timer = maxf(a._timer, delta + 0.02)  # 닿기 전에 회복이 끝나 다음 공격으로 넘어가지 않게
	var p := MetaRef.valid(e.target) as Player
	HitLog.cur = e  # 맞은 기록: 친 적
	var r := _meet(e, a, p)
	HitLog.cur = null
	if r != EnemyAttack.Result.NONE:
		_finish(e, r)


## 기절·넘어짐·띄워짐으로 못 움직이는 틱 (Enemy가 tick 대신): 끊긴 달리기는 풀릴 때까지 미루지 않고 바로 빗나감으로 맺는다 (36).
func halted(e: Enemy) -> void:
	if (e._charge_tw == null and not rooted) or e.attack == null or e.attack.state != EnemyAttack.State.RECOVER or e.attack.data != d:
		tick(e, 0.0)


## 이번 틱에 닿았나. NONE = 아직 달리는 중.
func _meet(e: Enemy, a: EnemyAttack, p: Player) -> EnemyAttack.Result:
	var over := elapsed >= time
	if p == null or p.is_dead():
		return EnemyAttack.Result.MISSED if over else EnemyAttack.Result.NONE
	EnemyAttackHit.check_escape(a, p)
	if a._evaded:
		return EnemyAttack.Result.EVADED
	var body := (body_at() - a.aim_origin).dot(a.aim_dir)
	var reach := e.body_radius * e.size_mult + p.body_radius
	var at := (p.global_position - a.aim_origin).dot(a.aim_dir)
	var inside := a.contains(p.global_position)
	if inside and at <= body + reach and at >= _rear:
		return a.strike(p)
	_rear = body - reach
	if not over:
		return EnemyAttack.Result.NONE
	return EnemyAttack.Result.MISSED if inside else a.strike(p)


func _finish(e: Enemy, r: EnemyAttack.Result) -> void:
	e.charge_run = null
	var way := e.attack.aim_dir
	var want := open + way * (d.slide_px + skid + (0.0 if r == EnemyAttack.Result.HIT else d.miss_overshoot))
	e.attack.last_charge_clipped = (want - stop).dot(way) > 1.0  # 벽에 막혔으면 이어 달리는 돌진은 꺾인다
	EnemyAttackPhase.settle_run(e.attack, r)
	if r == EnemyAttack.Result.HIT and d.miss_overshoot > 0.0 and e._charge_tw and e._charge_tw.is_valid():  # 맞았으면 덜 미끄러진다 (예전과 같은 끝)
		_go(e, base + (stop - base).limit_length(d.slide_px + skid))
	if r == EnemyAttack.Result.HIT:
		ChargeFx.hit(e, self)  # 터짐·땅 울림. 빗나갔으면 섰을 때 (ChargeFx.stood)
	if r != EnemyAttack.Result.HIT:
		MidCues.on_charge_missed(e)
	EnemyActions.settle(e, r)
