extends SceneTree
## 판 시작 3.5초를 틀마다 잰다 (끊김 37): 예열을 하나씩 빼며 어느 것이 긴 틀을 만드는지 가른다. 게임 코드는 건드리지 않는다.
## 앱을 새로 켠 첫 판이라야 하므로 변형마다 Godot을 새로 띄운다 (all).
## godot --path . --resolution 270x480 -s res://tools/perf/start_frames.gd -- all [빼기 이름+…|-] [되풀이]
##   ahead: 전장 목록에서 미리 데우고(HeroWarmAhead) 시작한 판. 목록에서 든 시간·가장 긴 틀·메모리는 STARTA 줄
##   한 판만: -- one <전장> <영웅> <빼기: none·text·tex·flow·pick·rigs·foes>
## 줄: STARTF <영웅> <빼기> <화면> | 0~0.8초 합·최대 | 0.8~3.5초 합·최대·30ms 넘은 틀 | 글자 수 / 처음 나오는 글자 수 | 그림 메모리 MB 처음→끝
## 클라우드(소프트웨어 그리기)에서는 화면 있는 줄의 ms를 폰과 견주지 말 것: 헤드리스 줄(스크립트·글자 만들기만)과 빼기끼리만 견준다.

const RUNS := [["gyeongbokgung_1433", "sejong"], ["chochungdo2_garden", "shin_saimdang"], ["silla_relief_400", "gwanggaeto"]]
const CUTS := ["none", "text", "tex", "flow", "pick", "rigs", "foes", "ahead"]


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() >= 4 and a[0] == "one":
		_one(StringName(a[1]), StringName(a[2]), a[3])
	else:
		_all(a)


func _all(a: PackedStringArray) -> void:
	var cuts: Array = Array(a[1].split("+")) if a.size() > 1 and a[1] != "-" else CUTS
	for rep in int(a[2]) if a.size() > 2 else 2:
		for r: Array in RUNS:
			for cut: String in cuts:
				for mode in [["--headless"], ["--rendering-driver", "opengl3"]]:
					var out: Array = []
					OS.execute(OS.get_executable_path(), PackedStringArray(mode + ["--path", ProjectSettings.globalize_path("res://"),
						"--resolution", "270x480", "--audio-driver", "Dummy", "-s", "res://tools/perf/start_frames.gd", "--", "one", r[0], r[1], cut]), out, true)
					for line: String in String(out[0]).split("\n"):
						if line.begins_with("START") or line.contains("SCRIPT ERROR") or line.contains("Parse Error"):
							print(line)
	quit()


func _one(stage: StringName, hero: StringName, cut: String) -> void:
	GameSettings.settings_path = OS.get_user_data_dir() + "/start_frames.cfg"
	DirAccess.remove_absolute(GameSettings.settings_path)
	ShotStage.skip_menus(stage, hero)
	var ahead := cut == "ahead"
	if ahead:
		HeroWarmAhead.force = true
		GameSettings.want_stage_list = true
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	if ahead:
		await _list(main, stage)
	var glyphs := _cut(main, cut)
	var tex0 := Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0
	var sums := [0.0, 0.0]
	var tops := [0.0, 0.0]
	var over := 0
	var long: PackedStringArray = PackedStringArray()
	var t0 := Time.get_ticks_usec()
	var last := t0
	await process_frame
	while last - t0 < 3500000:
		await process_frame
		var now := Time.get_ticks_usec()
		var ms := (now - last) / 1000.0
		var at := (last - t0) / 1000000.0
		var k := 0 if at < 0.8 else 1
		sums[k] += ms
		tops[k] = maxf(tops[k], ms)
		over += int(k == 1 and ms > 30.0)
		if ms > 30.0:
			long.append("%.2f:%.0f" % [at, ms])
		last = now
	print("STARTF %s %s %s | %.0f %.0f | %.0f %.0f %d | %d/%d | %.0f>%.0f | %s" % [hero, cut, DisplayServer.get_name(), sums[0], tops[0], sums[1], tops[1], over,
		glyphs.x, glyphs.y, tex0, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, " ".join(long).left(400)])
	main.queue_free()
	await process_frame
	quit()


## 전장 목록에서 다 데울 때까지 기다렸다가 전장을 고른다.
func _list(main: Node, stage: StringName) -> void:
	var m0 := Vector2(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED), Performance.get_monitor(Performance.MEMORY_STATIC)) / 1048576.0
	for i in 20:
		await process_frame
	var n := main.get_node_or_null(HeroWarmAhead.NODE) as HeroWarmAhead
	var tasks := PackedStringArray()
	if n:  # 일 하나가 드는 시간 (예산을 넘기는 것이 있나): 도구가 대신 하나씩 돌린다
		n.set_process(false)
		while not n._tasks.is_empty():
			var a := Time.get_ticks_usec()
			(n._tasks.pop_front() as Callable).call()
			tasks.append("%.1f" % ((Time.get_ticks_usec() - a) / 1000.0))
		n.set_process(true)
	var t0 := Time.get_ticks_usec()
	var last := t0
	var top := 0.0
	var frames := 0
	while not WarmMarks.done and last - t0 < 90000000:
		await process_frame
		var now := Time.get_ticks_usec()
		top = maxf(top, (now - last) / 1000.0)
		last = now
		frames += 1
	print("STARTA %s %s done %s | %.1f초 %d틀 최대 %.0fms | 일마다 ms %s | 표 %s | 그림 메모리 %.1f>%.1f 정적 %.1f>%.1f" % [GameSettings.hero_id, DisplayServer.get_name(), WarmMarks.done,
		(last - t0) / 1000000.0, frames, top, " ".join(tasks), WarmMarks.count(), m0.x, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
		m0.y, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
	(main.stage_select as StageSelect).stage_picked.emit(stage)
	while main.waiting_pick:
		await process_frame


## 첫 틀 전에 예열 하나를 뺀다. 돌려줌: (예열 글자 수, 그 가운데 글꼴·크기·테두리마다 처음인 글자 수).
func _cut(main: Node, cut: String) -> Vector2i:
	var n := Vector2i.ZERO
	for sv in main.get_children():
		if cut == "rigs" and sv.get_script() != null and String((sv.get_script() as Script).resource_path).ends_with("live3d_warm_rig.gd"):
			sv.set_process(false)
		for c in sv.get_children() if sv is SubViewport else []:
			if c is PickFirstDraw and cut == "pick":
				sv.queue_free()
			var l := c as FxWarmupLayer
			if l == null:
				continue
			var seen := {}
			for t: Array in l.texts:
				for ch in String(t[1]):
					n.x += 1
					seen["%s|%s|%s|%s" % [(t[0] as Object).get_instance_id(), t[2], t[3], ch]] = true
			n.y = seen.size()
			match cut:
				"text":
					l._chunks = []
				"tex":
					l.textures = []
				"flow":
					for k in l.get_children():
						if k is Node2D and (k as Node2D).material is ShaderMaterial and l.flow.has(((k as Node2D).material as ShaderMaterial).shader):
							k.queue_free()
	if cut == "foes":
		(main.get_node("EnemySpawner") as EnemySpawner).active = false
	return n
