extends SceneTree
## 이미 가공한 3D 모델(model.scn)에서 손에 든 것(총)만 떼어 소품 장면으로 (12-29: 등총이 옷과 한 그물인 총대장에게 총병 중장의 총을 쥐인다).
## 새 그림 없음: 재질은 그 모델 것(material.tres)을 그대로 가리킨다. 소품의 원점 = 쥐는 자리, +Y = 총구 쪽, +Z = side 쪽.
##   godot --headless --path . -s res://tools/live3d/hold_prop.gd -- <작업 JSON "hold_prop"이 있는 이름>
## 작업의 "hold_prop": {"out": "res://assets/live3d/props/matchlock.scn", "boxes": [캡슐…], "grow", "at", "to", "side", "close": 틈 붙이기} (RigidWeapon 꼴, 메시 좌표 m)
## 쥐일 쪽의 "prop" pos·rot은 --hold=<이름>:<뼈>:<at x,y,z>:<to x,y,z>:<side x,y,z>를 주면 셈해 적어 준다 (메시 좌표 → 뼈 좌표).

const JOIN := -0.03  # 이은 자리가 겹치는 길이 (m)
const RW := preload("res://tools/bake/rigid_weapon.gd")


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--hold="):
			_place(a.trim_prefix("--hold=").split(":"))
			continue
		var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/bake/jobs/%s.json" % a))
		_cut(a, job["hold_prop"])
	quit()


func _cut(n: String, cfg: Dictionary) -> void:
	var model := (load("res://assets/live3d/%s/model.scn" % n) as PackedScene).instantiate()
	var mi := model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var a := mi.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var sel := RW.select(v, idx, cfg["boxes"], float(cfg.get("grow", 0.0)))
	var back := frame(_v(cfg["at"]), _v(cfg["to"]), _v(cfg["side"])).affine_inverse()
	var at := PackedVector3Array()
	for p in v:
		at.append(back * p)
	if cfg.get("close", false):
		_close(at, idx, sel)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tris := 0
	for t in range(0, idx.size() - 2, 3):
		if not (sel[idx[t]] and sel[idx[t + 1]] and sel[idx[t + 2]]):
			continue
		tris += 1
		for q in 3:
			var i := idx[t + q]
			st.set_normal(back.basis * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array)[i])
			st.set_uv((a[Mesh.ARRAY_TEX_UV] as PackedVector2Array)[i])
			st.add_vertex(at[i])
	st.index()
	st.generate_tangents()
	var out := MeshInstance3D.new()
	out.name = String(cfg["out"]).get_file().get_basename()
	out.mesh = st.commit()
	out.mesh.surface_set_material(0, load("res://assets/live3d/%s/material.tres" % n))
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ps := PackedScene.new()
	ps.pack(out)
	print("HOLD %s tris=%d save=%d" % [cfg["out"], tris, ResourceSaver.save(ps, cfg["out"], ResourceSaver.FLAG_COMPRESS)])
	out.free()
	model.free()


## 손가락을 뺀 자리의 틈을 붙인다: 쥐는 자리(y = 0) 위쪽을 아래쪽 끝까지 당기고, 이은 자리를 다시 원점으로.
func _close(at: PackedVector3Array, idx: PackedInt32Array, sel: PackedByteArray) -> void:
	var low := -INF
	var high := INF
	for t in range(0, idx.size() - 2, 3):
		var tri := [idx[t], idx[t + 1], idx[t + 2]]
		if tri.all(func(i: int) -> bool: return sel[i] == 1):
			for i: int in tri:
				if at[i].y < 0.0:
					low = maxf(low, at[i].y)
				else:
					high = minf(high, at[i].y)
	print("CLOSE 틈 %.3f" % (high - low))
	for i in at.size():
		at[i].y += -low if at[i].y < 0.0 else JOIN - high


func _place(p: PackedStringArray) -> void:
	var model := (load("res://assets/live3d/%s/model.scn" % p[0]) as PackedScene).instantiate()
	var mi := model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var bind := RW.bind_index(mi.skin, mi.get_node(mi.skeleton) as Skeleton3D, p[1])
	var at := mi.skin.get_bind_pose(bind) * frame(_c(p[2]), _c(p[3]), _c(p[4]))
	var r := at.basis.orthonormalized().get_euler() * 180.0 / PI
	print("PLACE %s %s pos=%s rot=%s scale=%s" % [p[0], p[1], at.origin.snappedf(0.0001), r.snappedf(0.1), at.basis.get_scale()])
	model.free()


## 쥐는 자리 at에서 총구 to 쪽이 +Y, side(에서 총구 쪽을 뺀 것)가 +Z인 틀.
static func frame(at: Vector3, to: Vector3, side: Vector3) -> Transform3D:
	var y := (to - at).normalized()
	var z := (side - y * side.dot(y)).normalized()
	return Transform3D(Basis(y.cross(z), y, z), at)


static func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


static func _c(s: String) -> Vector3:
	var p := s.split_floats(",")
	return Vector3(p[0], p[1], p[2])
