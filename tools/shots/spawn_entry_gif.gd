extends SceneTree
## 물결 1 시작 장면 (적 나타나는 모습 전·후 비교): 실제 main 장면에서 물결을 처음부터 다시 돌려 seconds초 동안 프레임마다 찍는다.
## 영웅은 서 있고 맞지 않는다. 클라우드는 느려 Engine.time_scale로 늦춰 찍는다 (times.txt는 게임 시각 ms).
## 찍는 동안 그리기 호출 평균·최대를 "SPAWN draws <평균> max <최대> frames <n>"으로 낸다.
## godot --path . --resolution 720x1280 -s res://tools/shots/spawn_entry_gif.gd -- <출력 폴더> [무대 id] [초] [늦춤]

const CROP := Vector2i(720, 1280)


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var seconds := float(a[2]) if a.size() > 2 else 4.0
	var slow := float(a[3]) if a.size() > 3 else 0.35
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	var main: Node = await ShotStage.open(self, StringName(a[1] if a.size() > 1 else "hansan_1592"), &"yi_sun_sin")
	for i in 60:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	for en in sp.get_children():
		if en is Enemy:
			en.queue_free()
	await process_frame
	sp.set_waves(sp.waves.data)  # 물결 1부터 다시
	sp.active = true
	Engine.time_scale = slow
	var shots: Array[Image] = []
	var lines: PackedStringArray = []
	var draws := 0.0
	var peak := 0
	var t0 := Time.get_ticks_msec()
	while true:
		var game_ms := (Time.get_ticks_msec() - t0) * slow
		if game_ms > seconds * 1000.0:
			break
		await RenderingServer.frame_post_draw
		var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		draws += dc
		peak = maxi(peak, dc)
		var img := root.get_texture().get_image()
		img.resize(360, 640, Image.INTERPOLATE_BILINEAR)
		shots.append(img)
		lines.append("%d" % roundi(game_ms))
		await process_frame
	Engine.time_scale = 1.0
	print("SPAWN draws %.1f max %d frames %d" % [draws / maxf(shots.size(), 1.0), peak, shots.size()])
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var f := FileAccess.open("%s/times.txt" % out, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	quit()
