extends SceneTree
## 우두머리 원거리 견제 장면의 그리기 비용 (규칙 12-02: 같은 장면 전후 그리기 호출·도형 수): 우두머리를 마지막 앞 단계(체력 60%)로
## 내리고 영웅을 원거리 거리에 붙잡아 둔 채 frames 프레임(기본 600 = 약 10초) 우두머리가 마음대로 치게 두고 평균·최대를 낸다.
## int에도 있는 API만 쓴다 (고치기 전 가지에서도 같은 장면). 영웅은 무적.
## godot --path . --resolution 720x1280 -s res://tools/perf/boss_ranged_cost.gd -- <무대> <영웅> <거리 px> [난이도 0·1·2] [frames]
## 결과 줄: RANGEDCOST <무대> mode <n> dist <px> frames <n> draws_avg <n> draws_max <n> prims_avg <n> prims_max <n>


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var stage := StringName(a[0] if a.size() > 0 else "hansan_1592")
	var hero := StringName(a[1] if a.size() > 1 else "yi_sun_sin")
	var dist := float(a[2]) if a.size() > 2 else 420.0
	var mode := int(a[3]) if a.size() > 3 else 2
	var n := int(a[4]) if a.size() > 4 else 600
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, stage, hero)
	for i in 120:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(99999.0)
	sp.difficulty_mode = mode
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	var spot := player.global_position
	var hold := func() -> void:  # 영웅만 붙잡는다: 우두머리와 거리 dist (우두머리는 마음대로)
		player.grant_invulnerability(99999.0)
		if is_instance_valid(e):
			var off := spot - e.global_position
			player.global_position = e.global_position + (off.normalized() if off.length() > 1.0 else Vector2.DOWN) * dist
	for c in sp.breather.get_connections():  # 단계 문턱에서 강화 고르기 화면이 뜨지 않게
		sp.breather.disconnect(c["callable"])
	for i in 120:
		await process_frame
		hold.call()
	e.health.current = int(e.health.max * 0.62)
	e.health.damage(int(e.health.max * 0.02))  # 가운데 단계로
	var sum_d := 0.0
	var sum_p := 0.0
	var max_d := 0
	var max_p := 0
	for i in n:
		await process_frame
		hold.call()
		var d := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		var p := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		sum_d += d
		sum_p += p
		max_d = maxi(max_d, d)
		max_p = maxi(max_p, p)
	print("RANGEDCOST %s mode %d dist %d frames %d draws_avg %d draws_max %d prims_avg %d prims_max %d" % [stage, mode, dist, n,
		roundi(sum_d / n), max_d, roundi(sum_p / n), max_p])
	quit()
