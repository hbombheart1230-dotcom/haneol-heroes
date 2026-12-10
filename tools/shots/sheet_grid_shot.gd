extends SceneTree
## 비교 그림: 구운 시트 여러 개의 칸(동작·방향·프레임)을 AnimatedSprite2D로 한 장에 (시트 읽기 방식을 바꾼 전후가 같은지).
## 인자: <출력 png>. 움직임 없이 정해진 칸만 그려서 판끼리 픽셀이 같아야 한다.

const SHEETS := ["waegun_soldier", "waegun_gunner", "waegun_commander", "jurchen_archer", "biryeo_soldier", "yi_sun_sin", "sejong"]
const PICKS := [["idle", 0, 0], ["run", 3, 2], ["attack", 6, 1], ["death", 1, 3], ["fly", 5, 2]]
const CELL := 120.0


func _initialize() -> void:
	root.size = Vector2i(int(CELL * PICKS.size()), int(CELL * SHEETS.size()))
	var bg := ColorRect.new()
	bg.color = Color(0.5, 0.45, 0.4)
	bg.size = Vector2(root.size)
	root.add_child(bg)
	for r in SHEETS.size():
		var path := "res://assets/sprites/%s/%s.tres" % [SHEETS[r], SHEETS[r]]
		var sheet := load(path) as SpriteSheetSet
		if sheet == null:
			continue
		var sf := sheet.build_sprite_frames()
		for c in PICKS.size():
			var anim: String = PICKS[c][0] if sheet.has_anim(PICKS[c][0]) else "idle"
			var name := StringName("%s_%d" % [anim, PICKS[c][1]])
			var s := AnimatedSprite2D.new()
			s.sprite_frames = sf
			s.animation = name
			s.frame = mini(PICKS[c][2], sf.get_frame_count(name) - 1)
			s.position = Vector2(CELL * (c + 0.5), CELL * (r + 0.5))
			s.scale = Vector2.ONE * (CELL / float(sheet.cell_size(sheet.anim_names.find(anim))))
			root.add_child(s)
	_shot()


func _shot() -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var out: String = OS.get_cmdline_user_args()[0]
	root.get_texture().get_image().save_png(out)
	print("[shot] %s" % out)
	quit()
