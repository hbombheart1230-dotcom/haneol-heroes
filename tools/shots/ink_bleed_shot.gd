extends SceneTree
## 초충도 가장자리 먹 번짐 비교 캡처: 실제 main을 띄워 같은 순간(트리 멈춤)에 비네트 값만 바꿔 여러 장 찍는다.
## godot --path . --resolution 720x1280 -s res://tools/shots/ink_bleed_shot.gd -- <out 폴더> <이름=진하기:번짐[:가장자리]> ...
##   예: off=0:0  soft1=0.35:0.5  soft3=0.65:0.5  strong3=0.95:0.9  vivid3=1.0:0.8:1.0
## 결과 줄: SHOT <이름> visible <bool> modulate <a> edge_px <가장자리 어두운 몫>

var main: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := Array(OS.get_cmdline_user_args())
	var out: String = args[0] if args.size() > 0 else OS.get_user_data_dir() + "/ink_bleed"
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.stage_picked = true
	GameSettings.stage_id = &"chochungdo"
	GameSettings.hero_id = &"shin_saimdang"
	GameSettings.tutorial_done = true
	GameSettings.tutorial_enabled = false
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.save_settings(GameSettings.settings_path)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 240:  # 4초: 첫 물결 적이 화면에 들어오게
		await process_frame
	var arena := main.get_node("Arena") as Arena
	paused = true
	for spec: String in args.slice(1):
		var name := spec.get_slice("=", 0)
		var v := spec.get_slice("=", 1).split(":")
		var reach := float(v[2]) if v.size() > 2 else 0.0
		arena.vignette.set_shape(float(v[1]), reach)
		arena.vignette.set_strength(float(v[0]))
		for i in 3:
			await process_frame
		var img := root.get_texture().get_image()
		img.save_png("%s/%s.png" % [out, name])
		print("SHOT %s visible %s modulate %.2f edge_dark %.3f" % [name, arena.vignette.visible, arena.vignette._rect.modulate.a, _edge_dark(img)])
	quit()


## 화면 가장자리 띠(폭 6%) 평균 밝기 / 가운데 평균 밝기 — 낮을수록 가장자리가 어둡다.
func _edge_dark(img: Image) -> float:
	var w := img.get_width()
	var h := img.get_height()
	var band := int(w * 0.06)
	var e := 0.0
	var n := 0
	for y in range(0, h, 8):
		for x in [band / 2, w - band / 2]:
			e += img.get_pixel(x, y).get_luminance()
			n += 1
	var c := 0.0
	var m := 0
	for y in range(h / 3, 2 * h / 3, 8):
		for x in range(w / 3, 2 * w / 3, 8):
			c += img.get_pixel(x, y).get_luminance()
			m += 1
	return (e / n) / maxf(c / m, 0.001)
