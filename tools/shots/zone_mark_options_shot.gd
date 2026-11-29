extends SceneTree
## 구역 넘기 표시 안 비교 캡처 (ZoneHopMark): 한산을 실제로 굴려 첫 물결이 끝나 화살이 뜨면, 영웅을 난간 아래로 옮기고
## 그림새(지금 꺾쇠 / 먹 붓 화살 / 붓 발자국·물결 / 깃발)마다 같은 자리에서 PNG 몇 장.
## godot --path . --resolution 720x1280 -s res://tools/shots/zone_mark_options_shot.gd -- <out 폴더> [영웅 id] [--stage=<무대 id>] [--as-is]
##   --as-is: 안을 바꿔 끼우지 않고 무대 데이터 그대로 (구역 넘을 때마다, 마지막 구역까지) 찍는다.

const LOOKS := ["chevron", "brush_arrow", "steps", "banner"]

var main: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	var all := Array(OS.get_cmdline_user_args())
	var args := all.filter(func(a: String) -> bool: return not a.begins_with("--"))
	var stage_arg: Array = all.filter(func(a: String) -> bool: return a.begins_with("--stage="))
	var as_is := all.has("--as-is")
	var out: String = args[0] if args.size() > 0 else OS.get_user_data_dir() + "/zone_mark"
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.stage_picked = true
	GameSettings.stage_id = StringName(String(stage_arg.front()).trim_prefix("--stage=")) if not stage_arg.is_empty() else &"hansan_1592"
	GameSettings.hero_id = StringName(args[1] if args.size() > 1 else "yi_sun_sin")
	GameSettings.tutorial_done = true
	GameSettings.tutorial_enabled = false
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.story_enabled = false
	GameSettings.save_settings(GameSettings.settings_path)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	var zh: ZoneHop = main.find_children("*", "Node", false, false).filter(func(n: Node) -> bool: return n is ZoneHop).front()
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	sp.child_entered_tree.connect(func(n: Node) -> void:
		if n is Enemy:
			var id := n.get_instance_id()
			create_timer(0.6, false).timeout.connect(func() -> void:
				var en := instance_from_id(id) as Enemy
				if en and en.health and not en.health.is_dead() and not (en.data and en.data.is_boss):
					en.health.kill()))
	if as_is:
		var zones := zh.plan.zones.size()
		for z in zones - 1:
			if not await _await_arrow(zh):
				print("MARKSHOT no arrow at zone %d" % zh.plan.current)
				quit(1)
				return
			await _shoot(zh, player, "%s/%s_zone%d" % [out, String(GameSettings.stage_id), zh.plan.current])
			var rail := zh.plan.nearest_exit(player.global_position)
			player.request_dash((rail - player.global_position).normalized() if rail != Vector2.INF else zh.plan.zone().exit_dir)
			var w := 0.0
			while zh.state != ZoneHop.State.FIGHT or w < 0.5:
				await process_frame
				w += 1.0 / 60.0
		print("MARKSHOT done %s zones %d" % [String(GameSettings.stage_id), zones])
		quit()
		return
	var t := 0.0
	while zh.state != ZoneHop.State.AWAIT and t < 240.0:
		await process_frame
		t += 1.0 / 60.0
		var sc = main.get("seal_choice")
		if sc and sc.is_open():
			sc.pick(0)
	if zh.state != ZoneHop.State.AWAIT:
		print("MARKSHOT no arrow in %.0f s" % t)
		quit(1)
		return
	for i in 100:  # 물결 알림·패 고르기가 지나가게
		await process_frame
		var sc2 = main.get("seal_choice")
		if sc2 and sc2.is_open():
			sc2.pick(0)
	var rail := zh.plan.nearest_exit(player.global_position)
	if rail != Vector2.INF:
		ShotStage.move_hero(main, rail + Vector2(-120, 380))
	for i in 20:
		await process_frame
	var base: ZoneHopMarkData = zh.feel.mark.duplicate() if zh.feel.mark else ZoneHopMarkData.new()
	var feel := zh.feel.duplicate() as ZoneHopFeel
	zh.feel = feel
	for k in LOOKS.size():
		var m := base.duplicate() as ZoneHopMarkData
		m.look = k as ZoneHopMarkData.Look
		feel.mark = m
		zh.view._feel = feel
		for j in 3:  # 깜박임·흐름 다른 순간 세 장
			for f in 14:
				await process_frame
			root.get_texture().get_image().save_png("%s/%d_%s_%d.png" % [out, k, LOOKS[k], j])
	print("MARKSHOT done rail %s player %s" % [str(rail), str(player.global_position.round())])
	quit()


## 화살이 뜰 때까지 (적은 바로 쓰러뜨리고 패는 첫 장).
func _await_arrow(zh: ZoneHop) -> bool:
	var t := 0.0
	while zh.state != ZoneHop.State.AWAIT and t < 240.0:
		await process_frame
		t += 1.0 / 60.0
		var sc = main.get("seal_choice")
		if sc and sc.is_open():
			sc.pick(0)
	return zh.state == ZoneHop.State.AWAIT


## 알림이 지나간 뒤 영웅을 넘는 자리 아래로 옮기고 두 장.
func _shoot(zh: ZoneHop, player: Player, prefix: String) -> void:
	for i in 100:
		await process_frame
		var sc = main.get("seal_choice")
		if sc and sc.is_open():
			sc.pick(0)
	var rail := zh.plan.nearest_exit(player.global_position)
	if rail != Vector2.INF:
		ShotStage.move_hero(main, rail + Vector2(-120, 380))
	for j in 2:
		for f in 20:
			await process_frame
		root.get_texture().get_image().save_png("%s_%d.png" % [prefix, j])
