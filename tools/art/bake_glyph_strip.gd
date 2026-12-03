extends SceneTree
## 세종 맞음 글자 입자(SkillVfx GLYPH)용 자모 그림 굽기: 게임 글꼴(UiStyle.TITLE_FONT)로 흰 글자를 칸마다 그려 png 한 장.
## 칸 가운데 = 입자 원점, 글자 자리는 SkillVfx의 draw_string과 같다 (왼쪽 -F/2, 기준선 +0.35F). 칸 = F × CELL_K.
## 입자는 크기 s일 때 칸을 s × CELL_K 정사각형으로 그린다 → 글자 모양·자리 같음. F는 입자 최대(약 87px)의 2배 이상.
## godot --path . --resolution 800x800 -s res://tools/art/bake_glyph_strip.gd -- <출력 png>

const CHARS := "ㄱㄴㄷㄹㅁㅂㅅㅇㅈㅊㅋㅌㅍㅎ"
const F := 192
const CELL_K := 1.5
const COLS := 4


func _initialize() -> void:
	_run()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0]
	var cell := int(F * CELL_K)
	var rows := ceili(CHARS.length() / float(COLS))
	var sv := SubViewport.new()
	sv.size = Vector2i(cell * COLS, cell * rows)
	sv.transparent_bg = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	var n := Node2D.new()
	sv.add_child(n)
	n.draw.connect(func() -> void:
		for i in CHARS.length():
			var c := Vector2((i % COLS) * cell + cell * 0.5, (i / COLS) * cell + cell * 0.5)
			n.draw_string(UiStyle.TITLE_FONT, c + Vector2(-F * 0.5, F * 0.35), CHARS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, F,
				Color.WHITE))
	n.queue_redraw()
	for k in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := sv.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	for y in img.get_height():  # 투명 바탕에 그리면 반투명 가장자리 rgb = 알파(곱해진 색) → 흰색으로 되돌림 (게임은 곧은 알파로 씀, 검토)
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.0:
				img.set_pixel(x, y, Color(1, 1, 1, c.a))
	img.save_png(out)
	print("GLYPH strip %s cell %d cols %d rows %d" % [out, cell, COLS, rows])
	quit()
