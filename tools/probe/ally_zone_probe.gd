extends SceneTree
## 같이 싸우는 영웅이 배 건너뛰기(ZoneHop.entered)를 따라오는지: 한산 main에서 부르고 다음 구역으로 entered를 보내 본다.
## godot --headless --path . -s res://tools/probe/ally_zone_probe.gd


func _initialize() -> void:
	_go()


func _go() -> void:
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	ShotStage.skip_menus(&"hansan_1592", &"sejong")
	GameSettings.save_settings(GameSettings.settings_path)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 20:
		await process_frame
	var hop: Node = null
	for n in main.get_children():
		if n.get_script() and n.get_script().get_global_name() == &"ZoneHop":
			hop = n
	var btn: HomeSummonButton = null
	for c in main.hud.get_children():
		if c is HomeSummonButton:
			btn = c
	print("ALLYZONE hop %s button %s" % [hop != null, btn != null])
	if hop == null or btn == null:
		quit(1)
		return
	btn.rules.charges = 1
	btn.summon()
	await process_frame
	var ally: AllyHero = btn.ally
	var z: ZoneData = hop.plan.zones[1] if hop.plan.zones.size() > 1 else null
	var player := main.get_node("Player") as Player
	player.walk_area = z.walk_area if z and z.walk_area.size() >= 3 else player.walk_area
	player.global_position = z.entry
	hop.entered.emit(z)
	var d := ally.body.global_position.distance_to(z.entry)
	var same := ally.body.walk_area == player.walk_area
	print("ALLYZONE entry %s ally %s dist %.0f walk_same %s" % [z.entry, ally.body.global_position, d, same])
	quit(0 if d < 200.0 and same else 1)
