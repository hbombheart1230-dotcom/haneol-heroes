extends SceneTree
## 곧 맞을 예고 전후 (TellFirst): 진짜 무대에 같은 순간을 멈춰 두고 first_width 1.0(끔)과 지금 값(켬)으로 찍는다.
## 영웅이 밟은 예고 둘(먼저·나중)과 안 닿는 예고 하나. 먼저 칠 적은 칸마다 정한다 (원·부채꼴·긴 띠).
## capture.yml: script=res://tools/shots/tell_first_shot.gd args="{OUT} <무대:먼저 칠 적:졸병[:공격 종류 수]> ..." resolution=540x960
## 결과: <OUT>/<번호>_<무대>_<적>_{off,on}_{300,120}.png (남은 ms), 줄 "[tell-first] … draws=… near=…"


func _initialize() -> void:
	_run()


func _process(_delta: float) -> bool:  # 도구가 멎으면 스스로 끝낸다
	return Time.get_ticks_msec() > 900000


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_tell_%d.cfg" % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(a[0])
	if a.size() > 2 and not a[1].is_valid_int():  # 무대마다 새로 띄운다 (한 실행에서 무대를 바꾸면 앞 무대 바닥이 남는다)
		for i in range(1, a.size()):
			var said := []
			OS.execute(OS.get_executable_path(), ["--path", ProjectSettings.globalize_path("res://"), "--resolution", "%dx%d" % [root.size.x, root.size.y],
				"-s", "res://tools/shots/tell_first_shot.gd", "--", a[0], str(i), a[i]], said, true)
			for line: String in "".join(said).split("\n"):
				if line.contains("[tell-first]") or line.contains("ERROR"):
					print(line)
	else:
		await _scene(a[0], int(a[1]), a[2].split(":"))
	quit()


func _scene(out: String, no: int, w: PackedStringArray) -> void:
	var main := await ShotStage.open(self, StringName(w[0]))
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var p := main.get_node("Player") as Player
	p.grant_invulnerability(999.0)
	p.process_mode = Node.PROCESS_MODE_DISABLED
	await create_timer(4.5, true, false, true).timeout
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	var at := p.global_position
	var list: Array[Enemy] = []
	for s: Array in [[w[1], Vector2(-95, -40), at, 0.0], [w[2], Vector2(80, -60), at + Vector2(22, -12), 0.25], [w[2], Vector2(120, 110), at + Vector2(120, 80), 0.1]]:
		var e := sp.spawn_at(load("res://data/enemies/%s.tres" % s[0]) as EnemyData, at + s[1])
		e.process_mode = Node.PROCESS_MODE_DISABLED
		e.attack.hold_left = 0.0
		if list.is_empty() and w.size() > 3:  # 먼저 칠 적이 가진 공격 가운데 그 종류
			for q: EnemyAttackData in [e.attack.data] + Array(e.attack.patterns):
				if q and q.kind == int(w[3]):
					e.attack.data = q
					break
		e.attack.state = EnemyAttack.State.READY
		if not EnemyAttackPhase.begin(e.attack, e.global_position, p):
			print("[tell-first] 시작 못함 ", s[0])
		e.attack.target_point = s[2]
		e.set_meta(&"later", s[3])
		list.append(e)
	var st := TelegraphStyleData.default()
	var on := st.first_width
	for left: float in [0.3, 0.12]:
		for e in list:
			e.attack._timer = left + float(e.get_meta(&"later"))
		for width: float in [1.0, on]:
			st.first_width = width
			TellFirst.forget()
			TelegraphPaint.clear_cache()
			await process_frame
			for e in list:
				e.queue_redraw()
				var r := e.get_node(^"TelegraphRim") as TelegraphRim
				r._serial = -1  # 스밈 없이 바로
				r._rank()
				r.queue_redraw()
				r.fill_top.queue_redraw()
			await process_frame
			await RenderingServer.frame_post_draw
			var tag := "on" if width > 1.0 else "off"
			print("[tell-first] %s %s %s %d draws=%d near=%s" % [w[0], w[1], tag, roundi(left * 1000.0),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), str(list.map(func(x: Enemy) -> int: return TellFirst.near(x)))])
			root.get_texture().get_image().save_png("%s/%d_%s_%s_%s_%d.png" % [out, no, w[0], w[1], tag, roundi(left * 1000.0)])
	st.first_width = on
	main.free()
	await process_frame
