extends SceneTree
## 시트 다시 칠하기 빼기 미리보기 (12-15, 분석용): 같은 적을 전장에 둘 세운다 — 지금 시트(전)와, 같은 모델을 다시 칠하기 없이
## 구운 형제 시트(후 미리보기). 적 자료(군대색·테두리)는 그대로라 게임 그림 재료가 같다. 정면 쉬는 첫 칸을 3배로 찍는다.
##   godot --path . -s res://tools/shots/sheet_preview.gd -- <출력 폴더> <전장> <영웅> <적>:<형제 굽기 작업>+...
## 나오는 것: <적>_before.png, <적>_after.png


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/sheet_preview_%s.cfg" % a[1]
	DirAccess.remove_absolute(GameSettings.settings_path)
	ShotStage.skip_menus(StringName(a[1]), StringName(a[2]))
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var stages: Array[StageTheme] = []
	stages.assign(main.get("stages"))
	stages.append(load("res://data/stages/%s.tres" % a[1]) as StageTheme)
	main.set("stages", stages)
	root.add_child(main)
	for i in 10:
		await process_frame
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	spawner.active = false
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(999.0)
	await _wait(2.0)
	var base := player.global_position
	player.global_position += Vector2(0, 4000)
	for pair: String in a[3].split("+", false):
		var id := pair.get_slice(":", 0)
		var job := pair.get_slice(":", 1)
		for after in [false, true]:
			var d := (load("res://data/enemies/%s.tres" % id) as EnemyData).duplicate() as EnemyData
			d.move_speed = 0.0
			if after:
				d.sprite_sheet = load("res://assets/sprites/%s/%s.tres" % [job, job])
			var e := spawner.spawn_at(d, base + Vector2(0, -600))
			await _wait(1.5)
			await _shoot(e, "%s/%s_%s.png" % [out, id, "after" if after else "before"])
			e.queue_free()
			await _wait(0.3)
	print("PREVIEW DONE")
	quit()


func _shoot(e: Enemy, png: String) -> void:
	e.process_mode = Node.PROCESS_MODE_DISABLED
	var tex := e.sprite.sprite_frames.get_frame_texture(e.sprite.animation, e.sprite.frame)
	var k := 3.0
	var host := SubViewport.new()
	host.size = Vector2i(roundi(tex.get_width() * k), roundi(tex.get_height() * k))
	host.transparent_bg = true
	host.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.centered = false
	spr.scale = Vector2.ONE * k
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	spr.material = e.sprite.material
	host.add_child(spr)
	root.add_child(host)
	for i in 4:
		await RenderingServer.frame_post_draw
	var img := host.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	img.save_png(png)
	print("[pv] ", png, " anim=", e.sprite.animation)
	host.queue_free()


func _wait(sec: float) -> void:
	var t := 0.0
	while t < sec:
		await process_frame
		t += 1.0 / 60.0
