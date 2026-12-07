extends SceneTree
## 3장 우두머리 나란히 (12-08 "왜구 보스가 좀 누추하던데, 3장인데"): 각 무대 마지막 구역 바닥에 우두머리를 같은 자리에
## 세워 찍고, 신라 왜 장수는 크레딧 0 안(가)의 데이터 값 덮어쓰기 몇 가지를 더 찍는다.
## godot --path . --resolution 720x1280 -s res://tools/shots/ch3_boss_compare_shot.gd -- <출력 폴더> [우두머리 id 하나만]
## (한 번에 여러 무대를 띄우면 앞 main이 남아 카메라가 엇갈려, 무대 하나씩 돌리는 것을 권함)

const SHIMAZU_GOLD := Color(1, 0.76, 0.28, 1)
## [무대, 영웅, 우두머리, 이름 -> EnemyData 덮어쓰기]
const BOSSES := [
	["noryang_1598", "yi_sun_sin", "noryang_shimazu", {"now": {}}],
	["four_garrisons_1443", "sejong", "four_garrisons_chief", {"now": {}}],
	["mukpodo_garden", "shin_saimdang", "mukpodo_squirrel", {"now": {}}],
	["silla_relief_400", "gwanggaeto", "silla_relief_chief", {
		"now": {},
		"ga_gold": {"rim_color": SHIMAZU_GOLD, "rim_width": 7.0, "ink_px_override": 7.0, "ink_alpha_override": 0.75,
			"body_contrast": 1.0, "body_lift": -0.04},
		"ga_gold_big": {"rim_color": SHIMAZU_GOLD, "rim_width": 7.0, "ink_px_override": 7.0, "ink_alpha_override": 0.75,
			"body_contrast": 1.0, "body_lift": -0.04, "sprite_scale": 1.35 * 1.2},
	}],
]


func _initialize() -> void:
	_run()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0]
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
	var only := OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else ""
	for row: Array in BOSSES:
		if only != "" and row[2] != only:
			continue
		var stage := StringName(row[0])
		ShotStage.skip_menus(stage, StringName(row[1]))
		var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
		root.add_child(main)
		for i in 10:
			await process_frame
		var spawner := main.get_node("EnemySpawner") as EnemySpawner
		spawner.active = false
		var player := main.get_node("Player") as Player
		player.process_mode = Node.PROCESS_MODE_DISABLED
		var hop := main.find_children("*", "Node", false, false).filter(func(n: Node) -> bool: return n is ZoneHop).front() as ZoneHop
		hop.plan.current = hop.plan.zones.size() - 1
		hop._apply(hop.plan.zone(), true)
		player.global_position = hop.plan.zone().entry + Vector2(0, -500)
		(player.get_node("Camera2D") as Camera2D).make_current()
		(player.get_node("Camera2D") as Camera2D).reset_smoothing()
		await create_timer(4.0).timeout
		var looks: Dictionary = row[3]
		for key: String in looks:
			var data := (load("res://data/enemies/%s.tres" % row[2]) as EnemyData).duplicate() as EnemyData
			for p: String in looks[key]:
				data.set(p, looks[key][p])
			var boss := spawner.spawn_at(data, player.global_position + Vector2(0, -230))
			await create_timer(4.0).timeout  # 혼 불 등장(흐릿)이 끝난 뒤
			boss.process_mode = Node.PROCESS_MODE_DISABLED
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s_%s.png" % [out, row[2], key])
			print("[ch3] %s %s scale=%s rim=%s" % [row[2], key, str(data.sprite_scale), str(data.rim_width)])
			boss.queue_free()
			await create_timer(0.3).timeout
		main.queue_free()
		await create_timer(0.6).timeout
	quit()
