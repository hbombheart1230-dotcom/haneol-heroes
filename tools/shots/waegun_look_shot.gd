extends SceneTree
## 한산 왜군 밝기 비교 (사용자 "한산 몹들 밝은 보정 다 별로야, 허옇게 떠"): 졸병·철포·북잡이·중간 우두머리·우두머리를 같은 자리에 세우고
## 데이터 값 그대로(되돌린 판) 한 장, 안 B 값(망령 알파 0.15·몸 밝힘 0.1·대비 1.15)을 셰이더에 얹은 판 한 장.
## godot --path . --resolution 720x1280 -s res://tools/shots/waegun_look_shot.gd -- <out 폴더>

const IDS := ["waegun_soldier", "waegun_gunner", "waegun_drummer"]


func _initialize() -> void:
	_run()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	var main: Node = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	for i in 420:
		await process_frame
	var st: StageTheme = main.run_config.stage
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	var at := player.global_position
	for e in sp.get_children():
		if e is Enemy:
			e.free()
	var list: Array = [sp.spawn_at(st.boss, at + Vector2(0, -330)), sp.spawn_at(st.waves.waves[FoeHuntPlan.mid_wave(st.waves)].elite_group[0], at + Vector2(-220, -80))]
	for k in IDS.size():
		list.append(sp.spawn_at(load("res://data/enemies/%s.tres" % IDS[k]) as EnemyData, at + Vector2(-150 + k * 150, 170)))
	for e in list:
		if e:
			(e as Enemy).set_physics_process(false)
			(e as Enemy).target = null
	for v in ["reverted", "B"]:
		if v == "B":
			for e in list:
				var m := (e as Enemy).sprite.material as ShaderMaterial if e else null
				if m:
					m.set_shader_parameter("body_lift", 0.1)
					m.set_shader_parameter("body_contrast", 1.15)
					var gc: Color = m.get_shader_parameter("ghost_color")
					m.set_shader_parameter("ghost_color", Color(gc.r, gc.g, gc.b, 0.15))
		for i in 20:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/waegun_%s.png" % [out, v])
		print("SHOT ", v)
	quit()
