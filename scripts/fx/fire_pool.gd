class_name FirePool
extends Node2D
## 적이 땅에 지르는 둥근 불 (35, GroundPatchData.pool): 맞기 LEAD초 전부터 가운데에서 바깥으로 붓처럼 번져 맞는 틀에 판정 원까지 차고,
## 장판이 남는 동안 낮게 타다가, 장판이 끝나면 가장자리부터 꺼진다. 속으로 바닥이 비친다. 불밭(FireArt)의 셰이더·불길을 그대로 써 그리기 한 번.
## 그림만 — 판정·때는 GroundPatch와 EnemyAttack. 몸 아래 층 (장판과 같은 자리).

const GROUP := &"fire_pool"
const LEAD := 0.12
const OUT_TIME := 0.5  ## 꺼지는 시간 (이미 데지 않는다)
const FLARE := 0.3  ## 맞는 틀에 솟은 불길이 가라앉는 시간
## 불길 자리: 가운데에서의 거리(판정 원의 몫)·너비(px). 위쪽 불길은 키만큼 위로 서므로 위 절반은 안쪽에.
const SEATS: Array[Vector3] = [Vector3(-0.30, -0.40, 62), Vector3(0.38, -0.28, 74), Vector3(-0.62, -0.02, 70), Vector3(0.04, 0.10, 86),
	Vector3(0.66, 0.20, 64), Vector3(-0.38, 0.46, 78), Vector3(0.28, 0.62, 72)]
const TALL := 0.62  ## 불밭 불길 키의 몫

var data: GroundPatchData
var patch: GroundPatch
var spread := 0.0
var dying := 0.0
var _by: WeakRef
var _move: EnemyAttackData
var _flare := 0.0
var _seed := 0.0
var _clock := 0.0
var _landed := false
var art := FireArt.new()


## 번진 정도 (순수): 칠 때까지 left초. 처음은 빠르고 끝은 느리게, 맞는 틀에 1.
static func reach(left: float) -> float:
	var k := clampf(1.0 - left / LEAD, 0.0, 1.0)
	return 1.0 - (1.0 - k) * (1.0 - k)


static func of(d: EnemyAttackData) -> GroundPatchData:
	return d.patch if d and d.patch and d.patch.pool else null


static func _new(parent: Node, d: GroundPatchData, at: Vector2) -> FirePool:
	var f := FirePool.new()
	f.data = d
	f._seed = fposmod(at.x * 0.0137 + at.y * 0.0071, 1.0)
	var m := d.pool.material(FireArt.SHADER)
	m.set_shader_parameter("cell", d.radius)
	f.material = m
	parent.add_child(f)
	parent.move_child(f, 0)
	f.global_position = at
	f.add_to_group(GROUP)
	f._show()
	return f


## 예고 시작 (BossElementFx.windup): 맞기 직전에 번질 불을 걸어 둔다. 늦춘 예고는 따라가고, 끊기면 꺼진다.
static func windup(e: Enemy) -> void:
	var d := of(e.attack.data) if e.attack else null
	if d == null or e.get_parent() == null:
		return
	var f := _new(e.get_parent(), d, e.attack.target_point)
	f._by = weakref(e)
	f._move = e.attack.data


## 치는 순간 (EnemyAttackFx.strike): 이 기술의 그림은 이 불뿐이다 (통째로 뜨던 덩어리를 안 그린다).
static func strike(e: Enemy, d: EnemyAttackData) -> bool:
	if of(d) == null:
		return false
	for n in e.get_tree().get_nodes_in_group(GROUP):
		var f := n as FirePool
		if f and not f._landed and f._by and f._by.get_ref() == e:
			f.global_position = e.attack.target_point
			f._land()
	return true


## 장판이 깔림 (GroundPatch.lay): 그 자리에 막 번진 불이 있으면 그것을, 없으면 (예고 없이 깔린 장판) 새로.
static func join(g: GroundPatch) -> FirePool:
	var mine: FirePool = null
	for n in g.get_tree().get_nodes_in_group(GROUP):
		var f := n as FirePool
		if f and f._landed and f.patch == null and f.dying <= 0.0 and f.global_position.distance_to(g.global_position) < 4.0:
			mine = f
	if mine == null:
		mine = _new(g.get_parent(), g.data, g.global_position)
		mine._land()
	mine.patch = g
	return mine


func _land() -> void:
	_landed = true
	spread = 1.0
	_flare = 1.0
	_show()


func _process(delta: float) -> void:
	_clock += delta
	if not _landed and dying <= 0.0:
		var e := _by.get_ref() as Enemy if _by else null
		if e and e.attack and e.attack.state == EnemyAttack.State.WINDUP and e.attack.data == _move:
			global_position = e.attack.target_point
			spread = reach(e.attack.strike_left())
		else:
			dying = 0.001
	elif dying > 0.0 or not is_instance_valid(patch) or patch.is_queued_for_deletion():
		dying += delta / OUT_TIME
		if dying >= 1.0 or spread <= 0.0:
			queue_free()
			return
	_flare = maxf(_flare - delta / FLARE, 0.0)
	_show()


func _show() -> void:
	visible = spread > 0.0
	var m := material as ShaderMaterial
	m.set_shader_parameter("t", _clock)
	m.set_shader_parameter("pool", Vector2(spread, clampf(dying, 0.0, 1.0)))
	if visible:
		queue_redraw()


## 불길 하나의 세기 (순수): 불이 그 자리에 닿으면 일고, 꺼질 때는 바깥 것부터 잦아든다.
static func burn(far: float, reached: float, out: float, flare: float) -> float:
	return smoothstep(far * 0.9, far * 0.9 + 0.2, reached) * (1.0 - smoothstep(0.0, 0.35, out - (1.0 - far) * 0.5)) * lerpf(0.62, 1.0, flare)


func _draw() -> void:
	art.pool(data.radius, _seed)
	for i in SEATS.size():
		var s := SEATS[i]
		var a := burn(Vector2(s.x, s.y).length(), spread, dying, _flare)
		if a > 0.05:
			art.flame(Vector2(s.x, s.y) * data.radius, s.z, FireArt.TALL * TALL, a, FireArt.LEFT | FireArt.RIGHT | FireArt.FULL | FireArt.SMALL, _seed + i * 0.137)
	art.flush(self)
