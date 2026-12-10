extends SceneTree
## 분신 그림 비용·모습 (규칙 12-02 그리기 호출 전후): 노량에 붉은 자객 하나를 두고 mode on = 나뉨 (가짜 둘), off = 안 나뉨.
## 30프레임 재고 끝 프레임을 <out>/clone_<mode>.png로. 영웅은 멈춤 (치지 않게).
## mode dash = 노량 검은 닌자가 영웅 내닫기를 따라 내닫는 동안 (잔상), nodash = 같은 판 안 따라 함.
## godot --path . --resolution 720x1280 -s res://tools/perf/clone_cost.gd -- <out 폴더> <on|off|dash|nodash>
## 결과 줄: CLONECOST <mode> frames <n> draws_avg <n> draws_max <n> prims_avg <n>

const ASSASSIN := preload("res://data/enemies/noryang_assassin.tres")
const NINJA := preload("res://data/enemies/noryang_dark_ninja.tres")
const VETERAN := preload("res://data/enemies/silla_wae_veteran.tres")  # mode cry = 신라 고참 떼 함성 돌격 (넷), nocry = 안 외침
const SOLDIER := preload("res://data/enemies/silla_wae_soldier.tres")


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out := a[0] if a.size() > 0 else "user://"
	var mode := a[1] if a.size() > 1 else "on"
	var on := mode == "on" or mode == "dash" or mode == "cry"
	var cry := mode == "cry" or mode == "nocry"
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, &"silla_relief_400" if cry else &"noryang_1598", &"gwanggaeto" if cry else &"yi_sun_sin")
	for i in 120:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	player.process_mode = Node.PROCESS_MODE_DISABLED
	sp.active = false
	var ninja := mode == "dash" or mode == "nodash"
	var e := sp.spawn_at(VETERAN if cry else (NINJA if ninja else ASSASSIN), player.global_position + Vector2(0, -260 if (ninja or cry) else -420))
	if cry:
		for i in 3:
			sp.spawn_at(SOLDIER, player.global_position + Vector2(-110 + 110 * i, -300))
	var n := e.get_node_or_null(String(EnemyClones.NODE)) as EnemyClones
	if n:
		n.set_physics_process(false)
	for i in 10:
		await process_frame
	if on and n:
		n.split(player.global_position)
	if cry:
		var gc := e.get_node(String(GroupCharge.NODE)) as GroupCharge
		gc.set_physics_process(false)
		if on:
			gc.charge_now(player)
	if on and ninja:
		var dc := e.get_node(String(EnemyDashCopy.NODE)) as EnemyDashCopy
		dc.on_hero_dash(Vector2.RIGHT)
	var rows: Array = []
	for i in 30:
		await RenderingServer.frame_post_draw
		rows.append([RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	root.get_viewport().get_texture().get_image().save_png(out.path_join("clone_%s.png" % mode))
	var d := 0.0
	var p := 0.0
	var dm := 0
	for r in rows:
		d += r[0]
		p += r[1]
		dm = maxi(dm, r[0])
	print("CLONECOST %s frames %d draws_avg %.1f draws_max %d prims_avg %.0f" % [mode, rows.size(), d / 30.0, dm, p / 30.0])
	quit()
