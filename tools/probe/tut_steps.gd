extends SceneTree
## 조작 안내 단계 목록을 영웅마다 찍는다 (그 영웅이 할 수 있는 단계만).
func _initialize() -> void:
	for h in [&"yi_sun_sin", &"gwanggaeto", &"sejong", &"shin_saimdang"]:
		GameSettings.settings_path = GameSettings.test_path()
		GameSettings.title_seen = true
		GameSettings.opening_seen = true
		GameSettings.hero_picked = true
		GameSettings.hero_id = h
		GameSettings.hero_stages = {}
		GameSettings.stage_picked = false
		GameSettings.tutorial_enabled = true
		GameSettings.want_stage_list = false
		GameSettings.tutorial_done = false
		GameSettings.tutorial_seen_heroes = PackedStringArray()
		GameSettings.save_settings()
		var m: Node = load("res://scenes/main.tscn").instantiate()
		root.add_child(m)
		await process_frame
		await physics_frame
		var d = m.tutorial_director
		var out := []
		if d and d.run:
			for s in d.run.data.steps:
				out.append("%s:%s" % [s.event, "O" if d.can_do(s.event) else "skip"])
		print("PROBE ", h, " ", out, " names=", m.tutorial_overlay.skill_names if m.tutorial_overlay else "-")
		m.queue_free()
		await process_frame
	quit()
