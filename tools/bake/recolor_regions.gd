class_name RecolorRegions
extends RefCounted
## 부위별 다시 칠하기 (12-09 사용자: "애들이 단일색이라는거야 다양한 색을써서 생동감 있게").
## Meshy Agent 텍스처는 거의 무채색이라 텍스처 색으로는 부위를 못 나눈다 → 뼈 무게로 나눈다.
## 굽기 전에 정점마다 가장 많이 붙은 뼈의 부위(머리·몸통·허리·다리·손과 무기)를 정점 색(COLOR)에 한 칸씩 적고,
## recolor_regions.gdshader가 부위마다 다른 한복 색을 원래 텍스처 밝기 위에 입힌다. 자세와 상관없이 같은 부위.
## 작업의 "recolor": {"regions": {"head", "coat", "armor", "belt", "legs", "hands"}, "armor_rough", "gain", "contrast", "mix", ...}
## 뼈 이름이 MeshyRig 표준이 아닐 때(Bone_0xx)는 쉬는 자세 높이로 고른다.

const HEAD := 0
const TORSO := 1
const BELT := 2
const LEGS := 3
const HANDS := 4


static func apply(model: Node, cfg: Dictionary) -> void:
	var shader := load("res://tools/bake/recolor_regions.gdshader") as Shader
	var reg: Dictionary = cfg.get("regions", {})
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var skel := m.get_node_or_null(m.skeleton) as Skeleton3D
		if skel and m.skin and m.mesh is ArrayMesh:
			_paint_regions(m, skel)
		for i in m.mesh.get_surface_count():
			var src := m.get_active_material(i) as BaseMaterial3D
			var mat := ShaderMaterial.new()
			mat.shader = shader
			if src and src.albedo_texture:
				mat.set_shader_parameter("albedo_tex", src.albedo_texture)
			if src and src.roughness_texture:
				mat.set_shader_parameter("rough_tex", src.roughness_texture)
				mat.set_shader_parameter("has_rough", true)
			for k in ["head", "coat", "armor", "belt", "legs", "hands"]:
				if reg.has(k):
					mat.set_shader_parameter("c_" + k, Color(reg[k]))
			mat.set_shader_parameter("armor_rough", float(cfg.get("armor_rough", 0.6)))
			mat.set_shader_parameter("highlight", float(cfg.get("highlight", 0.55)))
			mat.set_shader_parameter("shadow_hue", float(cfg.get("shadow_hue", 0.0)))
			mat.set_shader_parameter("mix_amount", float(cfg.get("mix", 0.9)))
			mat.set_shader_parameter("contrast", float(cfg.get("contrast", 1.15)))
			mat.set_shader_parameter("gain", float(cfg.get("gain", 1.8)))
			mat.set_shader_parameter("roughness_v", float(cfg.get("roughness", 0.65)))
			mat.set_shader_parameter("specular_v", float(cfg.get("specular", 0.25)))
			m.set_surface_override_material(i, mat)


## 뼈 → 부위. 이름이 있으면 이름, 없으면 쉬는 자세 높이 (발 0 ~ 머리 1).
static func bone_regions(skel: Skeleton3D) -> PackedInt32Array:
	var n := skel.get_bone_count()
	var ys := PackedFloat32Array()
	ys.resize(n)
	for b in n:
		ys[b] = skel.get_bone_global_rest(b).origin.y
	var lo := ys[0]
	var hi := ys[0]
	for y in ys:
		lo = minf(lo, y)
		hi = maxf(hi, y)
	var hip := skel.find_bone("Hips")
	var hip_t := (ys[hip] - lo) / maxf(hi - lo, 0.001) if hip >= 0 else 0.5
	var out := PackedInt32Array()
	out.resize(n)
	for b in n:
		out[b] = region_of(skel.get_bone_name(b), (ys[b] - lo) / maxf(hi - lo, 0.001), hip_t)
	return out


static func region_of(bone: String, t: float, hip_t: float) -> int:
	var nm := bone.to_lower()
	if "hand" in nm or "thumb" in nm or "index" in nm or "middle" in nm or "ring" in nm or "pinky" in nm:
		return HANDS
	if "head" in nm or "neck" in nm:
		return HEAD
	if "arm" in nm or "shoulder" in nm or "spine" in nm:
		return TORSO
	if nm == "hips":
		return BELT
	if "leg" in nm or "foot" in nm or "toe" in nm:
		return LEGS
	# 이름 없는 뼈 (Bone_0xx: 옷자락·머리 장식·꼬리): 높이로
	if t > 0.86:
		return HEAD
	if t > hip_t + 0.08:
		return TORSO
	if t > hip_t - 0.08:
		return BELT
	return LEGS


static func _paint_regions(m: MeshInstance3D, skel: Skeleton3D) -> void:
	var regions := bone_regions(skel)
	var skin := m.skin
	var bind_region := PackedInt32Array()
	bind_region.resize(skin.get_bind_count())
	for i in skin.get_bind_count():
		var b := skin.get_bind_bone(i)
		if b < 0:
			b = skel.find_bone(skin.get_bind_name(i))
		bind_region[i] = regions[b] if b >= 0 else TORSO
	var src := m.mesh as ArrayMesh
	var out := ArrayMesh.new()
	for s in src.get_surface_count():
		var arrays := src.surface_get_arrays(s)
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var per := bones.size() / maxi(verts.size(), 1)
		var cols := PackedColorArray()
		cols.resize(verts.size())
		for v in verts.size():
			var w := [0.0, 0.0, 0.0, 0.0, 0.0]
			for k in per:
				var bi := bones[v * per + k]
				if bi < bind_region.size():
					w[bind_region[bi]] += weights[v * per + k]
			cols[v] = Color(w[HEAD], w[TORSO], w[BELT], w[LEGS])  # 손·무기 = 1 - 합
		arrays[Mesh.ARRAY_COLOR] = cols
		var flags := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0
		out.add_surface_from_arrays(src.surface_get_primitive_type(s), arrays, [], {}, flags)
		out.surface_set_material(s, src.surface_get_material(s))
	m.mesh = out
