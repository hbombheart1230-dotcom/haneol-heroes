extends SceneTree
## 걸음 먼지 점검 (머리 없이): 한산에서 오른쪽으로 1.5초 달리며 0.1초마다 걸음 먼지 조각 수·걷기 속도·걸음 박자를 찍는다.
## godot --headless --path . --fixed-fps 60 -s res://tools/shots/dust_probe.gd


func _initialize() -> void:
	_run()


func _run() -> void:
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.stage_picked = true
	GameSettings.tutorial_done = true
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.hero_id = &"yi_sun_sin"
	GameSettings.stage_id = &"hansan_1592"
	GameSettings.tutorial_enabled = false
	GameSettings.story_enabled = false
	GameSettings.want_stage_list = false
	GameSettings.save_settings()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 200:
		await process_frame
	if main.is_choosing():
		main.seal_choice.pick(0)
	paused = false
	var player := main.get_node("Player") as Player
	var gfx := main.get_node_or_null("PlayerGroundFx") as PlayerGroundFx
	print("[dust] gfx %s step %s vfx %s back %s" % [gfx != null, gfx.step != null if gfx else false, gfx.step.step_vfx.resource_path if gfx and gfx.step and gfx.step.step_vfx else "-", gfx.step.step_back_px if gfx and gfx.step else -1])
	player.set_move_input(Vector2.RIGHT)
	for i in 90:
		player.set_move_input(Vector2.RIGHT)
		await physics_frame
		if i % 6 == 0:
			var parts: Array = gfx._puffs.get("_parts") if gfx and gfx._puffs else []
			print("[dust] t %.2f walk %.0f phase %.2f parts %d dashing %s" % [i / 60.0, player.walk_velocity().length(), gfx.get("_phase") if gfx else -1.0, parts.size(), player.is_dashing()])
	quit()
