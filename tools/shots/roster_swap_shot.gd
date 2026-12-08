extends SceneTree
## 전장 명단 점검 전후 (12-08): 실제 전장(소품·엄폐 그대로)에 고른 적들을 영웅 둘레에 세우고 이름을 달아 한 장 찍는다.
## 같은 스크립트로 바꾸기 전 가지·뒤 가지를 찍어 나란히 본다.
## godot --path . --resolution 720x1280 -s res://tools/shots/roster_swap_shot.gd -- <무대 id> <출력 png> <적 id+적 id+…>
## 결과 줄: ROSTER <무대> draws <n>

const RING := Vector2(250, 330)


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	ShotStage.skip_menus(StringName(a[0]), &"sejong")
	GameSettings.save_settings(GameSettings.settings_path)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(99999.0)
	spawner.set_physics_process(false)  # 물결이 더 나오지 않게
	var ids: PackedStringArray = a[2].split("+")
	for i in ids.size():
		var d := load("res://data/enemies/%s.tres" % ids[i]) as EnemyData
		var ang := -PI / 2 + TAU * i / ids.size()
		var at := player.global_position + Vector2(cos(ang) * RING.x, sin(ang) * RING.y)
		var e := spawner.spawn_at(d, at)
		e.set_physics_process(false)
		var lb := Label.new()
		lb.text = d.display_name
		lb.add_theme_font_size_override("font_size", 22)
		lb.add_theme_color_override("font_color", Color(1, 1, 1))
		lb.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		lb.add_theme_constant_override("outline_size", 6)
		lb.position = Vector2(-70, 18)
		e.add_child(lb)
	for i in 60:
		await process_frame
	await RenderingServer.frame_post_draw
	print("ROSTER %s draws %d" % [a[0], int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
	root.get_texture().get_image().save_png(a[1])
	quit()
