extends SceneTree
## 기술 그림 셰이더 겹 비교 (싸움 없이, 같은 바다 바닥에서): 위 줄 = 지금, 아래 줄 = layered 켬.
## 칸 = 수명 흐름 (나옴 → 절정 → 사라짐), 같은 그림·같은 시각. 프레임마다 찍어 gif도 만든다 (가장자리 흐름이 보이게).
## 위 줄 = 지금, 아래 줄 = 색 띠(안 나: VfxRamp, 영웅 띠는 <띠 .tres>, 없으면 겹만 = 안 가).
## godot --path . --resolution 1280x560 -s res://tools/shots/decal_layer_shot.gd -- <그림 SkillVfxData .tres> <출력 폴더> [칸 수=6] [띠 .tres]

const FLOOR := Color(0.13, 0.42, 0.47)  # 한산 바다 바닥 톤 (짐작값, 비교용)


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var d := load(args[0]) as SkillVfxData
	var out := args[1]
	var n := int(args[2]) if args.size() > 2 else 6
	var ramp := load(args[3]) as VfxRamp if args.size() > 3 else null
	var plain := d.duplicate() as SkillVfxData
	plain.ramp = null
	var tinted := d.duplicate() as SkillVfxData
	tinted.ramp = ramp
	DirAccess.make_dir_recursive_absolute(out)
	var bg := ColorRect.new()
	bg.color = FLOOR
	var vis := root.get_visible_rect().size  # 프로젝트 화면 늘이기 때문에 창 크기와 다르다
	bg.size = vis
	root.add_child(bg)
	var tile := vis.x / n
	var noise := NoiseTexture2D.new()
	noise.noise = FastNoiseLite.new()
	noise.seamless = true
	await noise.changed
	var sprites: Array[Sprite2D] = []
	for row in 2:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/ink_decal.gdshader")
		mat.set_shader_parameter("noise_tex", noise)
		mat.set_shader_parameter("layered", row == 1 and ramp == null)
		mat.set_shader_parameter("ramp_tex", VfxRamp.atlas())
		for c in n:
			var s := Sprite2D.new()
			s.texture = d.decal
			s.material = mat
			s.position = Vector2(tile * (c + 0.5), vis.y * (0.27 + 0.48 * row))
			s.scale = Vector2.ONE * (tile * 0.95 / maxf(d.decal.get_width(), 1.0))
			root.add_child(s)
			sprites.append(s)
	var frames := 48
	var lines: PackedStringArray = []
	for f in frames:
		for i in sprites.size():
			var c := i % n
			var k := clampf((float(c) + float(f) / frames) / n, 0.0, 0.999)  # 칸마다 수명 진행이 다르고, 프레임마다 조금씩 흐른다
			var appear := minf(k / 0.12, 1.0)
			var dd := plain if i < n else tinted
			sprites[i].modulate = dd.ink_color(1.0, (1.0 - k) * appear)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/f_%03d.png" % [out, f])
		lines.append("%d" % (f * 60))
		await process_frame
	FileAccess.open("%s/times.txt" % out, FileAccess.WRITE).store_string("\n".join(lines) + "\n")
	quit()
