extends SceneTree
## 전투 화면 왼쪽 위 묶음(경지 숫자·패 도장·맞음 번쩍)과 원정 부르기 단추를 실제 판에서 찍는다 (이순신, 만주 = 원정).
## godot --path . --resolution 720x1280 -s res://tools/shots/battle_red_shot.gd -- <출력.png>
## 왼쪽 = 평소(부를 수 있음), 오른쪽 = 맞은 순간. 설정은 따로 된 파일에 써서 실제 설정을 건드리지 않는다.


func _initialize() -> void:
	_run()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	GameSettings.settings_path = "user://battle_red_shot_settings.cfg"
	ShotStage.skip_menus(&"manchuria_395", &"yi_sun_sin")
	var sv := SubViewport.new()
	sv.size = Vector2i(720, 1280)
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	sv.add_child(main)
	for i in 150:  # 전장 이름 띠가 빠지는 시간 (적은 바로 치우고 영웅은 쓰러지지 않게)
		_calm(main)
		await process_frame
	var seal := main.get("seal_choice") as SealChoice
	if seal and seal.is_open():
		seal.pick(0)
	main.spawner.active = false
	main.progress.level = 3
	main.progress.pending = 2
	var button: HomeSummonButton = main.hud.summon_button
	if button and not button.rules.active():
		button.begin()
	if button:
		button.rules.charges = maxi(button.rules.charges, 1)
	for i in 20:
		_calm(main)
		await process_frame
	await RenderingServer.frame_post_draw
	var calm := sv.get_texture().get_image()
	print("[battle_red] summon=%s" % (button != null and button.shown()))
	main.player.health.current -= 15
	Engine.time_scale = 0.05  # 느린 촬영 기계에서 번쩍임이 지나가 버리지 않게
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var hurt := sv.get_texture().get_image()
	var sheet := Image.create(1448, 1280, false, calm.get_format())
	sheet.fill(Color.WHITE)
	sheet.blit_rect(calm, Rect2i(0, 0, 720, 1280), Vector2i(0, 0))
	sheet.blit_rect(hurt, Rect2i(0, 0, 720, 1280), Vector2i(728, 0))
	sheet.save_png(out)
	quit()


func _calm(main: Node) -> void:
	main.spawner.active = false
	if main.spawner.waves:
		main.spawner.waves.phase = WaveRunner.Phase.BOSS  # 물결이 끼어들지 않게
	for e in get_nodes_in_group(Enemy.GROUP):
		if is_instance_valid(e):
			(e as Node).queue_free()
	if main.player and main.player.health:
		main.player.health.current = main.player.health.max
	var seal := main.get("seal_choice") as SealChoice
	if seal and seal.is_open():
		seal.pick(0)
