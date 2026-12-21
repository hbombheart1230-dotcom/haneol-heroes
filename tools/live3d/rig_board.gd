extends SceneTree
## 실시간 3D 적 모델 판 (12-22 기마 말 얹기 확인): 모델만 세워 동작마다 몇 칸 × 방향 몇 개를 한 장으로 (수묵 셰이더 없이, 모양 확인용).
## 창 모드(GPU): godot --path . -s res://tools/live3d/rig_board.gd -- <출력.png> <live3d 설정 id> [동작 키+…] [방향 도+…] (쉼표는 capture.yml이 거절)
## 사진기는 굽기·리그와 같은 쿼터뷰 (cam_pos → cam_target, 정사영 ortho_size). 줄 = 동작×방향, 칸 = 시간.

const COLS := 6
const PX := 320


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out := a[0]
	var d := load("res://data/live3d/%s.tres" % a[1]) as Live3DHeroData
	var keys := (a[2] if a.size() > 2 else "idle+run+attack+hit+death").split("+")
	var yaws := (a[3] if a.size() > 3 else "90+30+-150").split("+")
	var vp := SubViewport.new()
	vp.size = Vector2i(PX, PX)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = d.ortho_size * 1.15
	cam.transform = Transform3D(Basis.looking_at(d.cam_target - d.cam_pos, Vector3.UP), d.cam_pos)
	vp.add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	vp.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.6, 0.55)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.9, 0.88, 0.85)
	env.environment.ambient_light_energy = 0.7
	vp.add_child(env)
	var pivot := Node3D.new()
	vp.add_child(pivot)
	var model: Node3D = (load(d.model_path) as PackedScene).instantiate()
	pivot.add_child(model)
	var ap := AnimationPlayer.new()
	model.add_child(ap)
	var lib := AnimationLibrary.new()
	for k in keys:
		var c := d.clip(k)
		if not c.is_empty():
			lib.add_animation(k, load(String(c["file"])) as Animation)
	ap.add_animation_library(&"", lib)
	ap.root_node = ap.get_path_to(model)
	var rows := keys.size() * yaws.size()
	var sheet := Image.create(PX * COLS, PX * rows, false, Image.FORMAT_RGBA8)
	var r := 0
	for k in keys:
		for y in yaws:
			pivot.rotation_degrees.y = float(y)
			if not lib.has_animation(k):
				r += 1
				continue
			var anim := lib.get_animation(k)
			for c in COLS:
				ap.play(k)
				ap.seek(anim.length * c / COLS, true)
				ap.pause()
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				var img := vp.get_texture().get_image()
				img.convert(Image.FORMAT_RGBA8)
				sheet.blit_rect(img, Rect2i(0, 0, PX, PX), Vector2i(c * PX, r * PX))
			r += 1
	sheet.save_png(out)
	print("[board] %s rows %d → %s" % [a[1], rows, out])
	quit()
