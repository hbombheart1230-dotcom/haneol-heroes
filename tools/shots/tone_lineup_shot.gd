extends SceneTree
## 적 색 점검 (12-10 사용자 '신라구원 적들 허옇게 떴다'): 한 전장 바닥에 적을 두 줄로 세워 찍고 (S20 세로 비율),
## 적마다 바닥 없이 같은 재질로 따로 그려 몸 화소(알파 > 0.5)의 평균 밝기·채도를 잰다.
## godot --path . --resolution 540x1200 -s res://tools/shots/tone_lineup_shot.gd -- <출력 폴더> <이름> <전장> <영웅> <윗줄 id,...> <아랫줄 id,...>
## 나오는 것: <이름>.png, [tone] id tier L S 줄, <이름>_<id>.png (따로 그린 적).

var _out := ""


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	_out = a[0]
	var name: String = a[1]
	GameSettings.settings_path = OS.get_user_data_dir() + "/tone_probe_%s.cfg" % name
	DirAccess.remove_absolute(GameSettings.settings_path)
	ShotStage.skip_menus(StringName(a[2]), StringName(a[3]))
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var stages: Array[StageTheme] = []
	stages.assign(main.get("stages"))
	stages.append(load("res://data/stages/%s.tres" % a[2]) as StageTheme)
	main.set("stages", stages)
	root.add_child(main)
	for i in 10:
		await process_frame
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	spawner.active = false
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(999.0)
	await _wait(4.5)
	player.process_mode = Node.PROCESS_MODE_DISABLED
	player.visible = false
	var enemies: Array[Enemy] = []
	var rows: Array = [a[4].split(","), a[5].split(",") if a.size() > 5 else PackedStringArray()]
	for line in 2:
		var ids: PackedStringArray = rows[line]
		for i in ids.size():
			var path := "res://data/enemies/%s.tres" % ids[i]
			if not ResourceLoader.exists(path):
				print("[tone] %s missing" % ids[i])
				continue
			var d := load(path) as EnemyData
			var x := (i - (ids.size() - 1) * 0.5) * (440.0 / maxf(ids.size() - 1, 1.0))
			var e := spawner.spawn_at(d, player.global_position + Vector2(x, -330.0 + line * 360.0))
			if e:
				enemies.append(e)
	var cam := player.get_viewport().get_camera_2d()
	var keep := cam.global_position if cam else Vector2.ZERO
	player.global_position += Vector2(0, 2400)
	if cam:
		cam.set_physics_process(false)
		cam.set_process(false)
		cam.global_position = keep
	await _wait(1.0)
	for e in enemies:
		if is_instance_valid(e):
			e.process_mode = Node.PROCESS_MODE_DISABLED
	await _wait(0.3)
	root.get_texture().get_image().save_png("%s/%s.png" % [_out, name])
	for e in enemies:
		if is_instance_valid(e):
			await _measure(name, e)
	main.queue_free()
	await _wait(0.3)
	quit()


## 바닥 없이 같은 그림·재질·크기로 따로 그려 몸 화소를 잰다.
func _measure(name: String, e: Enemy) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(512, 512)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var s := Sprite2D.new()
	s.texture = e.sprite.sprite_frames.get_frame_texture(e.sprite.animation, e.sprite.frame)
	s.material = e.sprite.material
	s.scale = e.sprite.scale
	s.flip_h = e.sprite.flip_h
	s.modulate = e.sprite.modulate
	s.position = Vector2(256, 256)
	vp.add_child(s)
	root.add_child(vp)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.save_png("%s/%s_%s.png" % [_out, name, e.data.id])
	var n := 0
	var sl := 0.0
	var ss := 0.0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.5:
				n += 1
				sl += 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
				ss += c.s
	var d := e.data
	var tier := 3 if d.is_boss else (2 if d.boss_feel != null else (1 if d.is_elite else 0))
	print("[tone] %s %d L=%.3f S=%.3f px=%d" % [d.id, tier, sl / maxf(n, 1), ss / maxf(n, 1), n])
	vp.queue_free()


func _wait(sec: float) -> void:
	await create_timer(sec, true, false, true).timeout
