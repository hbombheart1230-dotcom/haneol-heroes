extends SceneTree
## 겹친 졸병 띠 예고 전후 (TelegraphOverlap): 실제 main(한산) 바닥에 졸병을 영웅 둘레에 세워 차례로 겨누게 한 뒤,
## 멈춘 같은 순간을 끔·켬으로 찍고 그리기 호출 수를 적는다.
## godot --path . --resolution 720x1280 -s res://tools/shots/tell_overlap_shot.gd -- <출력 폴더> [판 id] [졸병 .tres] [수+수]
## (12-22 판 고르기: 한산·노량·4군 6진 바닥에서 같은 무리를 전/후로)
## 로그 줄 "[overlap] n=<겨눈 수> <off|on> draws=.. prims=.. quiet=.."


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0]
	var stage := StringName(args[1]) if args.size() > 1 else &"hansan_1592"
	var path := args[2] if args.size() > 2 else "res://data/enemies/waegun_soldier.tres"
	var counts: Array = Array(args[3].split("+")).map(func(x: String) -> int: return x.to_int()) if args.size() > 3 else [4, 7]
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
	var main := await ShotStage.open(self, stage)
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(999.0)
	player.process_mode = Node.PROCESS_MODE_DISABLED  # 자동 공격이 졸병을 치지 않게
	await _wait(4.5)
	var data := load(path) as EnemyData
	for count: int in counts:
		var list: Array[Enemy] = []
		for i in count:
			var e := spawner.spawn_at(data, player.global_position + Vector2.from_angle(TAU * i / count + 0.35) * 130.0)
			e.process_mode = Node.PROCESS_MODE_DISABLED  # 제자리에서 예고만 (시간은 아래에서 손으로)
			list.append(e)
		await _wait(0.8)
		for i in list.size():
			var a := list[i].attack
			a.state = EnemyAttack.State.READY
			a.begin_windup(list[i].global_position, player)
			a.tick(0.05 * (list.size() - i), list[i].global_position, player)  # 겨눈 시간을 어긋나게
		for on in [false, true]:
			TelegraphStyleData.default().overlap_thin = on
			TelegraphOverlap.forget()
			for e in list:
				e.queue_redraw()
				for c in e.get_children():
					if c is TelegraphRim:
						c.queue_redraw()
			await process_frame
			await process_frame
			await RenderingServer.frame_post_draw
			var quiet := list.filter(func(x: Enemy) -> bool: return TelegraphOverlap.quiet(x)).size()
			var tag := "on" if on else "off"
			print("[overlap] n=%d %s draws=%d prims=%d quiet=%d" % [count, tag,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), quiet])
			root.get_texture().get_image().save_png("%s/n%d_%s.png" % [out, count, tag])
		for e in list:
			e.queue_free()
		await _wait(0.5)
	quit()


func _wait(sec: float) -> void:
	await create_timer(sec, true, false, true).timeout
