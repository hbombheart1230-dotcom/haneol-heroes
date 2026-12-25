extends SceneTree
## 물건 사이 틈 목록 (PropGaps): godot --headless --path . -s res://tools/audit/prop_gaps_list.gd
## 줄: [prop-gap-item] 그림에 없는 물건(소품·표지·엄폐 돌)의 원, [prop-gap] 전장 | 구역 | 자리 | 틈 | 물건 둘 | 넘는 자리까지


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var rules: GDScript = load("res://tests/prop_gaps.gd")
	var arena := Arena.new()
	root.add_child(arena)
	var n := 0
	for f in DirAccess.get_files_at("res://data/stages"):
		var st := load("res://data/stages/" + f) as StageTheme if f.ends_with(".tres") else null
		if st == null:
			continue
		for row: Dictionary in rules.call("zones_of", st, arena):
			var found: Array = rules.call("gaps", row)
			print("[prop-gap-zone] %s | %s | 물건 %d | 틈 %d | 0~20 %d | 75~80 %d" % [f.get_basename(), row["title"], (row["circles"] as Array).size(), found.size(),
				(rules.call("gaps", row, 0.0, 20.0) as Array).size(), (rules.call("gaps", row, 75.0, 80.0) as Array).size()])
			for d: Dictionary in row["circles"]:
				if d["from"] != "그림":
					print("[prop-gap-item] %s | %s | %s %s" % [f.get_basename(), row["title"], d["from"], d["c"]])
			for g: Dictionary in found:
				n += 1
				print("[prop-gap] " + str(rules.call("line", f.get_basename(), str(row["title"]), g)))
	print("[prop-gap-total] %d" % n)
	quit()
