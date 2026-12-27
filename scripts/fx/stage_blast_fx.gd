class_name StageBlastFx
extends Node2D
## 전장 장치의 화약 터짐 (33: 화약통): 소다 화약 항아리의 불과 연기(PowderJarData의 두 셰이더)를 옹기 없이 판정 반지름만큼.
## 번쩍임은 BossHitFx, 튀는 나뭇조각은 FlowShards — 모두 있는 것을 다시 쓴다. 불·연기는 그리기 한 번씩, 가운데는 먹 연기가 먼저 메우고 불은 바깥에서 끊겨 흩어진다. 몸 아래, 다 타면 스스로 없어진다. 그림만.

const HEAD := 0.02  ## 맞는 틀에 이미 벌어져 있게 (초)

var d: PowderJarData
var _age := 0.0
var _parts: Array[MeshInstance2D] = []


## at = 터지는 자리, radius = 판정 끝. bits = 튀는 조각 (없으면 null). 그릴 데가 없으면 null.
static func play(look: PowderJarData, at: Vector2, radius: float, bits: FlowBurstData = null) -> StageBlastFx:
	var f := Feedback.instance
	if look == null or look.palette == null or radius <= 1.0 or GameTime.clock.is_valid() or f == null or f.fx == null or not f.fx.is_inside_tree():
		return null
	var host: Node = f.fx.get_parent().get_node_or_null(^"EnemySpawner") if f.fx.get_parent() else null
	if host == null:
		host = f.fx
	var n := make(look)
	host.add_child(n)
	n.global_transform = Transform2D(0.0, Vector2(radius, radius), 0.0, at)
	BossHitFx.below_bodies(host, n)
	if look.hit:
		BossHitFx.play(look.hit, at, radius)
	if bits:
		FlowBurstFx.play(f.fx, bits, at, Vector2.UP, radius)
	return n


static func make(look: PowderJarData) -> StageBlastFx:
	var n := StageBlastFx.new()
	n.d = look
	var salt := VfxRng.f()
	var pal := look.palette
	n._part(PowderJarMesh.smoke(), PowderJarFx.SMOKE, {"puff_tex": PowderSmoke.pattern(), "life": look.smoke_life, "thick": look.smoke_thick, "seed": salt,
		"core": look.smoke_core, "dark": look.smoke_dark, "light": look.smoke_light, "fire": pal.body})
	n._part(PowderJarMesh.fire(), PowderJarFx.FIRE, {"noise_tex": InkNoise.texture(), "life": look.fire_life, "reach": look.fire_reach, "seed": salt, "root": look.fire_root, "split": look.fire_break,
		"hot_col": pal.hot, "core_col": pal.core, "body_col": pal.body, "deep_col": pal.deep})
	if look.smoke_core > 0.0:
		n.move_child(n._parts[0], 1)  # 연기가 불 위로
	n._show()
	return n


func _part(mesh: ArrayMesh, shader: Shader, with: Dictionary) -> void:
	var m := MeshInstance2D.new()
	m.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = shader
	for k: String in with:
		mat.set_shader_parameter(k, with[k])
	m.material = mat
	add_child(m)
	_parts.append(m)


func _process(delta: float) -> void:
	_age += delta
	if _age >= maxf(d.fire_life, d.smoke_life):
		queue_free()
		return
	_show()


func _show() -> void:
	for m in _parts:
		var mat := m.material as ShaderMaterial
		mat.set_shader_parameter("age", _age + HEAD)
		m.visible = _age + HEAD < float(mat.get_shader_parameter("life"))
