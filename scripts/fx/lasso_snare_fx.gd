class_name LassoSnareFx
extends Node2D
## 갈로한 올가미 낚기 (30, LassoSnareData): 주인공은 풀려 있던 고리가 조여지는 한 틀이다.
## 예고 = 머리 위에서 돌며 커지고 빨라짐 → 치기 직전 풀려 날아가 → 치는 순간 고리가 맞는 원에 누웠다 확 조임 → 걸리면 팽팽한 줄이 떨고 땅에 끌린 자국, 빗나가면 빈 고리가 되감긴다.
## 그리기는 LassoSnarePaint. 줄 물리 DragRope · 삼줄 셰이더 RopeStrand · 뼈 자리 LassoLegs를 그대로 쓴다 (새 그림·셰이더 없음). 거는 곳 = BossElementSet.snares. 그리기 둘 (몸 뒤 바닥 층, 몸 위).
## 판정·묶기는 읽기만 한다 (EnemyAttack·CcGuard).

const META := &"lasso_snare"
const JOINTS := 13
const STEP := 1.0 / 60.0

enum Phase { SPIN, FLY, CINCH, HOLD, REEL, DROP }

var data: LassoSnareData
var phase := Phase.SPIN
var rope: DragRope
var loop := Vector2.ONE  # 지금 고리의 반지름
var tip := Vector2.ZERO  # 고리 가운데
var _boss: WeakRef
var _hero: WeakRef
var _legs: LassoLegs
var _serial := 0
var _t := 0.0
var _debt := 0.0
var _ang := 0.0
var turn := 0.0
var _from := Vector2.ZERO  # 손
var _foot := Vector2.ZERO
var _aim := Vector2.ZERO  # 던지기 시작한 고리 자리와 크기
var _aim_loop := Vector2.ONE
var land := Vector2.ZERO  # 맞는 원의 가운데
var caught := false  # 이번에 정말 묶었다
var stood := Vector2.ZERO  # 묶인 순간 영웅의 발 (원의 가운데가 아닐 수 있다)
var floor_y := 0.0  # 고리 밑 땅의 높이 (그림자)
var radius := 100.0
var line := false  # 곧은 띠로 던진다 (광폭 "올가미 던지기" 33, 소다 39): 고리는 띠 위에만 눕는다
var drag := false  # 그 가운데 묶지 않고 끌기만 하는 것 (PULL)
var rough := 0.5  # 고리 꼴의 세기 (돌 땐 반, 누우면 온전히, 조이면 0)
var kin := 0.0  # 던질 때마다 다른 꼴
var mark_knot := 0.0  # 누웠을 때의 매듭 쪽 (자국의 꼴)
var _flown := 0.0  # 날아간 몫
var _hold_max := 1.0  # 묶는 시간 + 조금: 영웅의 시계가 멈춰 있어도 줄이 끝없이 남지 않게
var _low := false  # 날아가던 고리가 땅에 가까워졌다
var _ground: Node2D
var puffs: Array[Dictionary] = []


## 예고 시작 (BossElementFx.windup).
static func stand(e: Enemy) -> LassoSnareFx:
	var d := _of(e, e.attack.data if e.attack else null)
	if d == null or e.get_parent() == null:
		return null
	var v := LassoSnareFx.new()
	v.data = d
	v._boss = weakref(e)
	v._legs = LassoLegs.new(e)
	v._serial = e.attack.windup_serial
	v.drag = e.attack.data.kind == EnemyAttackData.Kind.PULL
	v.line = v.drag or e.attack.data.kind == EnemyAttackData.Kind.THRUST
	v.radius = e.attack.data.width * 0.5 if v.line else e.attack.data.radius
	v._hold_max = maxf(e.attack.data.pull_time - d.cinch, 0.0) + 0.05 if v.drag else e.attack.data.root_time + 0.15
	v._ang = e.attack.aim_dir.angle() + PI
	v.z_index = 7  # 몸 위, 맞음 섬광(20) 아래
	v.material = RopeStrand.material()
	v._ground = Node2D.new()
	v._ground.z_as_relative = false
	v._ground.material = v.material
	v._ground.draw.connect(v._draw_ground)
	v.add_child(v._ground)
	e.get_parent().add_child(v)
	e.get_parent().move_child(v, 0)  # 바닥 층은 몸보다 먼저
	v.global_position = Vector2.ZERO
	v.kin = VfxRng.f() * TAU
	v._see(e)
	v.loop = d.loop_from
	v.tip = v._above(e)
	e.set_meta(META, v)
	return v


## 치는 순간 (BossElementFx.burst): 이 기술에 올가미가 걸려 있으면 조이고 true (다른 그림은 안 그린다).
static func strike(e: Enemy, d: EnemyAttackData) -> bool:
	if _of(e, d) == null:
		return false
	var v := MetaRef.live(e, META) as LassoSnareFx
	if v and v._serial == e.attack.windup_serial and v.phase <= Phase.FLY:
		v.land = v._spot(e.attack)
		v._close(MetaRef.valid(e.target) as Player if not v.drag or e.attack.last_hit else null)
	return true


static func _of(e: Enemy, d: EnemyAttackData) -> LassoSnareData:
	var s := e.data.attack_fx.element_set() if e.data and e.data.attack_fx else null
	return s.snares.get(BossElementFx.move_id(d)) as LassoSnareData if s and d else null


## 고리가 누울 자리: 둥근 자리는 겨눈 곳, 띠는 그 띠 위에서 겨눈 곳에 가장 가까운 곳 (띠 밖으로 안 나간다).
func _spot(a: EnemyAttack) -> Vector2:
	if not line:
		return a.target_point
	var from := a.aim_origin if a.aim_origin != Vector2.ZERO else _foot
	var way := a.aim_dir.normalized()
	return from + way * clampf((a.target_point - from).dot(way), 0.0, a.data.length)


func _see(e: Enemy) -> void:
	_from = _legs.hand()
	_foot = e.global_position


func _above(e: Enemy) -> Vector2:
	return e.global_position - Vector2(0, absf(e.data.sprite_offset.y) * EnemySprite.look(e) * data.lift)


## 고리가 맞는 원에 누웠다: 여기서부터 확 조인다.
func _close(p: Player) -> void:
	phase = Phase.CINCH
	_t = 0.0
	tip = land
	floor_y = land.y
	loop = Vector2(radius, radius)
	rough = 1.0
	turn = 0.0
	mark_knot = knot_angle()
	_hero = weakref(p) if p else null
	for i in 12:  # 고리에 쓸려 안으로 몰리는 흙먼지
		var a := TAU * (i + VfxRng.range_f(-0.3, 0.3)) / 12.0
		_puff(land + Vector2.from_angle(a) * radius * 0.94, -Vector2.from_angle(a) * radius * 0.62, VfxRng.range_f(30, 46), 0.42)


func _puff(at: Vector2, go: Vector2, px: float, life: float) -> void:
	puffs.append({"at": at, "go": go, "px": px, "life": life, "t": 0.0})


## 이 올가미에 묶인 영웅 (없으면 null = 빗나갔거나, 풀렸거나, 쓰러졌거나, 남이 묶은 것).
func held() -> Player:
	var p := _hero.get_ref() as Player if _hero else null
	if drag:
		var by := _boss.get_ref() as Enemy
		return p if p and not p.is_dead() and not (p.cc_guard and p.cc_guard.blocks(by)) else null  # 다른 적이 이미 잡았으면 끌리지 않는다
	return p if p and not p.is_dead() and p.cc_guard and p.cc_guard.rooted_by(_boss.get_ref() as Enemy) else null


## 줄이 붙은 매듭: 고리에서 손 쪽 (돌릴 땐 고리와 함께 돈다).
func knot() -> Vector2:
	var a := knot_angle()
	return tip + (Vector2.from_angle(a) * loop * LassoSnarePaint.bend(a, 0.0, rough, kin)).rotated(turn)


func knot_angle() -> float:
	return lerp_angle(_ang, (_from - tip).angle(), _flown) if phase <= Phase.FLY else (_from - tip).angle()


func _process(delta: float) -> void:
	_t += delta
	var e := _boss.get_ref() as Enemy
	if e:
		_see(e)
	match phase:
		Phase.SPIN, Phase.FLY:
			if e == null or e.attack == null or e.attack.windup_serial != _serial or e.attack.state != EnemyAttack.State.WINDUP:
				_let_go(Phase.DROP)
			else:
				_wind(e, delta)
		Phase.CINCH:
			var k := clampf(_t / maxf(data.cinch, 0.01), 0.0, 1.0)
			var p := held()
			var pull := pow(k, 2.4)
			rough = 1.0 - pull
			floor_y = lerpf(land.y, p.global_position.y if p else land.y, pull)
			tip = land.lerp(_legs.waist(p) if p else land, pull)
			loop = Vector2(radius, radius).lerp(data.held if p else data.held * 0.7, pull)
			if k >= 1.0:
				_snap(p)
		Phase.HOLD:
			var p := held()
			if p == null or e == null or _t > _hold_max:
				_let_go(Phase.DROP)
			else:
				tip = _legs.waist(p)
				floor_y = p.global_position.y
				loop = data.held * (1.0 - 0.14 * sin(PI * clampf(_t / 0.16, 0.0, 1.0)))
		Phase.REEL:
			var k := clampf(_t / maxf(data.reel, 0.01), 0.0, 1.0)
			tip = land.lerp(_from, k * k) - Vector2(0, 26.0 * sin(PI * k))
			loop = data.held * lerpf(0.7, 0.45, k)
			if k >= 1.0:
				queue_free()
				return
		Phase.DROP:
			if _t >= data.drop:
				queue_free()
				return
	_debt = minf(_debt + delta, 0.1)
	while _debt >= STEP:
		_debt -= STEP
		_advance()
	for i in range(puffs.size() - 1, -1, -1):
		puffs[i]["t"] += delta
		if puffs[i]["t"] >= float(puffs[i]["life"]):
			puffs.remove_at(i)
	queue_redraw()
	_ground.queue_redraw()


## 돌리다가 치기 직전에 던진다. 늦게 치기면 그만큼 더 돌린다.
func _wind(e: Enemy, delta: float) -> void:
	var left := EnemyAttackPhase.strike_left(e.attack)
	land = _spot(e.attack)
	if phase == Phase.SPIN:
		floor_y = _foot.y
		var k := e.attack.windup_ratio()
		_ang += TAU * lerpf(data.spin.x, data.spin.y, k * k) * delta
		loop = data.loop_from.lerp(data.loop_to, ease(k, 0.7))
		turn = sin(_ang) * 0.16  # 돌며 기우뚱
		var back := clampf(1.0 - (left - data.fly) / maxf(data.back_time, 0.01), 0.0, 1.0)
		tip = _above(e) + (e.global_position - land).normalized() * data.back_px * back * back
		if left <= data.fly:
			phase = Phase.FLY
			_aim = tip
			_aim_loop = loop
			if Feedback.instance:
				Feedback.instance.play(&"mat_blade", 0.0, 0.7)
		return
	var u := clampf(1.0 - left / maxf(data.fly, 0.01), 0.0, 1.0)
	tip = _aim.lerp(land, u) - Vector2(0, data.arc_px * sin(PI * u))
	loop = _aim_loop.lerp(Vector2(radius, radius), u * u * (3.0 - 2.0 * u))  # 풀리며 벌어진다
	turn = lerpf(turn, 0.0, u)
	_flown = u
	rough = lerpf(0.5, 1.0, u)
	_low = u > 0.7
	floor_y = lerpf(_foot.y, land.y, u)


## 조임이 끝난 틀: 걸렸으면 줄이 팽팽해지며 흙을 털고, 빈 고리면 되감는다.
func _snap(p: Player) -> void:
	phase = Phase.HOLD if p else Phase.REEL
	_t = 0.0
	if p == null:
		return
	caught = true
	stood = p.global_position
	if rope == null:
		return
	var way := (tip - _from).orthogonal().normalized()
	for i in range(2, JOINTS - 1):
		rope.push(i, way * data.twang_px * sin(PI * float(i) / (JOINTS - 1)))
		if i % 2 == 0:  # 땅에 누웠던 줄이 튀어 오르며 흙을 턴다
			_puff(rope.points[i], Vector2(VfxRng.range_f(-12, 12), 20), VfxRng.range_f(34, 52), 0.36)
	_puff(stood + Vector2(-20, 4), Vector2(-34, -4), 62.0, 0.5)
	_puff(stood + Vector2(20, 4), Vector2(34, -4), 62.0, 0.5)


func _let_go(to: Phase) -> void:
	phase = to
	_t = 0.0
	if rope:
		rope.pin_tail = false
		rope.gravity.y = 2200.0


func _advance() -> void:
	var end := knot()
	if rope == null:
		rope = DragRope.make(_from, end, JOINTS)
	var far := _from.distance_to(end)
	match phase:
		Phase.HOLD:
			rope.set_length(far * 0.99)
			rope.gravity.y = 60.0
		Phase.CINCH:
			rope.set_length(far * lerpf(1.12, 1.0, clampf(_t / maxf(data.cinch, 0.01), 0.0, 1.0)))
		Phase.DROP:
			loop = loop.lerp(data.held * 1.5, 0.12)
			tip = tip.move_toward(Vector2(tip.x, maxf(tip.y, floor_y)), 9.0)
		_:
			rope.set_length(far * (1.14 if phase == Phase.FLY else 1.06))
	if phase == Phase.HOLD:  # 당기는 줄은 손이 크게 움직여도 늘어지지 않는다
		for i in range(1, JOINTS - 1):
			rope.points[i] = rope.points[i].lerp(_from.lerp(end, float(i) / (JOINTS - 1)), 0.3)
	rope.drag(STEP, _from, end, _foot, Vector2(end.x, floor_y + 2.0), 0.35)


func fade() -> float:
	if phase == Phase.DROP:
		return 1.0 - pow(clampf(_t / maxf(data.drop, 0.01), 0.0, 1.0), 2.0)
	return 1.0 - smoothstep(0.7, 1.0, _t / maxf(data.reel, 0.01)) if phase == Phase.REEL else 1.0


## 고리가 땅에 누웠나 (몸 뒤에 그린다): 날아가 내려앉는 끝과 조이는 처음.
func lying() -> bool:
	return _low if phase == Phase.FLY else phase == Phase.CINCH and _t < data.cinch * 0.7


func _draw() -> void:
	LassoSnarePaint.over(self)


func _draw_ground() -> void:
	LassoSnarePaint.under(self, _ground)
