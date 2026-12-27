extends RefCounted
## 재기 전용: 지금 캐시에 살아 있는 자료를 폴더별로 (적장 사냥에서 앞 적장의 그림이 남나, 12-27).
## 줄: [held] step n 그림 a장 b MB (빼고 남은 폴더 큰 것부터) · 장면·동작 c개 | 폴더=MB …

static var _paths := PackedStringArray()


static func report(step: int) -> void:
	if _paths.is_empty():
		_walk("res://assets")
		_walk("res://data")
	var by := {}
	var mb := 0.0
	var pics := 0
	var others := {}
	for p in _paths:
		if not ResourceLoader.has_cached(p):
			continue
		var r := ResourceLoader.get_cached_ref(p)
		var dir := "/".join(p.trim_prefix("res://").get_base_dir().split("/").slice(0, 5))
		if r is Texture2D:
			var m := (r as Texture2D).get_width() * (r as Texture2D).get_height() * 4 / 1048576.0
			by[dir] = float(by.get(dir, 0.0)) + m
			mb += m
			pics += 1
		else:
			others[dir] = int(others.get(dir, 0)) + 1
	print("[held] step %d 그림 %d장 %.0fMB(안 줄인 크기) | %s" % [step, pics, mb, _top(by)])
	print("[held] step %d 자료 | %s" % [step, _top(others)])


static func _top(d: Dictionary) -> String:
	var ks := d.keys()
	ks.sort_custom(func(a: String, b: String) -> bool: return d[a] > d[b])
	var out := PackedStringArray()
	for k: String in ks.slice(0, 26):
		out.append("%s=%.0f" % [k, d[k]])
	return " ".join(out)


static func _walk(dir: String) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() in ["png", "webp", "jpg", "tres", "res", "scn", "tscn", "glb", "ogg", "wav"]:
			_paths.append(dir + "/" + f)
	for s in DirAccess.get_directories_at(dir):
		_walk(dir + "/" + s)
