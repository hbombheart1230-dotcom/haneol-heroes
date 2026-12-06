extends SceneTree
## 예고 보이기 고침 넷(12-07) 전후 그리기 비용과 장면: 판 처음부터 n프레임(기본 1200 ≈ 20초) 영웅을 세워 두고(무적) 잰다.
## 장면: (가) 1.2초 첫 띠, (나) 영웅 160px 안 적이 예고 중인 첫 순간(4초 뒤), (다) 화면 밖 쏘기 예고 첫 순간 — out 폴더에 png.
## 같은 도구를 고치기 전 가지(probe/tell-before)에서도 돌려 짝을 본다. 고치기 전 코드에도 있는 API만 쓴다.
## godot --path . --resolution 720x1280 -s res://tools/perf/tell_clarity_cost.gd -- <무대> <영웅> [frames] [out 폴더]
## 결과 줄: TELLCOST <무대> frames <n> draws_avg <n> draws_max <n> prims_avg <n> | shots <이름들>


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var stage := StringName(a[0] if a.size() > 0 else "manchuria_395")
	var hero := StringName(a[1] if a.size() > 1 else "gwanggaeto")
	var n := int(a[2]) if a.size() > 2 else 1200
	var out := a[3] if a.size() > 3 else ""
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	Engine.physics_ticks_per_second = 60
	Engine.max_fps = 60
	seed(7)
	var main: Node = await ShotStage.open(self, stage, hero)
	(main.get_node("EnemySpawner") as EnemySpawner).active = true  # ShotStage는 끄고 연다: 실제 판처럼 물결을 돌린다
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	var sum_d := 0.0
	var sum_p := 0.0
	var max_d := 0
	var shots: PackedStringArray = []
	var t := 0.0
	for i in n:
		await process_frame
		t += 1.0 / 60.0
		var d := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		sum_d += d
		sum_p += int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		max_d = maxi(max_d, d)
		if out == "":
			continue
		if not shots.has("a_banner") and t >= 1.2:
			_shot(out, "a_banner", stage, shots)
		elif not shots.has("b_near") and t >= 4.0 and _near_windup(player):
			_shot(out, "b_near", stage, shots)
		elif not shots.has("c_offscreen") and t >= 2.0 and _offscreen_shoot(player):
			_shot(out, "c_offscreen", stage, shots)
	print("TELLCOST %s frames %d draws_avg %d draws_max %d prims_avg %d | shots %s" % [stage, n, roundi(sum_d / n), max_d,
		roundi(sum_p / n), ",".join(shots)])
	quit()


func _shot(out: String, tag: String, stage: StringName, shots: PackedStringArray) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	root.get_texture().get_image().save_png(out.path_join("tell_%s_%s.png" % [tag, stage]))
	shots.append(tag)


func _windups() -> Array:
	return root.get_tree().get_nodes_in_group(Enemy.GROUP).filter(func(o: Node) -> bool:
		var e := o as Enemy
		return e and is_instance_valid(e) and e.attack and e.attack.state == EnemyAttack.State.WINDUP and e.attack.windup_ratio() > 0.5)


func _near_windup(p: Player) -> bool:
	return _windups().any(func(e: Enemy) -> bool: return not e.attack.is_shoot() and e.global_position.distance_to(p.global_position) <= 120.0)


func _offscreen_shoot(p: Player) -> bool:
	var xf := root.get_canvas_transform()
	var vr := Rect2(Vector2.ZERO, root.get_visible_rect().size)
	return _windups().any(func(e: Enemy) -> bool: return e.attack.is_shoot() and not vr.has_point(xf * e.global_position) \
		and e.global_position.distance_to(p.global_position) <= 900.0)
