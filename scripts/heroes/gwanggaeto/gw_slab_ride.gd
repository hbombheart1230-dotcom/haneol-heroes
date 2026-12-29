class_name GwSlabRide
extends RefCounted
## 통째로 들린 땅(GwLiftSlab) 위의 몸을 그만큼 올려 그린다: 땅만 올라가면 발이 어긋나 떠 보인다 (메인 12-29). 그림만, 자리와 판정은 땅 그대로.
## 발밑 그림자와 체력줄도 땅과 함께, 뇌진격이 이미 띄운 몸은 제 높이가 땅보다 낮을 때만. 찍힌 옥새도 땅에 붙어 함께 오르내리고,
## 뇌진격의 별 모양 금은 이 땅에서는 그리지 않는다: 땅의 금이 찍은 자리에서 스스로 벌어진다 (셰이더, 사용자 12-30 "뇌진격 갈라진거 때문에"). 완성 변형의 금과 솟는 바위는 떨어질 때까지 덩이 밑에. 영웅은 제자리: 발밑의 예고를 피하는 자리가 어긋나면 안 된다.

const RAISED := &"slab_raised"
const DUST := 0.0  ## 띄운 발밑의 흙먼지는 땅에 남는데 그 땅이 들려 흙 단면 위에 뜬다: 들린 동안 걷는다
const EARTH := Color(0.62, 0.45, 0.29)  ## 이 땅 위에서 그어지는 금의 테 (흰 테와 잿빛 바위는 따로 붙인 그림으로 읽혔다)

static var _live: GwSlabRide  # 지금 들린 땅

var ctx: SkillContext
var plan: GwLiftSlab
var center := Vector2.ZERO
var _on: Array[Enemy] = []
var _fallen := {}  # 땅 위에서 쓰러진 몸 → [스스로 떠 있던 높이, 지금 더 올려 그린 높이]
var _seal: ConquerorSealFx
var _quake: QuakeEarthFx  # 이 땅을 든 뇌진격의 그림
var _under: Array[Node2D] = []  # 떨어질 때까지 덩이 밑에 둔 그림
var _slab: Node2D
var _t := 0.0


func _init(p_ctx: SkillContext, p_plan: GwLiftSlab, p_center: Vector2, slab: Node2D = null) -> void:
	ctx = p_ctx
	_slab = slab
	_live = self
	plan = p_plan
	center = p_center
	if ctx.player and Geometry2D.is_point_in_polygon(Vector2.ZERO, plan.shape):  # 옥새 밑이 안 들렸으면 (멀리서 쳤다) 그대로 둔다
		_seal = ConquerorSealFx.find(ctx, center)
	tick(0.0)  # 땅이 들리는 바로 그 틀에 맞고 쓰러지는 몸도 땅 위의 몸이다


## 그 적이 딛고 선 땅이 들린 높이 (그림자, 체력줄).
static func surface(e: Enemy) -> float:
	return e.get_meta(RAISED) if e.has_meta(RAISED) else 0.0


## 이 적이 맞은 자국을 올려 찍을 높이: 들린 땅 위면 버티는 높이 (들리는 바로 그 틀의 자국도 미리).
static func mark_up(e: Enemy) -> float:
	return maxf(surface(e), GwLiftSlab.HIGH * GwLiftSlab.LOW) if e.has_meta(RAISED) else 0.0


## 몸을 더 올릴 높이 (EnemySprite가 묻는다): 스스로 뜬 만큼은 뺀다.
static func raised(e: Enemy) -> float:
	return maxf(surface(e) - AirLook.height(e), 0.0) if e.has_meta(RAISED) else 0.0


func tick(t: float) -> void:
	_t = t
	if t >= BrokenGround.DOWN_AT and _live == self:
		_live = null
		if t < INF:
			_puff()
		for n: Variant in _under:
			if t < INF and is_instance_valid(n) and (not n is QuakeEarthFx or n.lent):
				_place(n, 1)
	if ctx.player and t < BrokenGround.DOWN_AT:
		AirSlamFx.thin(ctx.player.get_parent(), center, plan.reach, DUST)
	var now: Array[Enemy] = []
	if t < BrokenGround.DOWN_AT:
		for e in ctx.enemies_in_radius(center, plan.reach):
			var at := e.global_position - center
			if not e.health.is_alive() or FixedGiant.sink(e) > 0.0 or not Geometry2D.is_point_in_polygon(at, plan.shape):
				continue
			var px := plan.height(at, t)
			e.set_meta(RAISED, px)
			now.append(e)
			e.queue_redraw()
	for e: Variant in _on:
		if not is_instance_valid(e) or now.has(e):
			continue
		if e.health.is_alive():
			e.remove_meta(RAISED)
			e.queue_redraw()
		else:
			_fallen[e] = [AirLook.height(e), maxf(raised(e) - RisingRockFx.raised(e), 0.0)]
	_on = now
	for e: Variant in _fallen.keys():
		if is_instance_valid(e):
			_lay(e, t)
		else:
			_fallen.erase(e)
	if is_instance_valid(_seal):
		_seal.global_position = center - Vector2(0.0, plan.height(Vector2.ZERO, t))


## 새로 생긴 뇌진격의 금(QuakeEarthFx)이나 솟는 바위(RisingRockFx)가 들린 땅 위의 것이면 그 땅의 말로 고친다.
static func meet(fx: Node2D) -> void:
	if _live and is_instance_valid(_live._slab) and fx.global_position.distance_to(_live.center) < _live.plan.reach * 2.0:
		_live._take(fx)


## 땅보다 먼저 그어진 같은 뇌진격의 금 (뛰어오르지 않는 몸은 누르는 순간 친다).
func adopt() -> void:
	if ctx.player:
		for n in (ctx.world if ctx.world else ctx.player.get_parent()).get_children():
			if n is QuakeEarthFx and n._t < 0.1:
				meet(n)


func _take(fx: Node2D) -> void:
	fx.set(&"tone", EARTH)
	var quake := fx as QuakeEarthFx
	if quake and _quake == null:
		_quake = quake
		var feet := plan.from + Vector2(0.0, GwLiftSlab.HIGH)  # 들린 동안 영웅의 발밑에 보이는 땅
		quake.lent = Geometry2D.is_point_in_polygon(plan.from, plan.shape) and Geometry2D.is_point_in_polygon(feet, plan.shape)  # 땅 밖이나 앞턱에서 쳤으면 제 금이 덩이 밑으로 뻗는다
	_under.append(fx)
	_place(fx, 0)


## fx를 덩이 바로 밑(0)이나 위(1)에서 그린다.
func _place(fx: Node2D, up: int) -> void:
	var host := fx.get_parent()
	var by: Node = _slab
	while is_instance_valid(by) and by.get_parent() != host:
		by = by.get_parent()
	if is_instance_valid(by) and host:
		var at := by.get_index() + up
		host.move_child(fx, at - 1 if fx.get_index() < at else at)


## 쾅 떨어지는 순간 덩이의 앞쪽 둘레에서 뇌진격의 흙먼지가 인다 (새 그림 없음).
func _puff() -> void:
	var dust: Variant = _quake.dust if is_instance_valid(_quake) else null
	if not is_instance_valid(dust):
		return
	for i in plan.shape.size():
		var v := plan.shape[i]
		if v.y > 0.0 or i % 2 == 0:
			dust.pop(dust.to_local(center + v * 0.96), v, 40.0 + 6.0 * (i % 4))


func end() -> void:
	tick(INF)


## 쓰러진 몸은 자세를 더 안 고르니 여기서 땅을 따라 올리고 내린다: 먼저 뚝 떨어지지도, 뜬 채 굳지도 않게.
func _lay(e: Enemy, t: float) -> void:
	var f: Array = _fallen[e]
	var h := plan.height(e.global_position - center, t) if t < BrokenGround.DOWN_AT else 0.0
	var up := maxf(h - f[0], 0.0)
	if e.sprite:
		e.sprite.position.y += f[1] - up
	f[1] = up
	if h > 0.0:
		e.set_meta(RAISED, h)
	else:
		e.remove_meta(RAISED)
		_fallen.erase(e)
	e.queue_redraw()
