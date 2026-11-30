extends SceneTree
## 갤럭시 Z 폴드 7 등 다른 화면 모양 확인: 게임이 보는 논리 크기(기준 720×1280, stretch canvas_items·expand)로
## SubViewport를 띄워 입장·오프닝·영웅 고르기·전투 HUD(기술 단추 켬)·우두머리·승리·결과를 찍는다.
## 안쪽 1968×2184 → 1154×1280 (배율 1.706), 바깥 1080×2520 → 720×1680 (배율 1.5).
## godot --path . -s res://tools/shots/fold_screens_shot.gd -- <출력 폴더> <논리 폭> <논리 높이>

var sv: SubViewport
var out: String


func _initialize() -> void:
	_run()


func _shot(name: String) -> void:
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	sv.get_texture().get_image().save_png(out.path_join(name + ".png"))


func _wait(s: float) -> void:
	await create_timer(s, true, false, true).timeout


func _settings(opening: bool, title: bool, hero: bool) -> void:
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_fold7_%d.cfg" % OS.get_process_id()
	GameSettings.opening_seen = opening
	GameSettings.title_seen = title
	GameSettings.hero_picked = hero
	GameSettings.hero_id = &"yi_sun_sin"
	GameSettings.intro_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.stage_picked = true
	GameSettings.stage_id = &"hansan_1592"
	GameSettings.tutorial_done = true
	GameSettings.tutorial_enabled = false
	GameSettings.story_enabled = false
	GameSettings.skill_button_enabled = true
	GameSettings.save_settings()


func _main() -> Node:
	var m: Node = load("res://scenes/main.tscn").instantiate()
	sv.add_child(m)
	return m


func _drop(m: Node) -> void:
	paused = false
	m.queue_free()
	for i in 5:
		await process_frame


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	sv = SubViewport.new()
	sv.size = Vector2i(int(a[1]), int(a[2]))
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	# 오프닝
	_settings(false, false, false)
	var m := _main()
	await _wait(2.5)
	await _shot("1_opening")
	(m.opening_video as OpeningVideo).finish()
	await _wait(1.5)
	await _shot("2_title")
	await _drop(m)
	# 영웅 고르기
	_settings(true, true, false)
	m = _main()
	await _wait(2.5)
	await _shot("3_hero_select")
	await _drop(m)
	# 전투 HUD
	_settings(true, true, true)
	m = _main()
	await _wait(1.0)
	var spawner := m.get_node("EnemySpawner") as EnemySpawner
	var player := m.get_node("Player") as Player
	await _wait(4.0)
	player.health.max = 99999
	player.health.current = 99999
	await _shot("4_hud")
	if spawner.waves:
		spawner.waves.phase = WaveRunner.Phase.BOSS
	var boss := spawner.spawn_boss()
	await _wait(4.0)
	var sc := m.get("seal_choice") as SealChoice
	for i in 10:
		if sc == null or not sc.is_open():
			break
		sc.pick(0)
		await _wait(0.3)
	await _shot("5_hud_boss")
	boss.global_position = player.global_position + Vector2(0, -260)
	await _wait(0.3)
	boss.health.kill()
	await _wait(0.9)
	await _shot("6_victory")
	for k in 4:
		await _wait(2.0)
		await _shot("7_result_%d" % k)
	await _drop(m)
	quit()
