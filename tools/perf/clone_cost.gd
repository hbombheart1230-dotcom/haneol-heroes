extends SceneTree
## 분신 그림 비용·모습 (규칙 12-02 그리기 호출 전후): 노량에 붉은 자객 하나를 두고 mode on = 나뉨 (가짜 둘), off = 안 나뉨.
## 30프레임 재고 끝 프레임을 <out>/clone_<mode>.png로. 영웅은 멈춤 (치지 않게).
## godot --path . --resolution 720x1280 -s res://tools/perf/clone_cost.gd -- <out 폴더> <on|off>
## 결과 줄: CLONECOST <mode> frames <n> draws_avg <n> draws_max <n> prims_avg <n>

const ASSASSIN := preload("res://data/enemies/noryang_assassin.tres")


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out := a[0] if a.size() > 0 else "user://"
	var on := (a[1] if a.size() > 1 else "on") == "on"
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, &"noryang_1598", &"yi_sun_sin")
	for i in 120:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	player.process_mode = Node.PROCESS_MODE_DISABLED
	sp.active = false
	var e := sp.spawn_at(ASSASSIN, player.global_position + Vector2(0, -420))
	var n := e.get_node(String(EnemyClones.NODE)) as EnemyClones
	n.set_physics_process(false)
	for i in 10:
		await process_frame
	if on:
		n.split(player.global_position)
	var rows: Array = []
	for i in 30:
		await RenderingServer.frame_post_draw
		rows.append([RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	root.get_viewport().get_texture().get_image().save_png(out.path_join("clone_%s.png" % ("on" if on else "off")))
	var d := 0.0
	var p := 0.0
	var dm := 0
	for r in rows:
		d += r[0]
		p += r[1]
		dm = maxi(dm, r[0])
	print("CLONECOST %s frames %d draws_avg %.1f draws_max %d prims_avg %.0f" % ["on" if on else "off", rows.size(), d / 30.0, dm, p / 30.0])
	quit()
