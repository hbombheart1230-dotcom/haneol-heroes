class_name LassoSnareFx
extends Node2D
## 갈로한 올가미 낚기 (30, LassoSnareData): 주인공은 풀려 있던 고리가 조여지는 한 틀이다.
## 예고 = 머리 위에서 돌며 커지고 빨라짐 → 치기 직전 풀려 날아가 → 치는 순간 고리가 맞는 원에 누웠다 확 조임 → 걸리면 팽팽한 줄이 떨고 땅에 끌린 자국, 빗나가면 빈 고리가 되감긴다.
## 줄 물리 DragRope · 삼줄 셰이더 RopeStrand · 뼈 자리 LassoLegs를 그대로 쓴다 (새 그림·셰이더 없음). 거는 곳 = BossElementSet.snares. 그리기 둘 (몸 뒤 바닥 층, 몸 위).
## 판정·묶기는 읽기만 한다 (EnemyAttack·CcGuard).

const META := &"lasso_snare"
const JOINTS := 13
const STEP := 1.0 / 60.0
const TAUT := 0.84  # 팽팽할 때 줄 굵기 (늘어나 가늘어진다)
const SHADOW := 0.6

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
var _turn := 0.0
var _from := Vector2.ZERO  # 손
var _foot := Vector2.ZERO
var _aim := Vector2.ZERO  # 던지기 시작한 고리 자리와 크기
var _aim_loop := Vector2.ONE
var _land := Vector2.ZERO  # 맞는 원의 가운데
var _radius := 100.0
var _low := false  # 날아가던 고리가 땅에 가까워졌다
var _over := RopeStrand.new()
var _under := RopeStrand.new()
var _ground: Node2D
var _puffs: Array[Dictionary] = []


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
	v._radius = e.attack.data.radius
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
		v._land = e.attack.target_point
		v._close(e.target as Player if is_instance_valid(e.target) else null)
	return true


static func _of(e: Enemy, d: EnemyAttackData) -> LassoSnareData:
	var s := e.data.attack_fx.element_set() if e.data and e.data.attack_fx else null
	return s.snares.get(BossElementFx.move_id(d)) as LassoSnareData if s and d else null


func _see(e: Enemy) -> void:
	_from = _legs.hand()
	_foot = e.global_position


func _above(e: Enemy) -> Vector2:
	return e.global_position - Vector2(0, absf(e.data.sprite_offset.y) * EnemySprite.look(e) * data.lift)


## 고리가 맞는 원에 누웠다: 여기서부터 확 조인다.
func _close(p: Player) -> void:
	phase = Phase.CINCH
	_t = 0.0
	tip = _land
	loop = Vector2(_radius, _radius)
	_hero = weakref(p) if p else null
	for i in 12:  # 고리에 쓸려 안으로 몰리는 흙먼지
		var a := TAU * (i + VfxRng.range_f(-0.3, 0.3)) / 12.0
		_puff(_land + Vector2.from_angle(a) * _radius * 0.94, -Vector2.from_angle(a) * _radius * 0.62, VfxRng.range_f(30, 46), 0.42)


func _puff(at: Vector2, go: Vector2, px: float, life: float) -> void:
	_puffs.append({"at": at, "go": go, "px": px, "life": life, "t": 0.0})


## 묶인 영웅 (없으면 null = 빗나갔거나 풀렸다).
func _held() -> Player:
	var p := _hero.get_ref() as Player if _hero else null
	return p if p and p.cc_guard and p.cc_guard.rooted() else null


## 줄이 붙은 매듭: 고리에서 손 쪽 (돌릴 땐 고리와 함께 돈다).
func knot() -> Vector2:
	var a := _ang if phase == Phase.SPIN else (_from - tip).angle()
	return tip + (Vector2.from_angle(a) * loop).rotated(_turn)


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
			var k := clampf(_t / data.cinch, 0.0, 1.0)
			var p := _held()
			var pull := pow(k, 2.4)
			tip = _land.lerp(_legs.waist(p) if p else _land, pull)
			loop = Vector2(_radius, _radius).lerp(data.held if p else data.held * 0.7, pull)
			if k >= 1.0:
				_snap(p)
		Phase.HOLD:
			var p := _held()
			if p == null or e == null:
				_let_go(Phase.DROP)
			else:
				tip = _legs.waist(p)
				loop = data.held * (1.0 - 0.14 * sin(PI * clampf(_t / 0.16, 0.0, 1.0)))
		Phase.REEL:
			var k := clampf(_t / data.reel, 0.0, 1.0)
			tip = _land.lerp(_from, k * k) - Vector2(0, 26.0 * sin(PI * k))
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
	for i in range(_puffs.size() - 1, -1, -1):
		_puffs[i]["t"] += delta
		if _puffs[i]["t"] >= float(_puffs[i]["life"]):
			_puffs.remove_at(i)
	queue_redraw()
	_ground.queue_redraw()


## 돌리다가 치기 직전에 던진다. 늦게 치기면 그만큼 더 돌린다.
func _wind(e: Enemy, delta: float) -> void:
	var left := EnemyAttackPhase.strike_left(e.attack)
	_land = e.attack.target_point
	if phase == Phase.SPIN:
		var k := e.attack.windup_ratio()
		_ang += TAU * lerpf(data.spin.x, data.spin.y, k * k) * delta
		loop = data.loop_from.lerp(data.loop_to, ease(k, 0.7))
		_turn = sin(_ang) * 0.16  # 돌며 기우뚱
		var back := clampf(1.0 - (left - data.fly) / maxf(data.back_time, 0.01), 0.0, 1.0)
		tip = _above(e) + (e.global_position - _land).normalized() * data.back_px * back * back
		if left <= data.fly:
			phase = Phase.FLY
			_aim = tip
			_aim_loop = loop
			if Feedback.instance:
				Feedback.instance.play(&"mat_blade", 0.0, 0.7)
		return
	var u := clampf(1.0 - left / maxf(data.fly, 0.01), 0.0, 1.0)
	tip = _aim.lerp(_land, u) - Vector2(0, data.arc_px * sin(PI * u))
	loop = _aim_loop.lerp(Vector2(_radius, _radius), u * u * (3.0 - 2.0 * u))  # 풀리며 벌어진다
	_turn = lerpf(_turn, 0.0, u)
	_low = u > 0.7


## 조임이 끝난 틀: 걸렸으면 줄이 팽팽해지며 흙을 털고, 빈 고리면 되감는다.
func _snap(p: Player) -> void:
	phase = Phase.HOLD if p else Phase.REEL
	_t = 0.0
	if p == null or rope == null:
		return
	var way := (tip - _from).orthogonal().normalized()
	for i in range(2, JOINTS - 1):
		rope.push(i, way * data.twang_px * sin(PI * float(i) / (JOINTS - 1)))
		if i % 2 == 0:  # 땅에 누웠던 줄이 튀어 오르며 흙을 턴다
			_puff(rope.points[i], Vector2(VfxRng.range_f(-12, 12), 20), VfxRng.range_f(34, 52), 0.36)
	_puff(_land + Vector2(-20, 4), Vector2(-34, -4), 62.0, 0.5)
	_puff(_land + Vector2(20, 4), Vector2(34, -4), 62.0, 0.5)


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
			rope.set_length(far * lerpf(1.12, 1.0, clampf(_t / data.cinch, 0.0, 1.0)))
		Phase.DROP:
			loop = loop.lerp(data.held * 1.5, 0.12)
			tip = tip.move_toward(Vector2(tip.x, maxf(tip.y, _foot.y)), 9.0)
		_:
			rope.set_length(far * (1.14 if phase == Phase.FLY else 1.06))
	if phase == Phase.HOLD:  # 당기는 줄은 손이 크게 움직여도 늘어지지 않는다
		for i in range(1, JOINTS - 1):
			rope.points[i] = rope.points[i].lerp(_from.lerp(end, float(i) / (JOINTS - 1)), 0.3)
	rope.drag(STEP, _from, end, _foot, Vector2(end.x, maxf(_land.y, _foot.y) if phase != Phase.SPIN else _foot.y) + Vector2(0, 2), 0.35)


## 순수: 고리의 점들. from·span = 그릴 도막 (몸 앞뒤를 나눈다), wave = 풀린 고리의 출렁임 (0 = 팽팽).
static func ring(at: Vector2, r: Vector2, turn: float, from: float, span: float, wave: float, clock: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := maxi(roundi(36.0 * span / TAU), 8)
	for i in n + 1:
		var a := from + span * i / n
		out.append(at + (Vector2.from_angle(a) * r * (1.0 + wave * sin(a * 3.0 + clock * 11.0))).rotated(turn))
	return out


func _fade() -> float:
	if phase == Phase.DROP:
		return 1.0 - pow(clampf(_t / data.drop, 0.0, 1.0), 2.0)
	return 1.0 - smoothstep(0.7, 1.0, _t / data.reel) if phase == Phase.REEL else 1.0


## 고리가 땅에 누웠나 (몸 뒤에 그린다): 날아가 내려앉는 뒤쪽 반과 조이는 처음.
func _lying() -> bool:
	return _low if phase == Phase.FLY else phase == Phase.CINCH and _t < data.cinch * 0.7


func _draw() -> void:
	_over.clear()
	for x in _puffs:
		var k := float(x["t"]) / float(x["life"])
		_over.puff((x["at"] as Vector2) + (x["go"] as Vector2) * ease(k, 0.35), float(x["px"]) * (0.6 + 0.8 * ease(k, 0.5)), Color(data.dust, data.dust.a * (1.0 - k)))
	var lit := 1.0 + 0.55 * (1.0 - clampf(_t / 0.09, 0.0, 1.0)) if phase == Phase.HOLD else 1.0  # 팽팽해지는 틀: 줄이 번쩍 밝다
	var tint := Color(lit, lit, lit, _fade())
	if rope:
		_over.line(rope.points, data.wide * (TAUT if phase == Phase.HOLD else 1.0), tint, 0.0, Vector2.ZERO, true)
	if not _lying():
		var tight := phase == Phase.HOLD or (phase == Phase.CINCH and _held() != null)
		_over.line(ring(tip, loop, _turn, 0.0, PI if tight else TAU, _wave(), _t), _loop_wide(), tint)
	_over.flush(self)


## 고리 굵기: 조이는 순간 가장 굵다.
func _loop_wide() -> float:
	if phase == Phase.CINCH or (phase == Phase.HOLD and _t < 0.1):
		return data.wide * 1.3
	return data.wide * 0.9


func _wave() -> float:
	return 0.05 if phase == Phase.FLY else (0.025 if phase == Phase.SPIN else 0.0)


## 몸 뒤 바닥 층: 끌린 자국 → 그림자 → 누운 고리 · 허리에 조인 고리의 뒤쪽 반.
func _draw_ground() -> void:
	_under.clear()
	var a := _fade()
	if phase == Phase.HOLD or (phase == Phase.DROP and _hero):
		var grow := ease(clampf(_t / 0.22, 0.0, 1.0), 0.4) if phase == Phase.HOLD else 1.0
		for side: float in [-1.0, 1.0]:  # 낚아채인 두 발꿈치가 버티며 긁은 골
			_under.smear(heel(_land, _foot, data.furrow_long * grow, side * data.furrow_px * 0.55), data.furrow_px, Color(data.furrow, data.furrow.a * a))
	if phase == Phase.CINCH or (phase == Phase.HOLD and _t < 0.4) or (phase == Phase.REEL):  # 고리가 누웠던 자국
		var gone := clampf(_t / 0.4, 0.0, 1.0) if phase != Phase.CINCH else 0.0
		var mark := ring(_land, Vector2(_radius, _radius) * 0.97, 0.0, 0.0, TAU, 0.0, 0.0)
		_under._soft(mark, _flat(mark.size()), data.wide * 0.8, Color(data.furrow, data.furrow.a * 0.8 * (1.0 - gone)))
	if rope:
		_under.cast(rope.points, rope.floors, data.wide, SHADOW * a)
	var tight := phase == Phase.HOLD or phase == Phase.CINCH
	var lift := 0.0 if _lying() else maxf((_land.y if phase != Phase.SPIN else _foot.y) - tip.y, 0.0)
	_under.cast_lifted(ring(tip, loop, _turn, 0.0, TAU, _wave(), _t), lift, data.wide * 0.9, SHADOW * a)
	if _lying():
		_under.line(ring(tip, loop, _turn, 0.0, TAU, _wave(), _t), _loop_wide(), Color(1, 1, 1, a))
	elif tight:
		_under.line(ring(tip, loop, _turn, PI, PI, 0.0, _t), _loop_wide(), Color(0.74, 0.7, 0.66, a))
	_under.flush(_ground)


## 순수: 한 발꿈치가 끌린 길. 대장 반대쪽 → 영웅 발밑 (발밑이 가장 넓고 진하다).
static func heel(at: Vector2, boss: Vector2, long: float, side: float) -> PackedVector2Array:
	var away := (at - boss).normalized() if at.distance_to(boss) > 1.0 else Vector2.DOWN
	var out := PackedVector2Array()
	for i in 6:
		var u := 1.0 - i / 5.0
		out.append(at + away * long * u + away.orthogonal() * (side + sin(u * 4.0 + side) * 4.0))
	return out


static func _flat(n: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(n)
	return out
