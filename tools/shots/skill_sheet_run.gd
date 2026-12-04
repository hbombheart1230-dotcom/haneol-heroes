extends SceneTree
## 평타·기술을 skill_gif.gd로 차례로 찍는다 (하위 Godot 과정). 숏폼 점수표·전후 클립용 (2026-12-04).
## 출력: <폴더>/<영웅>_<칸>_<단계>/f_*.png, <폴더>/draws.txt
## godot ... -s res://tools/shots/skill_sheet_run.gd -- <영웅 id> <출력 폴더>          (평타+기술 넷, 단계 0·9)
## godot ... -s res://tools/shots/skill_sheet_run.gd -- pairs <출력 폴더> <영웅:칸:단계> ...  (고른 것만)

const SLOTS := ["attack", "tap", "dash", "charge", "counter"]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[1]
	var jobs: Array = []
	if args[0] == "pairs":
		for i in range(2, args.size()):
			var p := args[i].split(":")
			jobs.append([p[0], p[1], int(p[2])])
	else:
		for level in [0, 9]:
			for slot: String in SLOTS:
				jobs.append([args[0], slot, level])
	DirAccess.make_dir_recursive_absolute(out)
	var report := FileAccess.open(out + "/draws.txt", FileAccess.WRITE)
	for j: Array in jobs:
		var hero: String = j[0]
		var slot: String = j[1]
		var level: int = j[2]
		var dir := "%s/%s_%s_%d" % [out, hero, slot, level]
		var plain := slot == "attack" or slot == "attacknear"  # attacknear = 둘레 적에게 평타만 (근접 영웅)
		OS.set_environment("HH_GIF_NO_CAST", "1" if plain else "0")
		OS.set_environment("HH_GIF_SPREAD", "1" if slot == "attack" else "0")
		var cast_slot := "tap" if plain else slot
		var secs := "2.4" if plain else "2.0"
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
