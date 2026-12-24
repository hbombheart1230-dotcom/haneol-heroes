class_name PatchFloor
extends Node2D
## 바닥 장판 그림 한 층 (GroundPatch · EnemyAura의 늪, 27): 같은 재질의 장판을 모두 함께 그린다 — 그리기 한 번, 겹치면 한 덩어리로 이어진다.
## 철퍽 퍼지며 생기고(SPLASH초), 가장자리부터 말라 줄고, 밟은 자리가 눌리며 튄다. 그림 끝 = 판정 끝 (들쭉날쭉은 안쪽으로만).
## 장판은 join으로 자리(Spot)를 얻어 매 틱 tick만 부른다. 주인이 사라진 자리는 스스로 거두고, 다 비면 층도 지운다.

const SHADER := preload("res://shaders/ground_patch.gdshader")
const SPLASH := 0.24
const STEP := 0.26
const MAX := 16  # 셰이더 배열 크기 (넘으면 같은 재질의 층을 하나 더)
const UNDER := &"patch_floor_under"
const GROUP := &"patch_floor"


## 장판 하나의 자리.
class Spot:
	var owner: WeakRef
	var at := Vector2.ZERO
	var radius := 110.0
	var seed_v := 0.0
	var grow := 0.0
	var dry := 0.0
	var age := 0.0
	var on := false  # 영웅이 밟고 있나
	var foot := Vector2.INF  # 밟은 자리 (INF = 안 밟음)
	var walking := false
	var hidden := false


var look: PatchLookData
var spots: Array[Spot] = []
var _t := 0.0
var _step := 9.0  # 마지막으로 밟은 뒤
var _mat: ShaderMaterial


## owner의 장판을 parent의 그 재질 층에 얹는다 (층이 없으면 만든다: 몸 아래, 바닥 위).
static func join(parent: Node, owner: Node2D, l: PatchLookData, r: float) -> Spot:
	var f: PatchFloor
	for n in parent.get_tree().get_nodes_in_group(GROUP):
		var o := n as PatchFloor
		if o and o.get_parent() == parent and o.look == l and o.spots.size() < MAX and not o.is_queued_for_deletion():
			f = o
			break
	if f == null:
		f = PatchFloor.new()
		f.look = l
		f._mat = l.material()
		f.material = f._mat
		parent.add_child(f)
		parent.move_child(f, 0)
		f.add_to_group(GROUP)
		f.global_transform = Transform2D.IDENTITY
	var s := Spot.new()
	s.owner = weakref(owner)
	s.at = owner.global_position
	s.radius = r
	s.seed_v = VfxRng.f()
	f.spots.append(s)
	return s


## 매 틱: age = 생긴 뒤 초, left = 남은 초, fade = 마르는 데 걸리는 초. 밟고 걷는 발자국마다 눌리고 튄다 (STEP초마다, 서 있으면 처음 한 번).
static func tick(s: Spot, at: Vector2, age: float, left: float, fade: float, p: Player) -> void:
	s.at = at
	var near := is_instance_valid(p) and not s.hidden and p.global_position.distance_to(at) <= s.radius
	s.foot = p.global_position if near else Vector2.INF
	s.walking = near and p.velocity.length() > 20.0
	s.age = age
	s.grow = clampf(age / SPLASH, 0.0, 1.0)
	s.dry = 1.0 - clampf(left / maxf(fade, 0.001), 0.0, 1.0)


## 몸을 따라다니는 장판 (EnemyAura의 늪): 처음 부르면 만든다.
static func under(e: Node2D, l: PatchLookData, r: float) -> Spot:
	if not e.has_meta(UNDER):
		e.set_meta(UNDER, join(e.get_parent(), e, l, r))
	return e.get_meta(UNDER)


## 쓰러진 적의 늪을 거둔다 (EnemyDeathPose: 더는 느려지지 않는다).
static func drop(e: Node2D) -> void:
	if e.has_meta(UNDER):
		(e.get_meta(UNDER) as Spot).owner = weakref(null)
		e.remove_meta(UNDER)


func _process(delta: float) -> void:
	_t += delta
	_step += delta
	spots = spots.filter(func(s: Spot) -> bool:
		var o := s.owner.get_ref() as Node
		return o != null and not o.is_queued_for_deletion())
	if spots.is_empty():
		queue_free()
		return
	_feet()
	var where := PackedVector4Array()
	var life := PackedVector4Array()
	for s in spots:
		where.append(Vector4(s.at.x, s.at.y, 0.0 if s.hidden else s.radius, s.seed_v))
		life.append(Vector4(s.grow, s.dry, 0.0, 0.0))
	where.resize(MAX)
	life.resize(MAX)
	_mat.set_shader_parameter("spot", where)
	_mat.set_shader_parameter("life", life)
	_mat.set_shader_parameter("count", spots.size())
	_mat.set_shader_parameter("t", _t)
	_mat.set_shader_parameter("step_age", _step)
	queue_redraw()


func _feet() -> void:
	for s in spots:
		var on := s.foot != Vector2.INF
		if on and (not s.on and _step >= STEP * 0.5 or _step >= STEP and s.walking):
			_step = 0.0
			_mat.set_shader_parameter("foot", s.foot)
		s.on = on


func _draw() -> void:
	var at := PackedVector2Array()
	var uv := PackedVector2Array()
	var tri := PackedInt32Array()
	for i in spots.size():
		if spots[i].hidden:
			continue
		var h := spots[i].radius + 3.0
		var n := at.size()
		for c: Vector2 in [Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)]:
			at.append(spots[i].at + c)
			uv.append(Vector2(i, 0))
		tri.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
	if not tri.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), tri, at, PackedColorArray([Color.WHITE]), uv)
