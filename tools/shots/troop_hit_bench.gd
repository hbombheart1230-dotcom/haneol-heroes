extends SceneTree
## 졸개 '친 순간' 군중 비용 (12-17, 메인 '군중 = S20 끊김 자리'): 무적 영웅 둘레에 졸개 N명이 계속 친다. 틀마다 그리기 호출·
## 처리 시간(Performance.TIME_PROCESS)·층 조각 수를 재 평균·최대를 낸다. old = 스위치 '적군 효과' 지금 (끔).
## godot --path . --resolution 360x640 --fixed-fps 60 -s res://tools/shots/troop_hit_bench.gd -- [old] [N]
## 결과 줄: TROOPBENCH <new|old> n <N> draws_avg <f> draws_max <n> proc_ms_avg <f> proc_ms_max <f> live_avg <f> live_max <n> strikes <n>

const FOES := ["waegun_soldier", "waegun_heavy", "waegun_gunner", "waegun_soldier", "waegun_captain"]


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var old := a.size() > 0 and a[0] == "old"
	var n := int(a[1]) if a.size() > 1 else 30
	if old:
		TroopHitData.get_default().on = false
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	seed(11)
	var main: Node = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	for i in 90:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	player.set_physics_process(false)
	for c in ["AutoAttack", "SkillCaster"]:
		var node := player.get_node_or_null(c)
		if node:
			node.process_mode = Node.PROCESS_MODE_DISABLED
	sp.active = false
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	for i in n:
		var d := load("res://data/enemies/%s.tres" % FOES[i % FOES.size()]) as EnemyData
		sp.spawn_at(d, player.global_position + Vector2.from_angle(TAU * i / n) * (110.0 + 40.0 * (i % 3)), Callable(), true)
	for i in 60:
		await process_frame
	var s0 := TroopHitFx.strike_count
	var draws := []
	var procs := []
	var lives := []
	for i in 600:
		await process_frame
		draws.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		procs.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		var l := MetaRef.live(Feedback.instance, PaintFlashLayer.META) as PaintFlashLayer
		lives.append(l.live_count() if l else 0)
	print("TROOPBENCH %s n %d draws_avg %.1f draws_max %d proc_ms_avg %.2f proc_ms_max %.2f live_avg %.1f live_max %d strikes %d" % [
		"old" if old else "new", n, _avg(draws), draws.max(), _avg(procs), procs.max(), _avg(lives), lives.max(),
		TroopHitFx.strike_count - s0])
	_micro()
	quit()


## 층 하나를 꽉 채운(CAP 조각) 최악의 틀 하나의 스크립트 비용: 한 걸음 + 세 층 그리기 (µs, 1000번 평균).
func _micro() -> void:
	var l := PaintFlashLayer.new()
	root.add_child(l)
	var d := TroopHitData.get_default()
	var texs := [d.flash_art, d.arc_art, d.splat_art, d.star_art, d.spark_art]
	for i in PaintFlashLayer.CAP:
		l.put((i % 3) as PaintFlashLayer.Layer, texs[i % texs.size()], Vector2(i, i), Vector2.ONE, Vector2(40, 40), 0.3, 0.3, 999.0, Color.WHITE)
	var t0 := Time.get_ticks_usec()
	for k in 1000:
		l.step(0.0001)
	var t1 := Time.get_ticks_usec()
	for k in 1000:
		l._draw_layer(l, PaintFlashLayer.Layer.TOP)
		l._draw_layer(l, PaintFlashLayer.Layer.ADD)
		l._draw_layer(l, PaintFlashLayer.Layer.FLOOR)
		RenderingServer.canvas_item_clear(l.get_canvas_item())
	var t2 := Time.get_ticks_usec()
	print("TROOPMICRO cap %d step_us %.1f draw_us %.1f" % [PaintFlashLayer.CAP, (t1 - t0) / 1000.0, (t2 - t1) / 1000.0])


func _avg(v: Array) -> float:
	var s := 0.0
	for x in v:
		s += float(x)
	return s / maxf(v.size(), 1.0)
