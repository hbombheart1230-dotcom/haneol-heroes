extends SceneTree
## 빛 번짐 탐침 (연구 12-13): gl_compatibility 2D에서 WorldEnvironment glow가 실제로 번지는지. 어두운 바탕에 흰 네모 하나,
## 빛 끔 / 켬(문턱 0, 더하기, 세게) / 켬 + use_hdr_2d 셋을 찍고 네모 바깥 띠의 밝기 평균을 낸다 (번지면 커짐).
## godot --path . --resolution 330x587 -s res://tools/shots/glow_probe.gd -- <출력 폴더>
## 결과 줄: GLOWPROBE <mode> ring_mean <0~1> draws <n>


func _initialize() -> void:
	_run()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "user://"
	DirAccess.make_dir_recursive_absolute(out)
	var bg := ColorRect.new()
	bg.color = Color(0.1, 0.1, 0.12)
	bg.size = Vector2(330, 587)
	root.add_child(bg)
	var sq := ColorRect.new()
	sq.color = Color(1, 1, 1)
	sq.position = Vector2(140, 270)
	sq.size = Vector2(50, 50)
	root.add_child(sq)
	for mode in ["off", "on", "on_hdr"]:
		var w: WorldEnvironment = null
		if mode != "off":
			var env := Environment.new()
			env.background_mode = Environment.BG_CANVAS
			env.glow_enabled = true
			env.glow_intensity = 2.0
			env.glow_strength = 1.5
			env.glow_bloom = 0.5
			env.glow_hdr_threshold = 0.0
			env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
			w = WorldEnvironment.new()
			w.environment = env
			root.add_child(w)
		root.use_hdr_2d = mode == "on_hdr"
		for i in 20:
			await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_png(out.path_join("glow_%s.png" % mode))
		var s := 0.0
		var n := 0
		for y in range(250, 340, 2):
			for x in range(120, 210, 2):
				if x >= 138 and x < 192 and y >= 268 and y < 322:
					continue
				s += img.get_pixel(x, y).get_luminance()
				n += 1
		print("GLOWPROBE %s ring_mean %.3f draws %d" % [mode, s / maxi(n, 1),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		if w:
			w.queue_free()
			await process_frame
	quit()
