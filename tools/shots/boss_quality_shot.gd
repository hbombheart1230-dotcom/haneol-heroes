extends SceneTree
## 우두머리 화질 비교 (사용자 "우두머리 커지면서 화질이 구린 게 티 나는데 허여멀건하고"): 같은 자리에 우두머리만 세우고
## 1.3배 / 2배 / 2배 + 밝기 B 뺌(몸 밝힘 0·대비 1.05·망령 알파 0.5) / 2배 + 수묵 씻김 반(3D만) 을 한 장씩.
## godot --path . --resolution 720x1280 -s res://tools/shots/boss_quality_shot.gd -- <out 폴더> <무대 id>

var main: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var stage := StringName(a[1] if a.size() > 1 else "hansan_1592")
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	main = await ShotStage.open(self, stage, &"yi_sun_sin")
	for i in 420:
		await process_frame
	var st: StageTheme = main.run_config.stage
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	var at := player.global_position
	for v in ["1.3", "2.0", "2.0_noB", "2.0_wash"]:
		for e in sp.get_children():
			if e is Enemy:
				e.free()
		Enemy.ai_data().boss_size_mult = 1.3 if v == "1.3" else 2.0
		var b := sp.spawn_at(st.boss, at + Vector2(0, -300)) as Enemy
		if b == null:
			continue
		b.set_physics_process(false)
		b.target = null
		var m := b.sprite.material as ShaderMaterial
		if m and v == "2.0_noB":
			m.set_shader_parameter("body_lift", 0.0)
			m.set_shader_parameter("body_contrast", 1.05)
			var gc: Color = m.get_shader_parameter("ghost_color")
			m.set_shader_parameter("ghost_color", Color(gc.r, gc.g, gc.b, 0.5))
		if m and v == "2.0_wash":
			var w = m.get_shader_parameter("wash_amount")
			m.set_shader_parameter("wash_amount", float(w if w != null else 0.5) * 0.5)
		for i in 20:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s_%s.png" % [out, stage, v])
		var rig := EnemySprite3D.rig_of(b)
		print("SHOT %s %s live3d=%s vp=%s scale=%s shader=%s" % [stage, v, rig != null, rig.viewport.size if rig else "-", b.sprite.scale,
			m.shader.resource_path if m else "-"])
	quit()
