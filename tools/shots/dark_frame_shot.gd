extends SceneTree
## 화면을 어둡게 하는 층에 네모난 테가 서나 (12-24): 필살 하늘(BossPilsalSky)과 광개토 기 모으기 하늘(ChargeBuildupFx)을 가장 어두울 때 멈추고
## 켠 그림 · 끈 그림을 같은 틀에서 찍는다 (나누면 층만 남는다). 가만히 · 가장 세게 흔들리는 순간.
## godot --path . --resolution 540x960 -s res://tools/shots/dark_frame_shot.gd -- <출력>   → <pilsal|bolt>_<still|shake>_<on|off>.png


func _initialize() -> void:
	_run()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_dark.cfg"
	seed(5)
	var main: Node = await ShotStage.open(self, &"manchuria_395", &"gwanggaeto")
	for i in 60:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var p := main.get_node("Player") as Player
	p.grant_invulnerability(9999.0)
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	for i in 200:
		await process_frame
	for shake in [false, true]:
		for i in 90:
			e.health.current = e.health.max  # 졸병·영웅에게 쓰러져 하늘이 걷히지 않게
			e.remove_meta(PilsalTell.PLAIN)
			BossPilsalSky.rise(e)
			if shake and Feedback.instance:
				Feedback.instance.trauma = 1.0
			await process_frame
		await _pair(BossPilsalSky.of(e), out, "pilsal_" + ("shake" if shake else "still"))
	BossPilsalSky.clear_all(self)
	var d := load("res://data/heroes/charge/gwanggaeto_lightning_buildup.tres") as ChargeBuildupData
	var fx: ChargeBuildupFx = ChargeBuildupFx._make(p, d)
	for shake in [false, true]:
		for i in 90:
			fx.charge(1.0)
			if shake and Feedback.instance:
				Feedback.instance.trauma = 1.0
			await process_frame
		await _pair(fx._sky, out, "bolt_" + ("shake" if shake else "still"))
	quit()


func _pair(sky: CanvasItem, out: String, label: String) -> void:
	paused = true
	await process_frame
	for on in [true, false]:
		sky.visible = on
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s_%s.png" % [out, label, "on" if on else "off"])
	sky.visible = true
	paused = false
	print("[dark] %s 화면 %s 그리기 %d" % [label, root.size, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
