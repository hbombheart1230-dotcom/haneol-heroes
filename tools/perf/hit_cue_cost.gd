extends SceneTree
## 맞은 까닭 표시(HitCue, 18.1 시험판) 그리기 비용 (규칙 12-02: 새 연출은 켰을 때·껐을 때 그리기 호출·도형 수).
## 같은 판에서 같은 가짜 맞음(0.5초마다, 가장 가까운 적 쪽)을 넣으며 끔 n프레임 → 켬 n프레임을 잰다. out을 주면 켬 장면 한 장.
## godot --path . --resolution 720x1280 -s res://tools/perf/hit_cue_cost.gd -- <무대> <영웅> [frames] [out 폴더]
## 결과 줄: HITCUECOST <무대> off|on frames <n> draws_avg <n> draws_max <n> prims_avg <n> prims_max <n>


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var stage := StringName(a[0] if a.size() > 0 else "manchuria_395")
	var hero := StringName(a[1] if a.size() > 1 else "gwanggaeto")
	var n := int(a[2]) if a.size() > 2 else 240
	var out := a[3] if a.size() > 3 else ""
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	HitRecordLog.force = true
	HitRecordLog.dir = "user://hitlog_probe"
	seed(5)
	var main: Node = await ShotStage.open(self, stage, hero)
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	for i in 240:
		await process_frame
	var log := main.get_node("HitRecordLog") as HitRecordLog
	var tags := ["몸통", "화살 · 화면 밖", "반격", "근접"]
	for on in [false, true]:
		GameSettings.hit_cue = on
		var sum_d := 0.0
		var sum_p := 0.0
		var max_d := 0
		var max_p := 0
		for i in n:
			if i % 30 == 0:
				log.recorded.emit({"dir": _toward_nearest(player), "tag": tags[(i / 30) % tags.size()]})
			await process_frame
			var d := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
			var p := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
			sum_d += d
			sum_p += p
			max_d = maxi(max_d, d)
			max_p = maxi(max_p, p)
			if on and out != "" and i == 40:
				DirAccess.make_dir_recursive_absolute(out)
				root.get_texture().get_image().save_png(out.path_join("hit_cue_%s.png" % stage))
		print("HITCUECOST %s %s frames %d draws_avg %d draws_max %d prims_avg %d prims_max %d" % [stage, "on" if on else "off", n,
			roundi(sum_d / n), max_d, roundi(sum_p / n), max_p])
	quit()


func _toward_nearest(p: Player) -> Vector2:
	var best := Vector2.RIGHT
	var bd := INF
	for o in p.get_tree().get_nodes_in_group(Enemy.GROUP):
		var e := o as Enemy
		if e and is_instance_valid(e) and e.global_position.distance_to(p.global_position) < bd:
			bd = e.global_position.distance_to(p.global_position)
			best = (e.global_position - p.global_position).normalized()
	return best
