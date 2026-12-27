extends SceneTree
## 효과 볼륨 여러 판을 capture 한 번에: 판마다 Godot을 따로 띄운다 (docs/fx_volume.md). 결과 줄은 이 로그에 "@@ <판>" 뒤로 모인다.
## godot ... -s res://tools/fx_volume/fx_volume_batch.gd -- <출력 폴더> <판> [판 …]
##   판 = h:<영웅>:<칸>  (skill_gif HH_FXVOL)  |  e:<무대>:<적>:<mode>[:<기술 sub id>]  (boss_fx_board; 기술을 적으면 그것만, 시계 안 묶음)
## HH_BATCH_PARALLEL = 한꺼번에 (기본 3). 시계를 묶어 거절된 기술(BOSSFX_OLD_PICTURE)은 HH_BOARD_FREE=1로 하나씩 다시.

const KEEP := ["FXVOL", "FXFAR", "FXCARDS", "FXINFO", "FXMOVES", "FXMODE", "BOSSFX_OLD", "SKIP ", "SCRIPT ERROR", "Parse Error", "REWARD"]


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	var uid := FileAccess.get_file_as_string((get_script() as Script).resource_path + ".uid")  # 러너 가져오기가 만든 uid (커밋용)
	print("UID %s" % uid.strip_edges())
	var queue: Array = []
	for i in range(1, a.size()):
		if a[i] == "early":  # 판마다 맞는 순간 칸만 (boss_fx_board HH_BOARD_EARLY)
			OS.set_environment("HH_BOARD_EARLY", "1")
			continue
		if a[i].begins_with("u:"):  # u:<스크립트> = 러너 가져오기가 만든 uid를 찍음 (커밋용)
			print("UID %s %s" % [a[i].substr(2), FileAccess.get_file_as_string("res://" + a[i].substr(2) + ".uid").strip_edges()])
			continue
		queue.append({"job": a[i], "only": ""})
	var limit := int(OS.get_environment("HH_BATCH_PARALLEL")) if OS.get_environment("HH_BATCH_PARALLEL") != "" else 3
	var live: Array = []
	while not queue.is_empty() or not live.is_empty():
		while live.size() < limit and not queue.is_empty():
			live.append(_start(out, queue.pop_front()))
		await create_timer(2.0, true, false, true).timeout
		for r: Dictionary in live.duplicate():
			if OS.is_process_running(r["pid"]):
				continue
			live.erase(r)
			for name in _report(r):
				queue.append({"job": r["job"], "only": name})
	print("BATCH done")
	quit()


func _start(out: String, item: Dictionary) -> Dictionary:
	var p: PackedStringArray = String(item["job"]).split(":")
	var only: String = item["only"]
	var tag := "_".join(p) + ("_free_%d" % absi(only.hash()) if only != "" else "")
	if only == "" and p.size() > 4:
		only = p[4]
	var dir := out.path_join(tag)
	DirAccess.make_dir_recursive_absolute(dir)
	var log := dir.path_join("run.log")
	var args := PackedStringArray(["--path", ProjectSettings.globalize_path("res://"), "--rendering-driver", "opengl3",
		"--resolution", "360x640", "--fixed-fps", "60", "--log-file", log, "-s"])
	if p[0] == "h":
		args.append_array(["res://tools/shots/skill_gif.gd", "--", p[1], p[2], "6", "2.5", dir, "1.0"])
	else:
		args.append_array(["res://tools/shots/boss_fx_board.gd", "--", dir, p[1], "res://data/enemies/%s.tres" % p[2], p[3]])
	OS.set_environment("HH_BOARD_FREE", "1" if only != "" else "")
	OS.set_environment("HH_BOARD_ONLY", only)
	var pid := OS.create_process(OS.get_executable_path(), args)
	return {"pid": pid, "job": item["job"], "only": only, "tag": tag, "log": log, "t": Time.get_ticks_msec()}


## 그 판 로그에서 볼 줄만 옮기고, 다시 찍을 (거절된) 기술 이름을 돌려준다.
func _report(r: Dictionary) -> PackedStringArray:
	var again := PackedStringArray()
	print("@@ %s only=%s sec=%d rc=%d" % [r["tag"], r["only"], (Time.get_ticks_msec() - int(r["t"])) / 1000, OS.get_process_exit_code(r["pid"])])
	for line in FileAccess.get_file_as_string(r["log"]).split("\n"):
		for k: String in KEEP:
			if line.contains(k):
				print(line)
				break
		if r["only"] == "" and line.begins_with("BOSSFX_OLD_PICTURE "):
			var rest := line.substr(19)
			var cut := rest.find(": ")  # "<기술> <그림>: 까닭"
			if cut > 0:
				again.append(rest.substr(0, rest.rfind(" ", cut)))
	return again
