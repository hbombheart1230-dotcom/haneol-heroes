extends SceneTree
## 영웅 하나의 평타·기술 4개를 skill_gif.gd로 차례로 찍는다 (하위 Godot 과정, 4단계 그림 0과 9 둘 다).
## 숏폼 점수표용 (2026-12-04). 출력: <폴더>/<영웅>_<칸>_<단계>/f_*.png, <폴더>/draws.txt
## godot --path . --resolution 720x1280 -s res://tools/shots/skill_sheet_run.gd -- <영웅 id> <출력 폴더>

const SLOTS := ["attack", "tap", "dash", "charge", "counter"]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var hero := args[0]
	var out := args[1]
	DirAccess.make_dir_recursive_absolute(out)
	var report := FileAccess.open(out + "/draws.txt", FileAccess.WRITE)
	for level in [0, 9]:
		for slot: String in SLOTS:
			var dir := "%s/%s_%s_%d" % [out, hero, slot, level]
			OS.set_environment("HH_GIF_NO_CAST", "1" if slot == "attack" else "0")
			OS.set_environment("HH_GIF_SPREAD", "1" if slot == "attack" else "0")
			var cast_slot := "tap" if slot == "attack" else slot
			var secs := "2.4" if slot == "attack" else "2.0"
			var lines: Array = []
			var a := PackedStringArray(["--path", ".", "--rendering-driver", "opengl3", "--resolution", "720x1280",
				"-s", "res://tools/shots/skill_gif.gd", "--", hero, cast_slot, str(level), secs, dir, "0.5"])
			var rc := OS.execute(OS.get_executable_path(), a, lines, true)
			var draws := "?"
			for l: String in lines:
				for row in l.split("\n"):
					if row.begins_with("SKILL draws"):
						draws = row
			report.store_line("%s %s %d rc=%d %s" % [hero, slot, level, rc, draws])
			report.flush()
	report.close()
	quit()
