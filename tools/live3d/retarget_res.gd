extends SceneTree
## 다른 뼈대로 옮겨 둔 동작(.res)을 이 모델 뼈대로 다시 옮긴다 (12-15: 명량 정예 my_raid_warrior의 외침이
## waegun_elite 뼈대(Armature)용 web_swordshout.res를 그대로 빌려 웹 뼈대(SmartRigArmature) 몸이 안 움직였다).
## 원본 뼈대 = 그 .res를 만든 모델 (트랙의 뼈 이름·기본 자세 기준). 결과: assets/live3d/<영웅>/anims/<.res 이름>.
## godot --headless --path . -s res://tools/live3d/retarget_res.gd -- <영웅> <원본 뼈대 모델 .glb/.scn> <동작 .res>

const Retarget := preload("res://tools/live3d/retarget_clip.gd")
const Pack := preload("res://tools/live3d/pack_model.gd")


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var hero: String = a[0]
	var src_root: Node = (load(a[1]) as PackedScene).instantiate()
	var dst_root: Node = (load("res://assets/live3d/%s/model.scn" % hero) as PackedScene).instantiate()
	var src := src_root.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var dst := dst_root.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var anim := (load(a[2]) as Animation).duplicate(true) as Animation
	var out := Retarget.retarget(anim, String(src_root.get_path_to(src)), src, Retarget._model_xf(src_root, src), dst,
		Retarget._model_xf(dst_root, dst), 30.0, true)
	Pack._repath(out, String(dst_root.get_path_to(dst)))  # 웹 뼈대는 SmartRigArmature/Skeleton3D
	var path := "res://assets/live3d/%s/anims/%s" % [hero, String(a[2]).get_file()]
	var err := ResourceSaver.save(out, path, ResourceSaver.FLAG_COMPRESS)
	print("RETARGET ", path, " ", err, " tracks ", out.get_track_count(), " len ", out.length)
	src_root.free()
	dst_root.free()
	quit(0 if err == OK else 1)
