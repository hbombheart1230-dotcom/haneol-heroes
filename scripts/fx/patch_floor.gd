class_name PatchFloor
extends Node2D
## 바닥 장판 그림 (GroundPatch의 자식, 27): 셰이더 네모 하나, 꼭짓점은 처음 한 번, 틀마다 값만. 그리기 한 번.
## 철퍽 퍼지며 생기고(SPLASH초), 가장자리부터 말라 줄고, 밟은 자리가 눌리며 튄다. 그림 끝 = 판정 끝 (들쭉날쭉은 안쪽으로만).

const SHADER := preload("res://shaders/ground_patch.gdshader")
const SPLASH := 0.24
const STEP := 0.26
const UNDER := &"patch_floor_under"

var look: PatchLookData
var radius := 110.0
var _t := 0.0
var _on := false
var _step := 9.0  # 마지막으로 밟은 뒤


static func make(parent: Node2D, l: PatchLookData, r: float) -> PatchFloor:
	var f := PatchFloor.new()
	f.look = l
	f.radius = r
	f.material = l.material()
	(f.material as ShaderMaterial).set_shader_parameter("radius", r)
	(f.material as ShaderMaterial).set_shader_parameter("seed", VfxRng.f())
	parent.add_child(f)
	return f


## 틀마다: age = 생긴 뒤 초, left = 남은 초, fade = 마르는 데 걸리는 초, foot = 밟은 자리 (장판 기준, INF = 안 밟음).
func look_at_time(age: float, left: float, fade: float, foot: Vector2, delta: float) -> void:
	_t = age
	_step += delta
	var m := material as ShaderMaterial
	m.set_shader_parameter("t", age)
	m.set_shader_parameter("grow", clampf(age / SPLASH, 0.0, 1.0))
	m.set_shader_parameter("dry", 1.0 - clampf(left / maxf(fade, 0.001), 0.0, 1.0))
	if foot != Vector2.INF:
		_step = 0.0
		m.set_shader_parameter("foot", foot)
	m.set_shader_parameter("step_age", _step)


## 판 위의 장판: 밟고 걷는 발자국마다 눌리고 튄다 (STEP초마다, 서 있으면 처음 한 번).
func tick(age: float, left: float, fade: float, p: Player, delta: float) -> void:
	var foot := Vector2.INF
	if is_instance_valid(p) and to_local(p.global_position).length() <= radius:
		if not _on or (_step >= STEP and p.velocity.length() > 20.0):
			foot = to_local(p.global_position)
		_on = true
	else:
		_on = false
	look_at_time(age, left, fade, foot, delta)


## 몸을 따라다니는 장판 (EnemyAura의 늪): 그 적 그림 밑에 하나. 이미 있으면 그것.
static func under(e: Node2D, l: PatchLookData, r: float) -> PatchFloor:
	var f := MetaRef.live(e, UNDER) as PatchFloor
	if f == null:
		f = make(e, l, r)
		f.show_behind_parent = true
		e.set_meta(UNDER, f)
	return f


## 쓰러진 적의 늪을 거둔다 (EnemyDeathPose: 더는 느려지지 않는다).
static func drop(e: Node2D) -> void:
	var f := MetaRef.live(e, UNDER) as PatchFloor
	if f:
		f.queue_free()
		e.remove_meta(UNDER)


func _draw() -> void:
	var h := radius + 6.0
	var q := PackedVector2Array([Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)])
	draw_polygon(q, PackedColorArray([Color.WHITE]), q)
