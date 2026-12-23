extends "res://tools/sim/pilsal_accident.gd"
## 큰 필살 동안 조각 수가 3D 모델에서 오는지 효과에서 오는지 (12-23 묵포공 8.5만 → 50~68만). 판·손은 pilsal_accident 그대로.
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/perf/live3d_prims_pilsal.gd -- <전장> <영웅> <know|mash>
## 결과 줄: L3PIL <프레임> total models rest [모델 목록] (0.25초마다) / L3PILMAX

const Prims := preload("res://tools/perf/live3d_prims.gd")
var _n := 0
var _most := [0, 0, 0]


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	await _scene(StringName(a[0]), StringName(a[1]), a[2], 1, 0, 1000)
	print("L3PILMAX %s total %d models %d rest %d" % [a[0], _most[0], _most[1], _most[2]])
	quit()


func _frame(_armed: bool) -> void:
	await RenderingServer.frame_post_draw
	_n += 1
	var list := Prims.rigs(root)
	var t := Prims.total()
	var m := Prims.rig_prims(list)
	_most = [maxi(_most[0], t), maxi(_most[1], m), maxi(_most[2], t - m)]
	if _n % 15 == 0:
		print("L3PIL %d total %d models %d rest %d %s" % [_n, t, m, t - m, list.map(func(r: Node) -> String:
			return r.data.model_path.get_base_dir().get_file())])
