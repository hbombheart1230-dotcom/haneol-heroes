extends SceneTree
## 이미 담은 시트의 몇 동작만 새 격자 그림으로 바꿔 담는다 (widen_packed.py의 끝 단계). 다른 동작의 PNG와 자리는 글자 하나 바뀌지 않는다.
##   godot --headless --path . -s res://tools/bake/pack_anims.gd -- <시트>...    (assets/sprites/<시트>_cut/<동작>.png → <시트>)

const PackSheets := preload("res://tools/art/pack_sheets.gd")


func _initialize() -> void:
	for name in OS.get_cmdline_user_args():
		_swap(name)
	quit()


func _swap(name: String) -> void:
	var path := "res://assets/sprites/%s/%s.tres" % [name, name]
	var text := FileAccess.get_file_as_string(path)
	var keys := _strings(_line(text, "anim_names"))
	var regs := RegEx.create_from_string("PackedInt32Array\\([^)]*\\)").search_all(_line(text, "packed_regions")).map(func(m: RegExMatch) -> String: return m.get_string())
	var cells := _ints(_line(text, "cell_sizes"))
	var frames := _ints(_line(text, "frame_counts"))
	var pad := int(_line(text, "packed_pad"))
	for i in keys.size():
		var src := "res://assets/sprites/%s_cut/%s.png" % [name, keys[i]]
		if not FileAccess.file_exists(src):
			continue
		var img := Image.load_from_file(ProjectSettings.globalize_path(src))
		img.convert(Image.FORMAT_RGBA8)
		var cell := img.get_height() / 8
		var out: Array = PackSheets.pack_image(img, cell, 8, frames[i], pad)
		var png := ProjectSettings.globalize_path("res://assets/sprites/%s/%s.png" % [name, keys[i]])
		var was := Image.load_from_file(png)
		(out[0] as Image).save_png(png)
		regs[i] = "PackedInt32Array(%s)" % ", ".join(Array(out[1]).map(func(v: int) -> String: return str(v)))
		cells[i] = cell
		print("[pack] %s %s 칸 %d, 그림 %.2f → %.2fMB (RGBA8)" % [name, keys[i], cell, was.get_width() * was.get_height() * 4 / 1048576.0,
			out[0].get_width() * out[0].get_height() * 4 / 1048576.0])
	text = text.replace(_line(text, "packed_regions"), "Array[PackedInt32Array]([%s])" % ", ".join(regs))
	text = text.replace("cell_sizes = " + _line(text, "cell_sizes"), "cell_sizes = PackedInt32Array(%s)" % ", ".join(cells.map(func(v: int) -> String: return str(v))))
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


static func _line(text: String, key: String) -> String:
	return RegEx.create_from_string("(?m)^%s = ([^\\r\\n]*)" % key).search(text).get_string(1)


static func _strings(s: String) -> Array:
	return RegEx.create_from_string("\"([^\"]+)\"").search_all(s).map(func(m: RegExMatch) -> String: return m.get_string(1))


static func _ints(s: String) -> Array:
	return RegEx.create_from_string("-?\\d+").search_all(s.get_slice("(", 1)).map(func(m: RegExMatch) -> int: return int(m.get_string()))
