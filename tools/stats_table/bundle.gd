extends SceneTree
## 수치 관리표 묶기 (tools/stats_table/README.md): parts/*.json (판마다 하나) → stats.json + 그것을 읽는 index.html.
## 쓰는 법: godot --headless --path <아무 판> --script <이 파일> -- parts=<폴더> tpl=<viewer.html> out=<폴더>



const COPY := ["calc.js", "growth.js", "feel.js", "evidence.js", "heropower.js", "enemymore.js", "stages.js", "compare.html", "roster.js", "roster.html"]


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
	var files: Array = Array(d.get_files())
	# 판 이름 자연 순서 (v18 < v18.1): 확장자 떼고 비교 — 그냥 sort면 "v18.1.json" < "v18.json"이라 18.1이 마지막(기본 판)이 안 된다.
	files.sort_custom(func(x: String, y: String) -> bool: return x.get_basename().naturalnocasecmp_to(y.get_basename()) < 0)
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
	# 페이지는 데이터를 안에 넣지 않고 같은 폴더 stats.json을 fetch로 읽는다 (게시할 때 files로 함께 올림).
	var tpl := FileAccess.get_file_as_string(a.get("tpl", ""))
	if tpl.is_empty():
		push_error("stats_table: template missing")
		quit(1)
		return
	_write(out_dir + "/index.html", tpl)
	# 같은 폴더의 공용 계산·비교 페이지도 함께 (게시할 때 index.html·stats.json과 같이 올림).
	var here: String = String(a.get("tpl", "")).get_base_dir()
	for extra in COPY:
		var body := FileAccess.get_file_as_string(here + "/" + extra)
		if not body.is_empty():
			_write(out_dir + "/" + extra, body)
	print("stats_table: bundled %s → %s/index.html" % [order, out_dir])
	quit(0)


func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("stats_table: cannot write %s" % path)
		return
	f.store_string(text)
	f.close()
