extends SceneTree
## 대마도 무리 뛰어내리기 그림·비용 (사용자 12-08 "뛰어 들어오는 애들이 안 보임"): 영웅을 왜구 배 곁에 두고 누더기 왜구 넷 + 배에서 셋이
## 함께 뛰어 영웅 둘레 고리에 떨어지는 2초를 세 프레임마다 찍는다 (<out>/gl_###.png). mode off = 같은 판 무리 박자 없음 (비용 비교).
## godot --path . --resolution 720x1280 -s res://tools/shots/group_leap_gif.gd -- <out 폴더> <on|off>
## 결과 줄: GLCOST <mode> frames <n> draws_avg <n> draws_max <n> prims_avg <n> entry <n>

const WAKO := preload("res://data/enemies/tsushima_wako.tres")


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out := a[0] if a.size() > 0 else "user://"
	var on := (a[1] if a.size() > 1 else "on") == "on"
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, &"tsushima_1419", &"sejong")
	for i in 120:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	player.process_mode = Node.PROCESS_MODE_DISABLED
	sp.active = false
	var arena := main.get_node("Arena")
	var layer: LandmarkLayer = arena.get("landmarks")
	var boat := layer.to_global(layer.items[0].position) if layer and not layer.items.is_empty() else Vector2(-260, 320)
	player.global_position = boat + Vector2(330, -120)  # 배가 화면 안에 들게
	for c in main.get_children():
		if c is Camera2D:
			(c as Camera2D).global_position = player.global_position
	var ws: Array[Enemy] = []
	for i in 4:
		var e := sp.spawn_at(WAKO, player.global_position + Vector2.from_angle(-PI * 0.5 + (i - 1.5) * 0.5) * 480.0)
		e.attack.hold_left = 99.0  # 무리 박자 전엔 안 침 (박자가 hold를 푼다)
		ws.append(e)
	for i in 20:
		await process_frame
	var lead := ws[0].get_node(String(GroupCharge.NODE)) as GroupCharge
	for e in ws:
		(e.get_node(String(GroupCharge.NODE)) as GroupCharge).set_physics_process(false)
	var before := sp.get_child_count()
	if on:
		lead.charge_now(player)
	var rows: Array = []
	for i in 96:
		await RenderingServer.frame_post_draw
		rows.append([RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		if on and i % 3 == 0:
			root.get_viewport().get_texture().get_image().save_png(out.path_join("gl_%03d.png" % (i / 3)))
	var d := 0.0
	var p := 0.0
	var dm := 0
	for r in rows:
		d += r[0]
		p += r[1]
		dm = maxi(dm, r[0])
	var w := sp.waves
	print("GLDBG charges %d waves %s index %d layer %s items %d boat %s hero %s" % [lead.charges, str(w != null), w.index if w else -9, str(layer != null), layer.items.size() if layer else -1, str(boat), str(player.global_position)])
	print("GLCOST %s frames %d draws_avg %.1f draws_max %d prims_avg %.0f entry %d" % ["on" if on else "off", rows.size(), d / rows.size(), dm, p / rows.size(), sp.get_child_count() - before])
	quit()
