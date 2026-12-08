extends SceneTree
## 뛰기·땅굴 졸병 그림 비용 (규칙 12-02 그리기 호출 전후): 대마도에 왜구 졸병 둘을 두고 예고 하나씩을 동시에 시켜
## 예고 동안 프레임마다 잰다. mode jump = 지금 자료(뛰기), thrust = 예전 찌르기 (같은 판에서 공격만 바꿔 전후 비교).
## godot --path . --resolution 720x1280 -s res://tools/perf/leap_cost.gd -- <out(무시)> <jump|thrust>
## 결과 줄: LEAPCOST <mode> frames <n> draws_avg <n> draws_max <n> prims_avg <n> prims_max <n>

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const WAKO := preload("res://data/enemies/tsushima_wako.tres")


func _initialize() -> void:
	_run()


func _thrust() -> EnemyAttackData:
	var t := (WAKO.attack as EnemyAttackData).duplicate() as EnemyAttackData
	t.leap = false
	t.kind = EnemyAttackData.Kind.THRUST
	t.trigger_range = 170.0
	t.windup = 0.6
	t.length = 170.0
	t.width = 50.0
	return t


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var mode := a[1] if a.size() > 1 else "jump"
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, &"tsushima_1419", &"sejong")
	for i in 120:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	player.global_position = Vector2(120, 200)
	var es: Array[Enemy] = []
	for i in 2:
		var e: Enemy = ENEMY_SCENE.instantiate()
		e.data = WAKO
		sp.get_parent().add_child(e)
		e.global_position = Vector2(-140 + 260 * i, -120)
		e.target = player
		es.append(e)
	for i in 30:
		await process_frame
	for e in es:
		if mode == "thrust":
			e.attack.data = _thrust()
		e.attack.state = EnemyAttack.State.READY
		e.attack.begin_windup(e.global_position, player)
		EnemyActions.on_windup(e)
	var rows: Array = []
	while es.any(func(x: Enemy) -> bool: return is_instance_valid(x) and x.attack.state == EnemyAttack.State.WINDUP) and rows.size() < 400:
		await RenderingServer.frame_post_draw
		player.global_position = Vector2(120, 200)
		rows.append([RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	var d := 0.0
	var p := 0.0
	var dm := 0
	var pm := 0
	for r in rows:
		d += r[0]
		p += r[1]
		dm = maxi(dm, r[0])
		pm = maxi(pm, r[1])
	var n := maxi(rows.size(), 1)
	print("LEAPCOST %s frames %d draws_avg %.1f draws_max %d prims_avg %.0f prims_max %d" % [mode, rows.size(), d / n, dm, p / n, pm])
	quit()
