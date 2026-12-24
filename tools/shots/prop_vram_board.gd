extends SceneTree
## 소품 그림(칼·창·나팔) 폰용 압축 전후 (12-24): 같은 몸·같은 자세를 원본 jpg와 ETC2 것으로 찍어 나란히.
## 창 모드: godot --path . -s res://tools/shots/prop_vram_board.gd -- <출력 폴더>
## 줄 = 적, 칸 = 자세마다 [원본 | 압축 | 차이 ×8]. 게임이 그리는 화면 크기 그대로 (판 위에서는 이보다 작게 보인다).
## 수치: PSNR, 가장 큰 차이. '잡음' = 원본을 두 번 찍은 차이.

const Rig := preload("res://scripts/art/live3d/live3d_rig.gd")
const WHO := ["ny_twin_blade", "ny_fire_warrior", "my_raid_warrior", "silla_elite_captain", "tsushima_elite_captain", "yodong_elite_captain", "yodong_horn"]
const POSES := [["idle", 0.3, Vector2(0.3, 1.0)], ["attack", 0.35, Vector2(-1.0, 0.4)], ["shout", 0.9, Vector2(0.6, 1.0)]]
const PROPS := "res://assets/live3d/props/"

var _made := {}


func _initialize() -> void:
	_run()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	for id: String in WHO:
		if not ResourceLoader.exists("res://data/live3d/%s.tres" % id):
			print("[prop] 없음 ", id)
			continue
		var d := load("res://data/live3d/%s.tres" % id) as Live3DHeroData
		var a := await _shots(d, "orig")
		var a2 := await _shots(d, "orig")
		var b := await _shots(d, "etc2")
		if a.is_empty():
			continue
		var s: Vector2i = a[0].get_size()
		var board := Image.create(s.x * 3 * POSES.size(), s.y, false, Image.FORMAT_RGBA8)
		board.fill(Color(0.42, 0.44, 0.42))
		for i in POSES.size():
			board.blend_rect(a[i], Rect2i(Vector2i.ZERO, s), Vector2i(s.x * 3 * i, 0))
			board.blend_rect(b[i], Rect2i(Vector2i.ZERO, s), Vector2i(s.x * (3 * i + 1), 0))
			board.blit_rect(_diff(a[i], b[i]), Rect2i(Vector2i.ZERO, s), Vector2i(s.x * (3 * i + 2), 0))
			print("[prop] %s %s swapped %d psnr %.1f max %d | noise psnr %.1f" % [id, POSES[i][0], _swapped, _psnr(a[i], b[i]).x, int(_psnr(a[i], b[i]).y), _psnr(a[i], a2[i]).x])
		board.save_png("%s/%s.png" % [out, id])
	quit()


var _swapped := 0


func _shots(d: Live3DHeroData, kind: String) -> Array:
	var out: Array = []
	var model: Node3D = Rig.load_model(d.model_path)
	if model == null:
		return out
	_swapped = _swap(model, kind)
	var r: Node = Rig.new()
	root.add_child(r)
	r.setup(d, {}, model)
	for p: Array in POSES:
		r.play_body(p[0] if not d.clip(p[0]).is_empty() else "idle", false, p[1], 0.0)
		r.set_facing(p[2], 100.0)
		for i in 5:
			await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = r.viewport.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		out.append(img)
	r.queue_free()
	await process_frame
	return out


## 소품 그림만 바꿔 끼운다. 바꾼 칸 수.
func _swap(model: Node, kind: String) -> int:
	var n := 0
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var m := mi.get_active_material(s) as BaseMaterial3D
			if m == null:
				continue
			var c: BaseMaterial3D = null
			for t in BaseMaterial3D.TEXTURE_MAX:
				var tex := m.get_texture(t)
				if tex and tex.resource_path.begins_with(PROPS):
					if c == null:
						c = m.duplicate()
					c.set_texture(t, _tex(tex.resource_path, kind))
					n += 1
			if c:
				mi.set_surface_override_material(s, c)
	return n


func _tex(path: String, kind: String) -> Texture2D:
	var key := kind + path
	if not _made.has(key):
		var img: Image
		if kind == "orig":
			img = Image.load_from_file(ProjectSettings.globalize_path(path))
			img.generate_mipmaps()
		else:
			var cfg := ConfigFile.new()
			cfg.load(path + ".import")
			img = _ctex(str(cfg.get_value("remap", "path.etc2")))
			img.decompress()
		_made[key] = ImageTexture.create_from_image(img)
	return _made[key]


## .ctex 파일을 바로 읽는다 (그래픽 카드를 거치면 PC에서는 ETC2가 깨진 값으로 돌아온다).
func _ctex(path: String) -> Image:
	var f := FileAccess.open(path, FileAccess.READ)
	f.seek(36)  # "GST2" 머리
	f.get_32()
	var w := f.get_16()
	var h := f.get_16()
	var mips := f.get_32()
	var fmt := f.get_32()
	print("[prop] ctex %s %dx%d mips %d format %d" % [path.get_file(), w, h, mips, fmt])
	return Image.create_from_data(w, h, mips > 0, fmt as Image.Format, f.get_buffer(f.get_length() - f.get_position()))


func _diff(a: Image, b: Image) -> Image:
	var o := Image.create(a.get_width(), a.get_height(), false, Image.FORMAT_RGBA8)
	for y in a.get_height():
		for x in a.get_width():
			var p := a.get_pixel(x, y)
			var q := b.get_pixel(x, y)
			o.set_pixel(x, y, Color(minf(absf(p.r - q.r) * 8.0, 1.0), minf(absf(p.g - q.g) * 8.0, 1.0), minf(absf(p.b - q.b) * 8.0, 1.0), 1.0))
	return o


## [PSNR dB, 가장 큰 차이 0~255] (몸이 있는 칸만).
func _psnr(a: Image, b: Image) -> Vector2:
	var se := 0.0
	var n := 0
	var top := 0.0
	for y in a.get_height():
		for x in a.get_width():
			var p := a.get_pixel(x, y)
			var q := b.get_pixel(x, y)
			if p.a < 0.05 and q.a < 0.05:
				continue
			for e: float in [p.r - q.r, p.g - q.g, p.b - q.b]:
				se += e * e
				top = maxf(top, absf(e))
				n += 1
	return Vector2(99.0 if se == 0.0 else 10.0 * log(float(n) / se) / log(10.0), top * 255.0)
