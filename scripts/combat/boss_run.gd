class_name BossRun
extends ChargeRun
## 대장의 돌진과 달려가는 물결 (38, 사용자 12-28 '왜 맞는지 모르게'): 예고 끝에 띠 전체를 한꺼번에 치던 것을, 몸(물마루)이 영웅에 닿을 때 친다.
## 예고가 끝나는 순간 예전 규칙으로 맞았을 영웅이고, 그림이 LATE초 넘게 늦게 닿을 때만 이 길이다. 그 밖은 예전 길 그대로 — 안 맞던 때는 지금도
## 안 맞고, 맞는 때는 늦어지기만 한다. 예고 길이·띠·폭·피해·몸의 움직임은 그대로. 양옆 띠(BossMark)는 예전처럼 예고 끝부터 센다.
##   EnemyAttackPhase.land → waits → LAUNCHED → EnemyActions → start, 그 뒤는 ChargeRun의 틱.

const LATE := 0.08

## 떠나는 그림을 그리는 동안만 참: 필살의 당김·흔들림(PilsalCam)은 맞을 때로 미룬다.
static var leaving := false
static var _held := []
static var _wave := false  # 물결은 미루지 않는다
## 결과를 맺는 동안만 참: 떠날 때 이미 깐 바닥을 또 깔지 않는다 (BossDebuff.on_result).
static var laid := false

## 몸이 떠난 자리 → 멈추는 자리 (돌진, 물결은 몸이 안 간다).
var start_at := Vector2.ZERO
var sweep: BossDebuffData  # 달려가는 물결이면 그 바닥
var deck: SlipField
var blast := []  # 미뤄 둔 맞닿음 그림 [그리기, 자리]
var must := false  # 답 못 한 필살의 반드시 맞는 타


## 달려가며 덮는 물결인가 (구루시마 '갑판 덮는 파도', WetDeck).
static func sweeps(d: EnemyAttackData) -> bool:
	return d.kind == EnemyAttackData.Kind.THRUST and d.debuff != null and d.debuff.kind == BossDebuffData.Kind.WET \
		and d.debuff.spread_width > 0.0 and not d.debuff.round_floor


## 순수: 빠르게 떠나 느려지는 몸(Enemy._charge_to: QUAD·EASE_OUT)이 far px를 secs초에 갈 때 gap px를 가는 초. 못 가면 INF.
static func reach_time(gap: float, far: float, secs: float) -> float:
	if gap <= 0.0:
		return 0.0
	return secs * (1.0 - sqrt(1.0 - gap / far)) if gap <= far else INF


## 순수: 물마루가 띠를 따라 at, 가운데에서 옆으로 side인 곳에 닿는 초 (wet_deck.gdshader의 앞머리와 같은 셈, 잡음 뺌).
static func sweep_time(at: float, side: float, long: float, half: float, secs: float) -> float:
	var y := minf(absf(side) / maxf(half, 1.0), 1.0)
	return secs * clampf((at + y * y * 130.0) / (long + 260.0), 0.0, 1.0)


## 이번 타는 그림이 닿을 때까지 기다리나 (EnemyAttackPhase.land). 적은 제 틱에서 HitLog에 넣어 둔 그 적.
static func waits(a: EnemyAttack, p: Player) -> bool:
	var d := a.data
	if d.follow_if_hit or not (d.kind == EnemyAttackData.Kind.CHARGE or sweeps(d)):
		return false
	var e := HitLog.fresh() as Enemy
	if e == null or e.attack != a or e.data == null or not e.data.is_boss or ChargeRun.deferred(a) or p == null or p.is_dead():
		return false
	return _would_hit(e, a, p) and late(e, a, p) > LATE


## 예고 끝에 맞았을 영웅인가 (EnemyAttackHit.strike의 규칙, 아무것도 바꾸지 않고 묻기만).
static func _would_hit(e: Enemy, a: EnemyAttack, p: Player) -> bool:
	if a.has_meta(BossPilsalAnswer.ATTACK_MUST):
		if PilsalShape.made(PilsalRange.kind_of(e)):  # 제 치는 그림이 따로 있는 필살은 그 그림의 때에
			return false
		return e.has_meta(BossPilsalAnswer.SURE) or not PilsalRange.active(e) or PilsalRange.inside(PilsalRange.kind_of(e),
			e.get_meta(PilsalRange.CENTER), e.get_meta(PilsalRange.DIR), PilsalRange.exit_of(e), p.global_position, PilsalRange.size_of(e))
	if a._evaded or not a.contains(p.global_position):
		return false
	p.bite.dash_out()  # 먼저 누른 내닫기는 예전처럼 예고 끝에 나간다
	return not p.is_dashing() and not p.is_invulnerable()


## 예고가 끝난 뒤 그림이 영웅에 닿기까지 초 (끝까지 못 닿으면 다 달린 때).
static func late(e: Enemy, a: EnemyAttack, p: Player) -> float:
	var d := a.data
	var off := p.global_position - a.aim_origin
	if sweeps(d):
		return sweep_time(off.dot(a.aim_dir) - p.body_radius, off.dot(a.aim_dir.orthogonal()), d.length, d.width * 0.5, d.debuff.sweep_time)
	var end := _end(e, a, 0.0)
	var gap := (p.global_position - e.global_position).dot(a.aim_dir) - e.body_radius * e.size_mult - p.body_radius
	return minf(reach_time(gap, maxf((end - e.global_position).dot(a.aim_dir), 1.0), d.charge_time), d.charge_time)


## 몸이 서는 자리: 띠 끝 + 미끄러짐 (빗나가면 over만큼 더), 벽이면 그 앞.
static func _end(e: Enemy, a: EnemyAttack, over: float) -> Vector2:
	var end := a.charge_end() + a.aim_dir * (a.data.slide_px + over)
	return EnemyActions.charge_stop(e, end) if e.data and e.data.boss_feel else end


## 예고가 끝났다 (LAUNCHED): 예전에 치는 순간 하던 일 가운데 결과와 상관없는 것 — 소리·그림·몸의 움직임·양옆 띠·젖는 바닥.
static func start(e: Enemy) -> void:
	var a := e.attack
	var r := BossRun.new()
	r.d = a.data
	r.start_at = e.global_position
	r.must = a.has_meta(BossPilsalAnswer.ATTACK_MUST)
	TellSound.strike(e, r.d)
	leaving = true
	_held = []
	_wave = sweeps(r.d)
	var was := StrikeLift.before(e)
	EnemyAttackFx.strike(e)
	r.blast = _held
	_held = []
	leaving = false
	TroopHitFx.strike(e)
	r.art = StrikeLift.after(e, was)
	e.charge_run = r
	if sweeps(r.d):
		r.rooted = true
		r.sweep = r.d.debuff
		r.time = r.sweep.sweep_time
		BossCommit.lunge(e)
		BossDebuff.on_result(e, false)
		r.deck = MetaRef.live(e, BossDebuff.FIELD) as SlipField
	else:
		r.time = maxf(r.d.charge_time, 0.01)
		r.base = _end(e, a, 0.0)
		r.stop = _end(e, a, r.d.miss_overshoot)
		MountStride.note_charge(e, r.base, r.time)
		e._charge_to(r.base, r.time)
		BossBinds.raise_walls(e, r.d)
	var p := MetaRef.valid(e.target) as Player
	if r.must and p:  # 예전에는 이 타의 맞은 뒤 무적이 막던 화살·졸병·옆 띠가 기다리는 사이 한 대 더 얹지 않게 (이 타는 무적을 보지 않는다). 달아나면 늦게 닿으니 다 달릴 때까지
		p.grant_invulnerability(r.time + 0.05)
	if BossMark.marks_for(e):
		BossMark.fire(e)


## 기절해도 이미 떠난 몸·물결의 시계는 간다 (그림보다 늦게 맞지 않게).
func halted(e: Enemy) -> void:
	tick(e, e.get_physics_process_delta_time())


## 맞닿음 그림을 그린다 (EnemyAttackFx.draw). 떠나는 대장이면 미뤄 두었다가 닿거나 설 때 몸 앞에서 — 띠 끝에서 몸보다 먼저 터지던 것.
static func or_later(paint: Callable, plan: Dictionary) -> void:
	if leaving and not _wave and plan.has("pos"):
		_held = [paint, plan]
	else:
		paint.call()


## 기록은 셈이 끝나면 놓이므로(RefCounted) 트윈이 r을 쥐고 있게 넘긴다.
static func _blast(r: BossRun, e: Enemy, aim: Vector2) -> void:
	if r.blast.is_empty() or e.health.is_dead() or e.attack == null:
		return
	(r.blast[1] as Dictionary)["pos"] = e.global_position + aim * e.body_radius * e.size_mult
	(r.blast[0] as Callable).call()
	r.blast = []


## 이번 틱에 닿았나. NONE = 아직 오는 중.
func _meet(e: Enemy, a: EnemyAttack, p: Player) -> EnemyAttack.Result:
	if is_instance_valid(deck):  # 그림과 같은 시계
		elapsed = maxf(elapsed, deck._t)
	var over := elapsed >= time
	if p == null or p.is_dead():
		return EnemyAttack.Result.MISSED if over else EnemyAttack.Result.NONE
	if not must:
		EnemyAttackHit.check_escape(a, p)
		if a._evaded:
			return EnemyAttack.Result.EVADED
	var off := p.global_position - a.aim_origin
	var at := off.dot(a.aim_dir)
	var front := _front(e, a, off.dot(a.aim_dir.orthogonal()))
	var reach := p.body_radius + (0.0 if sweep else e.body_radius * e.size_mult)
	var inside := must or a.contains(p.global_position)
	if inside and at <= front + reach and (must or at >= _rear):
		return a.strike(p)
	_rear = front - reach
	if not over:
		return EnemyAttack.Result.NONE
	if must or not inside or at > front + reach:  # 벽·장애물에 막혀 몸이 못 간 앞쪽도 붉은 띠다: 길 그림이 다 뻗는 때(몸이 선 때)에 예전처럼 맞는다
		return a.strike(p)
	return EnemyAttack.Result.MISSED


## 지금 몸 가운데(물결은 물마루)의 띠 위 자리 px.
func _front(_e: Enemy, a: EnemyAttack, side: float) -> float:
	var u := clampf(elapsed / time, 0.0, 1.0)
	if sweep:
		var y := minf(absf(side) / maxf(d.width * 0.5, 1.0), 1.0)
		return (d.length + 260.0) * u - y * y * 130.0
	return (start_at.lerp(base, 1.0 - (1.0 - u) * (1.0 - u)) - a.aim_origin).dot(a.aim_dir)


## 결과가 정해졌다: 빗나갔으면 예전처럼 더 미끄러진다. 나머지는 예전에 치는 순간 하던 일 (EnemyActions.settle).
func _finish(e: Enemy, r: EnemyAttack.Result) -> void:
	var a := e.attack
	e.charge_run = null
	var hit := r == EnemyAttack.Result.HIT
	EnemyAttackPhase.settle_run(a, r)
	if sweep == null:
		var want := a.charge_end() + a.aim_dir * (d.slide_px + (0.0 if hit else d.miss_overshoot))
		a.last_charge_clipped = (base if hit else stop).distance_to(want) > 1.0
		if not hit:
			if e._charge_tw != null:
				e._charge_to(stop if d.miss_overshoot > 0.0 else base, maxf(time - elapsed, 0.12 if d.miss_overshoot > 0.0 else 0.01))
				e._charge_tw.tween_callback(BossRun._blast.bind(self, e, a.aim_dir))
			MidCues.on_charge_missed(e)
		else:
			var was := StrikeLift.before(e)
			_blast(self, e, a.aim_dir)
			StrikeLift.up([art, StrikeLift.after(e, was)])
	elif hit:
		StrikeLift.up([art])
	PilsalCam.boss_strike(e, d)
	laid = sweep != null
	EnemyActions.settle(e, r)
	laid = false
