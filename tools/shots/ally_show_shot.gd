extends SceneTree
## 아군 사건 모습 (12-13 안 C 1단계) 촬영 + 그리기 비용: 진짜 전장(main 장면)에 적 무리를 세우고 그 아군 사건 하나만 곧바로 예고시켜
## 예고 → 치는 순간 → 남은 모습까지 프레임마다 그리기 호출을 잰다. on = 모습 켬, off = 모습 뺌 (전: 번짐·테만, 같은 장면).
## godot --path . --resolution 360x640 -s res://tools/shots/ally_show_shot.gd -- <출력 폴더> <stage> <hero> <사건 tres 이름> <on|off> [frames(0=안 찍음)]
## 결과 줄: ALLYSHOW <사건> <on|off> idle_avg <n> idle_max <n> busy_avg <n> busy_max <n> busy_frames <n> prims_busy_avg <n> after_idle_max <n>
## frames > 0이면 <출력 폴더>/<사건>_<mode>/f_###.png + times.txt 를 2프레임마다 남긴다 (capture.yml gif_dir={OUT}/<사건>_<mode>).
## 인자 7번째 = 세울 적 (data/enemies 이름). 로컬은 --fixed-fps 60을 붙인다.

const ENEMY := "res://data/enemies/%s.tres"


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var stage := StringName(a[1] if a.size() > 1 else "hansan_1592")
	var hero := StringName(a[2] if a.size() > 2 else "yi_sun_sin")
	var ev_name: String = a[3] if a.size() > 3 else "hansan_allied_barrage"
	var mode: String = a[4] if a.size() > 4 else "on"
	var shots := int(a[5]) if a.size() > 5 else 0
	var foe: String = a[6] if a.size() > 6 else "silla_wae_soldier"
	Engine.max_physics_steps_per_frame = 1  # 그리기가 느린 러너(소프트웨어 GL)에서도 한 프레임 = 물리 한 걸음 (사건 시간이 안 뭉개지게)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, stage, hero)
	for i in 60:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	var ev: BattleEvent = null
	for n in main.find_children("*", "Node2D", true, false):
		if n is BattleEvent and (n as BattleEvent).data.resource_path.get_file().get_basename() == ev_name:
			ev = n
		elif n is BattleEvent or n is LaneStrike:  # 다른 사건은 끈다 (같은 장면에서 이 사건만)
			n.set_physics_process(false)
			n.visible = false
	if ev == null:
		push_error("[ally-show] 사건 노드 없음: %s" % ev_name)
		quit(1)
		return
	ev.set_physics_process(false)
	var show := ev.get_node_or_null("AllyShow") as AllyShow
	if mode == "off" and show:
		show.queue_free()
		show = null
	var d := load(ENEMY % foe) as EnemyData
	var at := player.global_position
	var crowd := at + Vector2(0, -240)
	for q in [Vector2(0, 0), Vector2(-90, 30), Vector2(90, 20), Vector2(-40, -80), Vector2(60, -70), Vector2(-150, -40),
			Vector2(150, -30), Vector2(-260, 10), Vector2(250, 40), Vector2(-200, -120), Vector2(200, -110), Vector2(10, 90)]:
		var e := sp.spawn_at(d, crowd + q)
		if e:
			e.set_physics_process(false)
	for i in 200:  # 물결 띠(첫째 물결)가 걷힐 때까지
		await physics_frame
	if OS.get_environment("HH_ALLY_DEBUG") != "":
		var en := sp.get_child(sp.get_child_count() - 1)
		for c in en.find_children("*", "CanvasItem", true, false):
			var ci := c as CanvasItem
			print("[ally-debug] enemy part %s %s z %d rel %s layer %s top %s" % [ci.name, ci.get_class(), ci.z_index, ci.z_as_relative, ci.get_canvas_layer_node(), ci.top_level])
		print("[ally-debug] enemy %s z %d parent %s" % [en.get_class(), (en as CanvasItem).z_index, en.get_parent().name])
		if show and OS.get_environment("HH_ALLY_DEBUG") == "center":
			show.data = show.data.duplicate()
			show.data.body_inset = 330.0 - show.data.body_width * 0.5  # 배를 무리 한가운데로 (z 확인)
		if show:
			print("[ally-debug] show z %d rel %s path %s" % [show.z_index, show.z_as_relative, show.get_path()])
		var n: Node = show
		while n:
			if n is CanvasItem:
				print("[ally-debug]   up %s z %d ysort %s" % [n.name, (n as CanvasItem).z_index, (n as CanvasItem).y_sort_enabled])
			n = n.get_parent()
	var idle: Array = []
	for i in 60:
		await RenderingServer.frame_post_draw
		idle.append(_calls())
	ev.set_physics_process(true)
	ev.begin_warn()
	ev.clock.warn = ev.data.warn_time
	print("[ally-show] view %s spots %s hero %s" % [ev.host.view_rect(), ev.spots, player.global_position])
	var dir := out.path_join("%s_%s" % [ev_name, mode])
	if shots > 0:
		DirAccess.make_dir_recursive_absolute(dir)
	var busy: Array = []
	var after: Array = []
	var shot_i := 0
	var times := PackedStringArray()
	var f := 0
	var window := ev.data.warn_time + (AllyShowPlan.after_window(ev.data.show) if ev.data.show else 0.3)
	while f < int((window + 1.2) * 60.0):
		await RenderingServer.frame_post_draw
		var t := f / 60.0
		if t <= window:
			busy.append(_calls())
			if shots > 0 and f % 2 == 0 and shot_i < shots:
				root.get_texture().get_image().save_png(dir.path_join("f_%03d.png" % shot_i))
				times.append("%d u %.2f" % [shot_i * 33, t - ev.data.warn_time])
				shot_i += 1
		elif t > window + 0.3:
			after.append(_calls())
		f += 1
	if shots > 0:
		var fl := FileAccess.open(dir.path_join("times.txt"), FileAccess.WRITE)
		fl.store_string("\n".join(times))
		fl.close()
	var ia := _stats(idle)
	var ba := _stats(busy)
	var aa := _stats(after)
	print("ALLYSHOW %s %s idle_avg %.1f idle_max %d busy_avg %.1f busy_max %d busy_frames %d prims_busy_avg %.0f after_idle_max %d strikes %d hits %d"
		% [ev_name, mode, ia.x, int(ia.y), ba.x, int(ba.y), busy.size(), ba.z, int(aa.y), ev.strikes, ev.enemy_hits_total])
	quit()


func _calls() -> Vector2:
	return Vector2(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))


## (평균 호출, 최대 호출, 평균 도형)
func _stats(rows: Array) -> Vector3:
	if rows.is_empty():
		return Vector3.ZERO
	var s := 0.0
	var m := 0.0
	var p := 0.0
	for r: Vector2 in rows:
		s += r.x
		m = maxf(m, r.x)
		p += r.y
	return Vector3(s / rows.size(), m, p / rows.size())
