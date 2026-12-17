extends SceneTree
## 오이당 거인 설계 그림 (12-14): 초충도 · 사임당, 오이당 그림만 k배 (판정 그대로) — 지금 크기와 거인 크기 비교용.
## godot --path . --resolution 720x1280 -s res://tools/shots/oidang_giant_shot.gd -- <출력 폴더> <배율 k>

var out_dir := ""
var main: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	out_dir = args[0]
	var k := float(args[1]) if args.size() > 1 else 1.0
	GameSettings.settings_path = OS.get_user_data_dir() + "/oidang_shot_settings.cfg"
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.stage_picked = true
	GameSettings.stage_id = &"chochungdo"
	GameSettings.hero_id = &"shin_saimdang"
	GameSettings.tutorial_done = true
	GameSettings.tutorial_enabled = false
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.story_enabled = false
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	if spawner.waves:
		spawner.waves.phase = WaveRunner.Phase.BOSS
	await _wait(3.2)
	player.grant_invulnerability(999.0)
	var bd := spawner.boss_data.duplicate(true) as EnemyData
	bd.art_scale *= k
	if args.size() > 2:
		bd.hires_render_scale = float(args[2])
	bd.move_speed = 0.0
	if bd.boss_feel:
		bd.boss_feel.chase_speed = 0.0
	spawner.boss_data = bd
	var boss := spawner.spawn_boss()
	var at := player.global_position + Vector2(0, -360)
	boss.global_position = at
	var tag := "k%s_h%s" % [str(k).replace(".", ""), str(bd.hires_render_scale).replace(".", "")]
	await _wait(4.5)
	var aa := main.get_node_or_null("Player/AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED
	for i in 3:
		_put(player, at + Vector2(170, 60))
		boss.global_position = at
		if boss.attack:
			boss.attack.hold(2.0)
		await _wait(0.5)
		await _shot("%s_idle%d" % [tag, i])
	quit()


func _put(p: Player, pos: Vector2) -> void:
	p.global_position = pos
	var cam := p.get_node_or_null("Camera2D") as Camera2D
	if cam:
		cam.reset_smoothing()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join(name + ".png"))


func _wait(seconds: float) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
