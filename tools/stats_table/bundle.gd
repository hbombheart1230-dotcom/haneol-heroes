extends SceneTree
## 수치 관리표 묶기 (tools/stats_table/README.md): parts/*.json (판마다 하나) → stats.json + 혼자 열리는 index.html.
## 쓰는 법: godot --headless --path <아무 판> --script <이 파일> -- parts=<폴더> tpl=<viewer.html> out=<폴더>

const MARK := "/*__STATS__*/null"


func _init() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		var i := s.find("=")
		if i > 0:
			a[s.substr(0, i)] = s.substr(i + 1)
	var parts_dir: String = a.get("parts", "")
	var versions := {}
	var order: Array = []
	var d := DirAccess.open(parts_dir)
	if d == null:
		push_error("stats_table: no parts dir %s" % parts_dir)
		quit(1)
		return
	var files := d.get_files()
	files.sort()
	for f in files:
		if not f.ends_with(".json"):
			continue
		var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(parts_dir + "/" + f))
		if doc is Dictionary:
			versions[f.get_basename()] = doc
			order.append(f.get_basename())
	var all := {"order": order, "versions": versions, "bundled": Time.get_datetime_string_from_system(true)}
	var text := JSON.stringify(all, "", false)
	var out_dir: String = a.get("out", parts_dir.get_base_dir())
	_write(out_dir + "/stats.json", text)
	var tpl := FileAccess.get_file_as_string(a.get("tpl", ""))
	if not tpl.contains(MARK):
		push_error("stats_table: template mark missing")
		quit(1)
		return
	_write(out_dir + "/index.html", tpl.replace(MARK, text.replace("</", "<\\/")))
	print("stats_table: bundled %s → %s/index.html" % [order, out_dir])
	quit(0)


func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("stats_table: cannot write %s" % path)
		return
	f.store_string(text)
	f.close()
