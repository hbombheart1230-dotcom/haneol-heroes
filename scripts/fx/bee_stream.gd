class_name BeeStream
extends Node2D
## 묵포공 덩굴 숨기의 벌 떼 (12-23 메인 "작은 벌들이 한 줄기로 휘어 날게, 몸도 영웅도 덮지 않게"): 숨은 자리에서 한 줄기로 날아 나와
## 떨어질 자리의 예고 원 바깥을 휘감아 돌고, 떨어지는 순간 밖으로 흩어진다. 앞머리 하나가 관성으로 날고, 나머지는 그 길을 따라간다.
## 벌은 저마다 날개를 떤다 (bee.gdshader). 몸·영웅 아래 층, 그리기 한 번.

const SHADER := preload("res://shaders/bee.gdshader")
const TRACK := 6.0  ## 길을 적는 간격 (px)

var d: BeeStreamData
var ring := 150.0  # 도는 반지름
var _boss: WeakRef
var _center := Vector2.ZERO
var _path := PackedVector2Array()  # 앞머리가 지나온 길 (새 것이 뒤)
var _head := Vector2.ZERO
var _vel := Vector2.ZERO
var _gone := 0.0  # 앞머리가 간 거리
var _t := 0.0
var _out := -1.0  # 흩어진 뒤
var _at := PackedVector2Array()
var _fly := PackedVector2Array()
var _seed := PackedFloat32Array()
var _mesh: MultiMeshInstance2D


static func start(e: Enemy, data: BeeStreamData) -> BeeStream:
	var first := _one(e, data, 1.0)
	if first and HardFx.on():  # 어려움: 벌 떼 한 겹 더 (안쪽)
		_one(e, data, HardFxData.data().bee_ring)
	return first


static func _one(e: Enemy, data: BeeStreamData, ring_k: float) -> BeeStream:
	if data == null or e.get_parent() == null or e.attack == null or GameTime.clock.is_valid():
		return null
	var b := BeeStream.new()
	b.d = data
	b._boss = weakref(e)
	b.ring = (e.attack.data.radius + data.clear) * ring_k
	b._center = e.global_position
	b._head = e.global_position
	b._vel = Vector2.from_angle(VfxRng.f() * TAU) * data.speed
	e.get_parent().add_child(b)
	e.get_parent().move_child(b, 0)  # 몸·영웅 아래
	b.global_position = Vector2.ZERO
	return b


func _ready() -> void:
	for a in d.count:
		_seed.append(VfxRng.f())
	_at.resize(d.count)
	_fly.resize(d.count)
	_path.append(_head)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = ChainLinks._quad()
	mm.instance_count = d.count
	mm.visible_instance_count = 0
	_mesh = MultiMeshInstance2D.new()
	_mesh.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = SHADER
	_mesh.material = m
	add_child(_mesh)


func _process(delta: float) -> void:
	_t += delta
	if _out >= 0.0:
		_out += delta
		if _out >= d.fade:
			queue_free()
			return
		var slow := exp(-d.drag * delta)
		for i in d.count:
			_fly[i] *= slow
			_at[i] += _fly[i] * delta
			_put(i, _at[i], _fly[i], 1.0 - _out / d.fade)
		return
	var e := _boss.get_ref() as Enemy
	if e == null or e.attack == null or e.attack.state != EnemyAttack.State.WINDUP:
		scatter()
		return
	_center = e.global_position
	lead(delta)
	var shown := 0
	for i in d.count:
		var back := i * d.gap + _seed[i] * d.gap
		if back > _gone:
			break  # 아직 숨은 자리에서 안 나온 벌
		var tail := float(i) / d.count
		var at := trail(back)
		var way := (trail(maxf(back - 14.0, 0.0)) - at)
		way = _vel if way.length_squared() < 0.01 else way
		var off := way.orthogonal().normalized() * lerpf(d.wander.x, d.wander.y, tail) * sin(_t * (7.0 + 5.0 * _seed[i]) + _seed[i] * 40.0)
		_fly[i] = way.normalized() * d.speed
		_at[i] = at + off
		_put(i, _at[i], way + off * 0.25, 1.0)
		shown += 1
	_mesh.multimesh.visible_instance_count = shown


## 앞머리: 예고 원 바깥을 도는 쪽으로 관성 있게 튼다.
func lead(delta: float) -> void:
	var from := _head - _center
	var r := maxf(from.length(), 1.0)
	var around := from.orthogonal() / r
	if around.dot(_vel) < 0.0:
		around = -around
	var want := (around + from / r * clampf((ring - r) / 60.0, -1.6, 1.6)).normalized() * d.speed
	_vel = _vel.lerp(want, 1.0 - exp(-d.steer * delta)).normalized() * d.speed
	_head += _vel * delta
	_gone += _vel.length() * delta
	if _head.distance_to(_path[-1]) >= TRACK:
		_path.append(_head)
		if _path.size() * TRACK > d.count * d.gap * 1.6 + 200.0:
			_path = _path.slice(40)


## 앞머리에서 길을 따라 back px 뒤.
func trail(back: float) -> Vector2:
	var left := back
	var at := _head
	for i in range(_path.size() - 1, -1, -1):
		var s := at.distance_to(_path[i])
		if s >= left and s > 0.001:
			return at.lerp(_path[i], left / s)
		left -= s
		at = _path[i]
	return at


## 떨어졌다 (또는 끊겼다): 가운데에서 바깥으로 흩어진다.
func scatter() -> void:
	_out = 0.0
	for i in d.count:
		var away := (_at[i] - _center).normalized()
		_fly[i] = (away.rotated(VfxRng.range_f(-0.5, 0.5)) * VfxRng.range_f(d.burst.x, d.burst.y) + _fly[i] * 0.35)


func _put(i: int, at: Vector2, way: Vector2, alpha: float) -> void:
	var px := lerpf(d.size.y, d.size.x, float(i) / d.count)
	var mm := _mesh.multimesh
	mm.set_instance_transform_2d(i, Transform2D(way.angle(), Vector2(px, px), 0.0, at))
	mm.set_instance_custom_data(i, Color(_seed[i], 0, 0, 0))
	mm.set_instance_color(i, Color(1, 1, 1, alpha))
