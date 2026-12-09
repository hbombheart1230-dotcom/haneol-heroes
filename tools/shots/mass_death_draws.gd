extends SceneTree
## 한꺼번에 많이 죽을 때 그리기 수 (12-09 졸병 death_hold 0.6 전후): 실제 전장에 같은 적 n마리를 세우고 한 프레임에 모두 죽인 뒤
## 1.5초 동안 프레임마다 그리기 수를 잰다. hold를 주면 그 값으로 덮어 잰다 (0 = 예전처럼 바로 날아감).
## godot --path . --resolution 720x1280 -s res://tools/shots/mass_death_draws.gd -- <무대 id> <적 id> [n=30] [hold]
## 결과 줄: DEATHDRAWS <무대> <적> hold <값> n <n> before <죽이기 전> peak <최대> mean <평균>


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var n := int(a[2]) if a.size() > 2 else 30
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	ShotStage.skip_menus(StringName(a[0]), &"sejong")
	GameSettings.save_settings(GameSettings.settings_path)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	spawner.set_physics_process(false)
	for c in spawner.get_children():
		if c is Enemy:
			c.queue_free()
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(99999.0)
	player.set_physics_process(false)
	player.set_process(false)
	var d := (load("res://data/enemies/%s.tres" % a[1]) as EnemyData).duplicate() as EnemyData
	if a.size() > 3:
		d.death_hold = float(a[3])
	var foes: Array[Enemy] = []
	for i in n:
		var e := spawner.spawn_at(d, player.global_position + Vector2(-250 + (i % 6) * 100, -420 + (i / 6) * 120))
		if e:
			e.set_physics_process(false)
			foes.append(e)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 5000:  # 전장 이름 띠가 걷힐 때까지
		await process_frame
	await RenderingServer.frame_post_draw
	var before := _draws()
	for e in foes:
		if is_instance_valid(e) and e.health:
			(e.health as Health).damage(999999)
	var peak := 0
	var total := 0
	var frames := 0
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 1500:
		await RenderingServer.frame_post_draw
		var dr := _draws()
		peak = maxi(peak, dr)
		total += dr
		frames += 1
	print("DEATHDRAWS %s %s hold %.2f n %d before %d peak %d mean %d" % [a[0], a[1], d.death_hold, foes.size(), before, peak, total / maxi(frames, 1)])
	quit()


func _draws() -> int:
	return int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
