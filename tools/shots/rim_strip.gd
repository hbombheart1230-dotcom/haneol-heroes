extends SceneTree
## 비교 그림: 적 테두리 셰이더(망령 일렁임·발쪽 옅어짐)를 실제 재질(EnemyLook)로, 정해진 동작·방향·프레임 칸에 멈춰 한 장에.
## 인자: <출력 png>. --fixed-fps 60으로 돌리면 셰이더 TIME이 판마다 같다 (전후 비교).

const ENEMIES := ["waegun_soldier", "waegun_gunner", "jurchen_soldier", "jurchen_archer", "waegun_elite"]
const PICKS := [["idle", 2, 0], ["run", 1, 3], ["attack", 5, 2], ["hit", 3, 1], ["death", 6, 4]]
const CELL := 150.0
const FRAMES := 30


func _initialize() -> void:
	root.size = Vector2i(int(CELL * PICKS.size()), int(CELL * ENEMIES.size()))
	var bg := ColorRect.new()
	bg.color = Color(0.16, 0.15, 0.17)
	bg.size = Vector2(root.size)
	root.add_child(bg)
	for r in ENEMIES.size():
		var d := load("res://data/enemies/%s.tres" % ENEMIES[r]) as EnemyData
		if d == null or d.sprite_sheet == null:
			continue
		var sheet := d.sprite_sheet
		var sf := sheet.build_sprite_frames()
		for c in PICKS.size():
			var anim: String = PICKS[c][0] if sheet.has_anim(PICKS[c][0]) else "idle"
			var name := StringName("%s_%d" % [anim, PICKS[c][1]])
			var s := AnimatedSprite2D.new()
			s.sprite_frames = sf
			s.animation = name
			s.frame = mini(PICKS[c][2], sf.get_frame_count(name) - 1)
			s.material = EnemyLook.material_for(d)
			s.position = Vector2(CELL * (c + 0.5), CELL * (r + 0.5))
			s.scale = Vector2.ONE * (CELL / float(sheet.cell_size(sheet.anim_names.find(anim))))
			root.add_child(s)
	_shot()


func _shot() -> void:
	for i in FRAMES:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	print("[shot] %s" % OS.get_cmdline_user_args()[0])
	quit()
