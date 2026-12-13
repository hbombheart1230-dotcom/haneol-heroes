extends SceneTree
## (측정 가지 전용) 시트 PNG를 ASTC 4x4로 눌렀다 풀어 PNG로 남기고 크기·시간을 잰다 (수묵 선 블록 자국 보기).
## godot --headless --path . -s res://tools/art/astc_compare.gd -- <png 경로>... --out=<폴더>
## 결과 줄: ASTC {"png":…, "w":…, "h":…, "rgba_mib":…, "astc_mib":…, "compress_ms":…, "load_png_ms":…}


func _initialize() -> void:
	var out := "user://astc"
	var files: Array[String] = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		else:
			files.append(a)
	DirAccess.make_dir_recursive_absolute(out)
	for f in files:
		var t0 := Time.get_ticks_usec()
		var img := Image.load_from_file(f)
		var load_ms := (Time.get_ticks_usec() - t0) / 1000.0
		img.convert(Image.FORMAT_RGBA8)
		var rgba := img.get_data_size()
		var c := img.duplicate() as Image
		var t1 := Time.get_ticks_usec()
		var err := c.compress(Image.COMPRESS_ASTC, Image.COMPRESS_SOURCE_GENERIC, Image.ASTC_FORMAT_4x4)
		var comp_ms := (Time.get_ticks_usec() - t1) / 1000.0
		var astc := c.get_data_size()
		c.decompress()
		c.save_png(out.path_join(f.get_file().get_basename() + "_astc.png"))
		print("ASTC ", JSON.stringify({"png": f.get_file(), "err": err, "w": img.get_width(), "h": img.get_height(),
			"rgba_mib": snappedf(rgba / 1048576.0, 0.01), "astc_mib": snappedf(astc / 1048576.0, 0.01),
			"compress_ms": snappedf(comp_ms, 0.1), "load_png_ms": snappedf(load_ms, 0.1)}))
	quit()
