extends SceneTree
## 모든 메뉴 화면을 한국어·영어, 네 화면 크기(폰·폴드 바깥·폴드 안쪽·태블릿)로 찍는다 (12-24 메뉴 훑기).
## 화면 하나 = 판 하나 <언어>_<화면>.jpg (크기 넷을 나란히, 높이 960) + 재서 찾은 문제 findings.txt (UiProbe·MenuCheck)
## + 글마다 크기·대비 texts.tsv (tools/ui/text_sizes.gd).
## godot --path . --rendering-driver opengl3 -s res://tools/shots/menu_sweep.gd -- <출력 폴더> [ko+en] [화면 이름 앞부분, +로 | all] [one = 크기마다 따로 png]

const State := preload("res://tools/ui/menu_state.gd")
const Scenes := preload("res://tools/ui/menu_scenes.gd")
const Check := preload("res://tools/ui/menu_check.gd")
const Sizes := preload("res://tools/ui/text_sizes.gd")
const H := 960
const GAP := 14

var _lines := PackedStringArray()
var _texts := PackedStringArray([Sizes.HEAD])


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0] if a.size() > 0 else "user://"
	var langs: PackedStringArray = (a[1] if a.size() > 1 else "ko+en").split("+")
	var want: PackedStringArray = (a[2] if a.size() > 2 else "all").split("+")
	var one: bool = a.size() > 3 and a[3] == "one"
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(200, 200)
	await process_frame
	State.begin()
	for lang in langs:
		Loc.apply(lang)
		for id in Scenes.ids():
			if want[0] != "all" and not Array(want).any(func(w: String) -> bool: return id.begins_with(w)):
				continue
			var shots: Array[Image] = []
			for size_name: String in State.SIZES:
				var img := await _shoot(lang, id, size_name)
				if one:
					img.save_png(out.path_join("%s_%s_%s.png" % [lang, _file(id), size_name]))
				shots.append(img)
			board(shots).save_jpg(out.path_join("%s_%s.jpg" % [lang, _file(id)]), 0.88)
	Loc.apply(Loc.KO)
	State.end()
	FileAccess.open(out.path_join("findings.txt"), FileAccess.WRITE).store_string("\n".join(_lines) + "\n")
	FileAccess.open(out.path_join("texts.tsv"), FileAccess.WRITE).store_string("\n".join(_texts) + "\n")
	print("menu_sweep done ", _lines.size())
	quit()


func _file(id: String) -> String:
	return id.replace(":", "-")


func _shoot(lang: String, id: String, size_name: String) -> Image:
	var sv := SubViewport.new()
	sv.size = State.SIZES[size_name]
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	Scenes.make(id, sv)
	var log: Array[Dictionary] = await Check.capture(sv)
	for f in Check.run(log, Vector2(sv.size), Check.has_gear(sv)):
		_lines.append("%s | %s | %s | %s | %s | %s" % [f["kind"], lang, size_name, id, f["text"], f["detail"]])
	await RenderingServer.frame_post_draw
	var img := sv.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	_texts.append_array(Sizes.rows(log, img, lang, size_name, id))
	paused = false
	sv.free()
	return img


static func board(shots: Array[Image]) -> Image:
	var w := GAP
	for s in shots:
		s.resize(roundi(s.get_width() * float(H) / s.get_height()), H, Image.INTERPOLATE_LANCZOS)
		w += s.get_width() + GAP
	var b := Image.create(w, H, false, Image.FORMAT_RGB8)
	b.fill(Color(0.85, 0.85, 0.85))
	var x := GAP
	for s in shots:
		b.blit_rect(s, Rect2i(Vector2i.ZERO, s.get_size()), Vector2i(x, 0))
		x += s.get_width() + GAP
	return b
