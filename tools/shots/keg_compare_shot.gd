extends SceneTree
## 화약통 전후 (사용자 12-08 "깨진 통 같고 물약 단지랑 구분이 안 된다"): 대마도 바닥 위에 물약 단지와 나란히.
## 위 줄 = 전 (한산 통·항아리 그림을 잘라 쓴 화약통), 아래 줄 = 후 (그을린 통 + 심지 + 금빛 불꽃·고리, 쉴 때 / 붙어 타는 중).
## godot --path . --resolution 720x1280 -s res://tools/shots/keg_compare_shot.gd -- <출력 폴더>

const JAR := preload("res://data/breakables/hansan_1592.tres")
const KEG := preload("res://data/stages/hazards/tsushima_keg.tres")
const OLD_TEX := preload("res://assets/props/hansan/barrels_jars.png")


func _initialize() -> void:
	_run()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	await process_frame
	var arena := ShotStage.backdrop(self, load("res://data/stages/tsushima_1419.tres"), true)
	var zoom := arena.scale.x
	var holder := Node2D.new()
	holder.scale = Vector2(zoom, zoom)
	root.add_child(holder)
	var old := Node2D.new()
	holder.add_child(old)
	old.draw.connect(func() -> void:
		_jar(old, Vector2(220, 420) / zoom)
		var atlas := AtlasTexture.new()
		atlas.atlas = OLD_TEX
		atlas.region = Rect2(0, 0, 166, 177)
		var h := 84.0
		var w := h * 166.0 / 177.0
		old.draw_texture_rect(atlas, Rect2(Vector2(470, 420) / zoom - Vector2(w * 0.5, h * 0.8), Vector2(w, h)), false))
	var kegs := PowderKegs.new(KEG)  # host 없이 그림만 (물리는 host가 없어 쉰다)
	holder.add_child(kegs)
	kegs._placed = true
	kegs.plan.add(Vector2(400, 860) / zoom)
	kegs.plan.add(Vector2(580, 860) / zoom)
	kegs.plan.fuse[1] = KEG.fuse_time * 0.5  # 붙어서 반쯤 탄 심지
	var jar2 := Node2D.new()
	holder.add_child(jar2)
	jar2.draw.connect(func() -> void: _jar(jar2, Vector2(170, 860) / zoom))
	for t in [["전: 물약 단지 · 화약통", Vector2(40, 250)], ["후: 물약 단지 · 화약통 · 붙은 화약통", Vector2(40, 690)]]:
		var l := Label.new()
		l.text = t[0]
		l.position = t[1]
		l.add_theme_font_size_override("font_size", 30)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", 8)
		root.add_child(l)
	for i in 8:
		await process_frame
	# 그리기 호출 전후: 통 없이 / 전 화약통 하나만 / 새 화약통 둘(쉼·붙음)만 (물약 단지·글은 늘 있음)
	var counts := {}
	for k in [["none", false, false], ["old", true, false], ["new", false, true]]:
		old.visible = k[1]
		kegs.visible = k[2]
		kegs.queue_redraw()
		kegs.rim.queue_redraw()
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		counts[k[0]] = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	old.visible = true
	kegs.visible = true
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("keg_compare.png"))
	print("[keg-compare] draw none=%d old(1통)=%d new(2통)=%d all=%d" % [counts["none"], counts["old"], counts["new"],
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
	quit()


## 물약 단지 (BreakableField와 같은 그림·높이).
func _jar(c: CanvasItem, at: Vector2) -> void:
	var tex := JAR.texture
	var h := JAR.display_height
	var w := h * tex.get_width() / maxf(tex.get_height(), 1.0)
	c.draw_texture_rect(tex, Rect2(at - Vector2(w * 0.5, h * 0.8), Vector2(w, h)), false)
