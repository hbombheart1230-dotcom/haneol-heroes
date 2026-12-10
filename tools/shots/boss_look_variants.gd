extends SceneTree
## 우두머리 몸·테두리 안 비교: 실제 main의 우두머리 구역 바닥에 같은 자세로 세우고 재질 값만 바꿔 찍는다.
## godot --path . --resolution 720x1280 -s res://tools/shots/boss_look_variants.gd -- <출력 폴더>

## 이름 -> 재질 값 덮어쓰기 (비우면 지금 그대로)
const VARIANTS := {
	"a_now": {},
	"b_ink": {"halo_alpha": 0.0, "ink_outline_px": 7.0, "ink_outline_alpha": 0.75, "body_lift": 0.0, "body_sat": 1.0},
	"c_ink_glow": {"halo_alpha": 0.2, "ink_outline_px": 6.0, "ink_outline_alpha": 0.7, "body_lift": -0.04, "body_sat": 1.1},
	"d_dark": {"halo_alpha": 0.0, "ink_outline_px": 6.0, "ink_outline_alpha": 0.85, "body_lift": -0.06, "body_sat": 1.15,
		"ghost_color": Color(0.78, 0.48, 0.7, 0.15)},
}
const BOSSES := [["myeongnyang_1597", "myeongnyang_kurushima"], ["noryang_1598", "noryang_shimazu"]]


func _initialize() -> void:
	_run()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0]
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
	for pair: Array in BOSSES:
		var stage := StringName(pair[0])
		ShotStage.skip_menus(stage)
		var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
		var stages: Array[StageTheme] = []
		stages.assign(main.get("stages"))
		if HeroRoute.index_of(stages, stage) < 0:
			stages.append(load("res://data/stages/%s.tres" % stage) as StageTheme)
			main.set("stages", stages)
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
		(player.get_node("Camera2D") as Camera2D).reset_smoothing()
		await create_timer(4.0).timeout
		var data := load("res://data/enemies/%s.tres" % pair[1]) as EnemyData
		var boss := spawner.spawn_at(data, player.global_position + Vector2(0, -230))
		await create_timer(1.0).timeout
		boss.process_mode = Node.PROCESS_MODE_DISABLED
		var base := boss.sprite.material as ShaderMaterial
		for key: String in VARIANTS:
			var m := base.duplicate() as ShaderMaterial
			for p: String in VARIANTS[key]:
				m.set_shader_parameter(p, VARIANTS[key][p])
			boss.sprite.material = m
			await process_frame
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s_%s.png" % [out, pair[1], key])
			print("[look] %s %s halo=%s ink=%s lift=%s" % [pair[1], key, str(m.get_shader_parameter("halo_alpha")),
				str(m.get_shader_parameter("ink_outline_px")), str(m.get_shader_parameter("body_lift"))])
		main.queue_free()
		await create_timer(0.6).timeout
	quit()
