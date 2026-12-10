extends SceneTree
## 중간 우두머리 성질 화면 (B3): 무대의 중간 우두머리 무리를 성질 n개(어려움 1·지옥 2)로 불러 머리 위 이름과 이어치기 예고를 찍는다.
## godot --path . --resolution 720x1280 -s res://tools/shots/mid_trait_shot.gd -- <출력 폴더> <무대 id> <영웅 id> <성질 수> [씨앗]

var main: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.stage_picked = true
	GameSettings.stage_id = StringName(a[1])
	GameSettings.hero_id = StringName(a[2])
	GameSettings.tutorial_done = true
	GameSettings.tutorial_enabled = false
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.story_enabled = false
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.health.max = 99999
	player.health.current = 99999
	var aa := player.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED
	sp.mid_traits = MidBossTraits.new(load("res://data/enemies/traits/mid_boss_traits.tres"), int(a[3]), int(a[4]) if a.size() > 4 else 1)
	var group: Array = []
	for w: WaveData in sp.waves.data.waves:
		if not w.elite_group.is_empty():
			group = w.elite_group
			break
	sp.waves.phase = WaveRunner.Phase.BOSS
	await _wait(2.0)
	var mids: Array = []
	for i in group.size():
		mids.append(sp.spawn_elite(player.global_position + Vector2(-220 + 220 * i, -300), group[i]))
	await _wait(3.2)
	_shot(out, "%s_traits%s_1" % [a[1], a[3]])
	await _wait(2.5)
	_shot(out, "%s_traits%s_2" % [a[1], a[3]])
	for m in mids:
		if m:
			print("[trait-shot] ", (m as Enemy).data.display_name, " : ", (m as Enemy).get_meta(&"trait_label", ""))
	quit()


func _shot(out: String, name: String) -> void:
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout
