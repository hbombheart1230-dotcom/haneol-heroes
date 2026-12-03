extends SceneTree
## 세종 글자 입자 전/후 확대 비교: 위 줄 = 예전 draw_string, 아래 줄 = 구운 자모 칸 (SkillVfx와 같은 자리·크기), 입자 크기 48·60·87px.
## 4배로 키워 한 장 (선명도 확인). godot --path . --resolution 720x1280 -s res://tools/shots/glyph_compare.gd -- <출력 png>

const SIZES := [48.0, 60.0, 87.0]
const CHARS := "ㄱㄴㅅㅇㅎ"
const ZOOM := 4


func _initialize() -> void:
	_run()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0]
	var st := SkillVfx.strip()
	var cw := 110
	var sv := SubViewport.new()
	sv.size = Vector2i(cw * CHARS.length() * SIZES.size(), cw * 2)
	sv.transparent_bg = false
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	var bg := ColorRect.new()
	bg.color = Color(0.86, 0.78, 0.62)
	bg.size = Vector2(sv.size)
	sv.add_child(bg)
	var n := Node2D.new()
	n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sv.add_child(n)
	var col := Color(0.8, 0.5, 0.05)
	n.draw.connect(func() -> void:
		var x := 0
		for s: float in SIZES:
			for i in CHARS.length():
				var o := Vector2(x * cw + cw * 0.5, cw * 0.5)
				n.draw_string(UiStyle.TITLE_FONT, o + Vector2(-s * 0.5, s * 0.35), CHARS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, int(s), col)
				var c := s * st.cell_k
				n.draw_texture_rect_region(st.tex, Rect2(o + Vector2(-c * 0.5, cw - c * 0.5), Vector2(c, c)), st.region(CHARS[i]), col)
				x += 1)
	n.queue_redraw()
	for k in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := sv.get_texture().get_image()
	img.resize(img.get_width() * ZOOM, img.get_height() * ZOOM, Image.INTERPOLATE_NEAREST)
	img.save_png(out)
	quit()
