class_name Live3DBelly
extends RefCounted
## 부푸는 배 (Live3DHeroData.belly_ball > 0, 오이당 배 튕기기 27): 모델 재질을 배를 부풀릴 수 있는 것으로 갈아 끼운다. 그리기 수는 그대로.
## 뼈를 불리면 이 몸은 살이 다리·어깨 뼈에 묶여 있어 치마가 찢어졌다 → 정점을 배 가운데에서 공 모양으로 민다.
## 판 시작에 리그와 함께 만들어져 셰이더도 그때 준비된다.

const SHADER := preload("res://shaders/live3d_belly.gdshader")
const META := &"belly_mat"


static func apply(model: Node3D, d: Live3DHeroData) -> void:
	if model == null or d == null or d.belly_ball <= 0.0:
		return
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var src := mi.get_active_material(0) as BaseMaterial3D if mi.mesh else null
		if src == null or src.albedo_texture == null:
			continue
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("albedo_tex", src.albedo_texture)
		m.set_shader_parameter("rough", src.roughness)
		m.set_shader_parameter("spec", src.metallic_specular)
		mi.material_override = m
		model.set_meta(META, m)
		return


## v: 부푼 정도 (0 = 원래 몸, 1 = 다 부풂).
static func set_puff(model: Node3D, d: Live3DHeroData, v: float) -> void:
	var m := model.get_meta(META, null) as ShaderMaterial if model else null
	if m == null:
		return
	m.set_shader_parameter("puff", v)
	if v <= 0.0:
		return
	for f in model.find_children("*", "Skeleton3D", true, false):
		var sk := f as Skeleton3D
		var hips := sk.find_bone(&"Hips")
		var neck := sk.find_bone(&"neck")
		if hips < 0 or neck < 0:
			return
		var b := Basis.IDENTITY
		var n: Node = sk
		while n != null and n != model and n is Node3D:
			b = (n as Node3D).transform.basis * b
			n = n.get_parent()
		var inv := b.orthonormalized().inverse()
		var fwd := (inv * Vector3.BACK).normalized()  # 모델은 +Z를 본다
		var lo := sk.get_bone_global_pose(hips).origin
		var hi := sk.get_bone_global_pose(neck).origin
		var tall := lo.distance_to(hi)
		m.set_shader_parameter("front", fwd)
		m.set_shader_parameter("ball", tall * d.belly_ball)
		m.set_shader_parameter("mid", lo.lerp(hi, d.belly_at.x) + fwd * tall * d.belly_at.y)
		return
