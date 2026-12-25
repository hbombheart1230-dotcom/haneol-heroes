class_name StampLetterFx
extends Node2D
## 정음진 몰아치기 '찍히는 글자' (32): 고리가 있던 둘레에서 흩어진 획이 가장 센 적에게 날아와 그 자리에 큰 글자 하나로 한 번 찍힌다.
## 내려찍는 0.15초만 몸 위 (적 예고 테보다는 아래), 날아올 때와 찍힌 뒤는 바닥 층: ㅂ의 두 세로획이 몸 양옆에 선다.
## 짧게만 따라간다: 찍히기 stamp_lock초 전에 자리를 정하고 그 자리에 찍는다 (뛰어 피하면 빗나간다). 고른 자리에서 PICK 안에서만.
## 그리기 하나. 피해는 찍히는 순간 글자 안에 있는 그 적에게만 한 번. 수치는 JeongFormData.

const COPIES := 2      ## 획마다 날아오는 조각 수 (닿으며 하나로 스민다)
const FEET := -0.42    ## 글자 가운데 = 발밑에서 적 키의 이만큼 위
const GROUP := &"sj_stamp"
const CHASE := 1500.0  ## 새로 고른 적에게 옮겨 가는 빠르기 (px/초)

var ctx: SkillContext
var foe: Enemy
var damage := 0
var stamped := false
var hits := 0
var over := 5
var d: JeongFormData
var tall := 90.0
var center := Vector2.INF  ## 고리가 있던 자리 (여기서 StrongestFoe.PICK 밖으로는 안 따라간다)
var _t := 0.0
var _hit_at := 0.0
var _up := false
var _mat: ShaderMaterial
var _pic: MeshInstance2D


static func spawn(p_ctx: SkillContext, p_foe: Enemy, p_damage: int, p_over: int = 5, p_center: Vector2 = Vector2.INF) -> StampLetterFx:
	for n in p_ctx.player.get_tree().get_nodes_in_group(GROUP):  # 같은 적에게 앞서 찍힌 글자는 바로 마른다 (겹쳐 덩어리지지 않게)
		var old := n as StampLetterFx
		if old and old.stamped and old.foe == p_foe:
			old._t = maxf(old._t, old._hit_at + old.d.stamp_stay)
	var fx := StampLetterFx.new()
	fx.ctx = p_ctx
	fx.foe = p_foe
	fx.damage = p_damage
	fx.over = p_over
	fx.center = p_center if p_center.is_finite() else p_foe.global_position
	fx.d = JeongFormData.get_default()
	p_ctx.add_to_world(fx, p_foe.global_position)
	SjBrushMesh.under(fx)
	return fx


## 글자 크기 (px): 적의 키와 급에 맞춘다.
func size() -> float:
	return tall * d.stamp_tall[clampi(StrongestFoe.rank(foe), 0, d.stamp_tall.size() - 1)]


func _ready() -> void:
	add_to_group(GROUP)
	var n: int = JamoStrokes.STROKES[d.stamp_letter].size()
	_hit_at = d.stamp_fly + d.stamp_step * (n - 1) + 0.06
	var from := PackedVector4Array()
	var mid := SjBrushMesh.mids(d.stamp_letter)
	var mids := PackedVector2Array()
	var turn := VfxRng.f() * TAU
	for c in COPIES:
		for i in n:
			var way := Vector2.from_angle(turn + TAU * (i + c * n) * 0.382) * d.stamp_ring * VfxRng.range_f(0.8, 1.05)
			from.append(Vector4(way.x, way.y, d.stamp_step * i, VfxRng.range_f(-1.6, 1.6)))
			mids.append(mid[i])
	from.resize(12)
	mids.resize(12)
	_mat = SjBrushMesh.material({"kind": 0, "fly": d.stamp_fly, "stamp_at": _hit_at,
		"strokes": n, "from": from, "mids": mids})
	_pic = MeshInstance2D.new()
	_pic.mesh = SjBrushMesh.letter(d.stamp_letter, COPIES)
	_pic.material = _mat
	add_child(_pic)
	_fit()


## 글자를 고른 적의 키와 급에 맞춘다.
func _fit() -> void:
	tall = clampf(-GuardIcon.head_top(foe, GuardIconData.get_default()), 45.0, 170.0)
	_mat.set_shader_parameter("size", size())
	_mat.set_shader_parameter("thick", size() * d.stamp_thick)
	_pic.position = Vector2(0, tall * FEET)


## 획이 날아오는 사이 고른 적이 쓰러지면, 둘레(획이 떠나는 둘레 안)에서 다시 가장 센 적으로. 없으면 그 자리에 찍힌다.
func _aim(delta: float) -> void:
	if _t >= _hit_at - d.stamp_lock:
		return
	if not (is_instance_valid(foe) and foe.health.is_alive()):
		var next: Enemy = StrongestFoe.of(StrongestFoe.fair(ctx.enemies_in_radius(global_position, d.stamp_ring), center)) if ctx.player and is_instance_valid(ctx.player) else null
		if next == null:
			return
		foe = next
		_fit()
	var to := center + (foe.global_position - center).limit_length(StrongestFoe.PICK)
	global_position = global_position.move_toward(to, CHASE * delta)


## 찍힌 글자 안에 그 적이 있나 (몸 반지름까지).
func lands() -> bool:
	return is_instance_valid(foe) and foe.global_position.distance_to(global_position) <= size() * d.stamp_hit + foe.body_radius * foe.size_mult


func _physics_process(delta: float) -> void:
	_t += delta
	if not stamped:
		_aim(delta)
	if not stamped and _t >= _hit_at:
		stamped = true
		if ctx.player and is_instance_valid(ctx.player) and lands() and JeongForms.strike(ctx, foe, damage, true):
			hits += 1
			ctx.shake(d.stamp_shake)
	var up := _t >= _hit_at - d.stamp_down and _t < _hit_at + d.stamp_press
	if up != _up:
		_up = up
		if up:
			z_as_relative = false
			z_index = over  # 도는 글자와 같은 층
		else:
			SjBrushMesh.under(self)
	_mat.set_shader_parameter("age", _t)
	_mat.set_shader_parameter("heat", exp(-(_t - _hit_at) * 7.0) if _t >= _hit_at else 0.0)
	_mat.set_shader_parameter("gone", clampf((_t - _hit_at - d.stamp_stay) / d.stamp_dry, 0.0, 1.0))
	if _t >= _hit_at + d.stamp_stay + d.stamp_dry:
		queue_free()
