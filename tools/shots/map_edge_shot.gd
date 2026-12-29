extends SceneTree
## 지도 위·아래 끝 정지 그림 (37): 구역마다 걸을 수 있는 가장 위·가장 아래에 영웅을 세워 가만히 한 장, 큰 타로 민 틀(_s), 광폭 멈춤처럼 끝 너머로 옮긴 틀(_f).
## 구역은 게임과 같은 길(ZoneHop)로 입힌다 (물들임·문·가장자리까지). HH_SPILL=1이면 그 전장의 map_spill을 켜고 찍는다.
## godot --path . --resolution 540x960 -s res://tools/shots/map_edge_shot.gd -- <출력 폴더> <전장>...
## 줄: MEDGE <전장> z<n> top|bot <자리> draws <n> 밖 <지도 밖으로 보이는 px>


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	for i in range(1, a.size()):
		var st := load("res://data/stages/%s.tres" % a[i]) as StageTheme
		if OS.get_environment("HH_SPILL") == "1":
			st.map_spill = true
		GameSettings.settings_path = OS.get_user_data_dir() + "/probe_%d_%d.cfg" % [OS.get_process_id(), i]  # 전장마다 새 저장: 같은 파일이면 main이 저장된 첫 전장으로 되돌린다
		var main: Node = await ShotStage.open(self, StringName(a[i]), &"gwanggaeto")
		if main.run_config.stage.id != st.id:
			printerr("MEDGE 다른 전장이 열림: %s (바란 것 %s)" % [main.run_config.stage.id, st.id])
		for k in 330:  # 시작 띠가 걷힐 때까지
			await process_frame
			_calm(main)
		var hop: ZoneHop = null
		for c in main.get_children():
			if c is ZoneHop:
				hop = c
		for n in maxi(st.zones.size(), 1):
			var poly := st.walk_area
			if n < st.zones.size():
				hop.plan.current = n
				hop._apply(st.zones[n], true)
				if st.zones[n].walk_area.size() >= 3:
					poly = st.zones[n].walk_area
			for top: bool in [true, false]:
				await _edge(main, "%s/%s_z%d_%s" % [a[0], a[i], n, "top" if top else "bot"], poly, top)
		main.free()
		for k in 5:
			await process_frame
	quit()


func _edge(main: Node, path: String, poly: PackedVector2Array, top: bool) -> void:
	var y := INF if top else -INF
	for p in poly:
		y = minf(y, p.y) if top else maxf(y, p.y)
	var xs := 0.0
	var count := 0
	for p in poly:
		if absf(p.y - y) < 30.0:
			xs += p.x
			count += 1
	var at := Vector2(xs / count, y + (6.0 if top else -6.0))
	ShotStage.move_hero(main, at)
	for k in 30:
		await process_frame
		_calm(main)
	var cam := main.get_node("Player/Camera2D") as Camera2D
	var map := (main.get_node("Arena") as Arena).map.rect
	await _save(path + "_a.jpg")
	var view := cam.get_canvas_transform().affine_inverse() * cam.get_viewport_rect()
	var out := map.position.y - view.position.y if top else view.end.y - map.end.y
	print("MEDGE %s %s draws %d 밖 %.0f" % [path.get_file(), at, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), out])
	var fb := Feedback.instance
	fb.set_process(false)  # 큰 타의 가장 먼 틀을 세워 둔다: 흔들림 끝 + 막타 밀림
	cam.offset = Vector2(8.0, (fb.max_shake + fb.feel.finisher_kick_px) * (-1.0 if top else 1.0))
	await process_frame
	await _save(path + "_s.jpg")
	var zoom := cam.zoom  # 광폭 멈춤: 끝에 선 우두머리를 가운데로 옮기고 다가간 틀 (가장 멀리 나가는 때)
	cam.zoom = zoom * 1.35
	cam.offset = Vector2(0.0, 250.0 * (-1.0 if top else 1.0))
	await process_frame
	await _save(path + "_f.jpg")
	cam.zoom = zoom
	cam.offset = Vector2.ZERO
	fb.set_process(true)


func _save(p: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(p, 0.86)


func _calm(main: Node) -> void:
	paused = false
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.active = false
	for e in sp.get_children():
		if e is Enemy:
			e.free()
	(main.get_node("Player") as Player).grant_invulnerability(9999.0)
