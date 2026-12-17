extends SceneTree
## 아군 사건 모습 (12-13 안 C 1단계) 촬영 + 그리기 비용: 진짜 전장(main 장면)에 적 무리를 세우고 그 아군 사건 하나만 곧바로 예고시켜
## 예고 → 치는 순간 → 남은 모습까지 프레임마다 그리기 호출을 잰다. on = 모습 켬, off = 모습 뺌 (전: 번짐·테만, 같은 장면).
## godot --path . --resolution 360x640 -s res://tools/shots/ally_show_shot.gd -- <출력 폴더> <stage> <hero> <사건 tres 이름> <on|off> [frames(0=안 찍음)]
## mode: on = 지금 모습, off = 모습 뺌, proto = 지금 모습 + 시험(12-16 AllyLookData).
## 결과 줄: ALLYSHOW <사건> <on|off> idle_avg <n> idle_max <n> busy_avg <n> busy_max <n> busy_frames <n> prims_busy_avg <n> after_idle_max <n>
## frames > 0이면 <출력 폴더>/<사건>_<mode>/f_###.png + times.txt 를 2프레임마다 남긴다 (capture.yml gif_dir={OUT}/<사건>_<mode>).
## 인자 7번째 = 세울 적 (data/enemies 이름). 로컬은 --fixed-fps 60을 붙인다.

const ENEMY := "res://data/enemies/%s.tres"
## proto = 모습 시험(12-16 안 가·나·다·라, AllyLookData) 켬. 사건 → 시험 자료.
const LOOK := {"hansan_allied_barrage": "hansan", "silla_cavalry": "silla", "gyeongbok_singijeon": "gyeongbok"}


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var stage := StringName(a[1] if a.size() > 1 else "hansan_1592")
	var hero := StringName(a[2] if a.size() > 2 else "yi_sun_sin")
	var ev_name: String = a[3] if a.size() > 3 else "hansan_allied_barrage"
	var mode: String = a[4] if a.size() > 4 else "on"
	var tag := mode  # 폴더 이름 (_old 그대로: 지금/새로 낱장이 서로 덮지 않게)
	if mode.ends_with("_old"):  # 시험 스위치 '아군 효과' 지금 (12-17 장면별 끝 자국·정점 빛, 부름 빛 고리 전)
		AllyFxData.get_default().on = false
		mode = mode.trim_suffix("_old")
	var shots := int(a[5]) if a.size() > 5 else 0
	var foe: String = a[6] if a.size() > 6 else "silla_wae_soldier"
	if LOOK.has(ev_name):  # 장면을 열기 전에 (AllyShow가 만들 때 읽는다)
		(load("res://data/vfx/ally/look/%s.tres" % LOOK[ev_name]) as AllyLookData).on = mode == "proto"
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
	var sp_path := "res://data/stages/setpieces/%s.tres" % ev_name
	if ev == null and ResourceLoader.exists(sp_path):  # 첫 구역에 없는 역사 장면 (노량·경복궁은 뒤 구역 장치, 12-17): 직접 세운다
		var hz := main.find_children("*", "StageHazards", true, false)
		if not hz.is_empty():
			ev = (load(sp_path) as BattleEventData).make() as BattleEvent
			ev.set(&"host", hz[0])
			hz[0].add_child(ev)
			await process_frame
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
	var crowd := at + Vector2(0, -170 if mode == "live" else -240)  # live: 무리를 화면 가운데 쪽에 (반응이 위 알림판에 안 가리게)
	for q in [Vector2(0, 0), Vector2(-90, 30), Vector2(90, 20), Vector2(-40, -80), Vector2(60, -70), Vector2(-150, -40),
			Vector2(150, -30), Vector2(-260, 10), Vector2(250, 40), Vector2(-200, -120), Vector2(200, -110), Vector2(10, 90)]:
		var e := sp.spawn_at(d, crowd + q)
		if e:
			e.set_physics_process(false)
	for i in 200:  # 물결 띠(첫째 물결)가 걷힐 때까지
		await physics_frame
	var idle: Array = []
	for i in 60:
		await RenderingServer.frame_post_draw
		idle.append(_calls())
	ev.set_piece = null  # 역사 장면: 도구가 직접 예고를 연다 — 판의 한 번 방아쇠가 다시 열어 자리를 옮기지 않게
	if mode == "live":  # 판이 움직이는 장면: 장면이 열리는 순간부터 적이 살아 움직인다 (멈칫·넘어짐·밀림이 보이게), 영웅은 멈춤 (치지 않게)
		player.process_mode = Node.PROCESS_MODE_DISABLED
		for e in sp.get_tree().get_nodes_in_group(Enemy.GROUP):
			(e as Node).set_physics_process(true)
	ev.set_physics_process(true)
	ev.begin_warn()
	ev.clock.warn = ev.data.warn_time
	print("[ally-show] view %s spots %s hero %s" % [ev.host.view_rect(), ev.spots, player.global_position])
	var dir := out.path_join("%s_%s" % [ev_name, tag])
	if shots > 0:
		DirAccess.make_dir_recursive_absolute(dir)
	var busy: Array = []
	var after: Array = []
	var shot_i := 0
	var times := PackedStringArray()
	var f := 0
	var window := ev.data.warn_time + (ev.show_node.after_time() if ev.show_node else 0.3)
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
