class_name AccentPart
extends RefCounted
## 굽기 포인트 색 (적 흐림 연구 B, 메인 12-07): 모델의 한 부분(무기 끝·투구 장식)만 포인트 색으로 칠한다.
## 작업의 "accent": {"boxes": [[x0,y0,z0,x1,y1,z1] 또는 캡슐 7개], "color": "#rrggbb", "mix": 0.85}
## 상자는 RigidWeapon과 같은 메시 좌표(m, 쉬는 자세). 상자 안 꼭짓점의 COLOR.r = 1 → accent.gdshader가 그 자리만 바꾼다.
## 빨강은 쓰지 않는다 (예고 전용).

const SHADER := preload("res://tools/bake/accent.gdshader")


## 모델의 모든 메시에 적용. 칠한 꼭짓점 수.
static func apply(model: Node, cfg: Dictionary) -> int:
	var boxes: Array = cfg.get("boxes", [])
	var col := Color(String(cfg.get("color", "#4060ff")))
	var total := 0
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		var src := mi.mesh as ArrayMesh
		if src == null:
			continue
		var out := ArrayMesh.new()
		for s in src.get_surface_count():
			var arr := src.surface_get_arrays(s)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var cols := PackedColorArray()
			cols.resize(verts.size())
			for i in verts.size():
				var on := RigidWeapon.inside(verts[i], boxes)
				cols[i] = Color(1, 1, 1, 1) if on else Color(0, 0, 0, 1)
				total += int(on)
			arr[Mesh.ARRAY_COLOR] = cols
			var bones: Variant = arr[Mesh.ARRAY_BONES]
			var eight: bool = bones is PackedInt32Array and (bones as PackedInt32Array).size() == verts.size() * 8
			out.add_surface_from_arrays(src.surface_get_primitive_type(s), arr, [], {},
				Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if eight else 0)
			var base := src.surface_get_material(s) as BaseMaterial3D
			var mat := ShaderMaterial.new()
			mat.shader = SHADER
			if base and base.albedo_texture:
				mat.set_shader_parameter("albedo_tex", base.albedo_texture)
			mat.set_shader_parameter("accent", col)
			mat.set_shader_parameter("accent_mix", float(cfg.get("mix", 0.85)))
			out.surface_set_material(s, mat)
		mi.mesh = out
	return total
