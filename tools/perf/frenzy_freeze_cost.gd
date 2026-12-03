extends SceneTree
## 광폭 들어가는 장면의 그리기 비용 (규칙 12-02: 새 연출은 같은 장면 전후 그리기 호출·도형 수): 우두머리 체력을 광폭 문턱 아래로
## 내린 순간부터 frames 프레임(기본 240 = 약 4초: 멈춤·확대·외침·재개까지) 재어 평균·최대를 낸다. int에도 있는 API만 쓴다.
## godot --path . --resolution 720x1280 -s res://tools/perf/frenzy_freeze_cost.gd -- <무대> <영웅> [frames]
## 결과 줄: FREEZECOST <무대> frames <n> paused_frames <n> draws_avg <n> draws_max <n> prims_avg <n> prims_max <n>


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var stage := StringName(a[0] if a.size() > 0 else "hansan_1592")
	var hero := StringName(a[1] if a.size() > 1 else "yi_sun_sin")
	var n := int(a[2]) if a.size() > 2 else 240
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, stage, hero)
	for i in 120:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	var home := Vector2(0, -130)
	var hold := func() -> void:
		if is_instance_valid(e):
			e.global_position = home
		player.global_position = Vector2(0, 130)
	for c in sp.breather.get_connections():  # 단계 문턱에서 강화 고르기 화면이 뜨지 않게
		sp.breather.disconnect(c["callable"])
	for i in 150:
		await process_frame
		hold.call()
		if is_instance_valid(e) and e.attack:
			e.attack.hold_left = 9.0
	e.health.current = int(e.health.max * 0.34)
	e.health.damage(int(e.health.max * 0.02))  # 마지막 단계로
	for i in 90:
		await process_frame
		hold.call()
	var f := BossFrenzy.data_of(e)
	e.health.current = int(e.health.max * ((f.hp_frac if f else 0.25) + 0.02))
	if e.attack:
		e.attack.hold_left = 0.0
		e.attack.cancel()
	e.health.damage(int(e.health.max * 0.03))  # 문턱 아래로: 광폭
	var sum_d := 0.0
	var sum_p := 0.0
	var max_d := 0
	var max_p := 0
	var pf := 0
	for i in n:
		await process_frame
		hold.call()
		if self.paused:
			pf += 1
		var d := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		var p := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		sum_d += d
		sum_p += p
		max_d = maxi(max_d, d)
		max_p = maxi(max_p, p)
	print("FREEZECOST %s frames %d paused_frames %d draws_avg %d draws_max %d prims_avg %d prims_max %d" % [stage, n, pf,
		roundi(sum_d / n), max_d, roundi(sum_p / n), max_p])
	quit()
