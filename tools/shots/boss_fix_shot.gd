extends SceneTree
## 우두머리 화질 전·후 (시험판 4): 무대 우두머리를 영웅 위 같은 자리에 데이터 값 그대로 세워 한 장 (+ 우두머리 둘레 1:1 자른 것).
## 고치기 전 가지와 뒤 가지에서 같은 명령으로 찍어 나란히 본다.
## godot --path . --resolution 720x1280 -s res://tools/shots/boss_fix_shot.gd -- <out 폴더> <이름 앞> <무대 id...>


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var tag: String = a[1]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	for stage in a.slice(2):
		var main: Node = await ShotStage.open(self, StringName(stage), &"yi_sun_sin")
		for i in 420:
			await process_frame
		var st: StageTheme = main.run_config.stage
		var sp := main.get_node("EnemySpawner") as EnemySpawner
		var player := main.get_node("Player") as Player
		player.grant_invulnerability(9999.0)
		for e in sp.get_children():
			if e is Enemy:
				e.free()
		var b := sp.spawn_at(st.boss, player.global_position + Vector2(0, -260)) as Enemy
		b.set_physics_process(false)
		b.target = null
		for i in 30:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s_%s.png" % [out, tag, stage])
		print("SHOT %s %s scale=%s size_mult=%s" % [tag, stage, b.sprite.scale, b.size_mult])
		main.queue_free()
		await process_frame
	quit()
