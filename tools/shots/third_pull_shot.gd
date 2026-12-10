extends SceneTree
## 광개토 3타 끌어당기기 (사용자 12-08 '오케이') 그림·그리기 비용: 만주 판에서 앞에 졸병 넷을 세우고 1·2·3타를 손으로.
## 끔(melee_pull 없음) 한 번 → 같은 자리로 되돌려 켬 한 번. 프레임은 <out>/f_###.png, 줄마다 times.txt (끔/켬·타·끌린 수).
## godot --path . --resolution 720x1280 -s res://tools/shots/third_pull_shot.gd -- <out 폴더>
## 결과 줄: THIRDPULLCOST off|on frames <n> draws_avg <n> draws_max <n> prims_avg <n> prims_max <n> / [third-pull] delay·끌림

const OFFS := [Vector2(150, -40), Vector2(190, 50), Vector2(235, -5), Vector2(130, 95)]
const CROP := Vector2i(640, 640)
const OUT := Vector2i(400, 400)

var _t0 := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(3)
	var main: Node = await ShotStage.open(self, &"manchuria_395", &"gwanggaeto")
	await _wait(3.2)
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	var caster := player.get_node("SkillCaster") as SkillCaster
	var atk := caster.auto_attack()
	var pull := atk.data.melee_pull
	var spot := ShotStage.brazier_spot(main) + Vector2(0, 200)
	ShotStage.move_hero(main, spot)
	player.facing = Vector2.RIGHT
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var data := (load("res://data/enemies/jurchen_soldier.tres") as EnemyData).duplicate() as EnemyData
	data.move_speed = 0.0  # 제자리 허수아비 (끌린 거리만 보이게)
	var foes: Array[Enemy] = []
	for off: Vector2 in OFFS:
		var e := spawner.spawn_at(data, spot + off)
		e.health.max = 99999
		e.health.current = 99999
		e.attack = null
		foes.append(e)
	var frames: Array[Image] = []
	_t0 = Time.get_ticks_msec()
	var lines := PackedStringArray()
	for on in [false, true]:
		atk.data.melee_pull = pull if on else null
		atk.stats().melee_pull = atk.data.melee_pull
		ShotStage.move_hero(main, spot)
		player.facing = Vector2.RIGHT
		for i in foes.size():
			foes[i].global_position = spot + OFFS[i]
		await _wait(0.6)
		var acc := [0.0, 0, 0.0, 0, 0]
		for step in 3:
			var guard := 0
			while not atk.can_manual(caster.tap_gap()) and guard < 200:
				await _frame(frames, lines, acc, player, "%s %d" % ["on" if on else "off", step + 1], foes)
				guard += 1
			caster.combo_tap()
			if step == 2:
				var moving := 0
				for e in foes:
					moving += 1 if e.launch.active() else 0
				print("[third-pull] %s step3 delay %.3f launched %d" % ["on" if on else "off", atk.melee_delay() + atk.step_pause(), moving])
			for f in 30:
				await _frame(frames, lines, acc, player, "%s %d" % ["on" if on else "off", step + 1], foes)
		print("THIRDPULLCOST %s frames %d draws_avg %d draws_max %d prims_avg %d prims_max %d" % ["on" if on else "off", acc[4],
			roundi(acc[0] / acc[4]), acc[1], roundi(acc[2] / acc[4]), acc[3]])
	atk.data.melee_pull = pull
	for i in frames.size():
		frames[i].save_png("%s/f_%03d.png" % [out, i])
	var fl := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines))
	fl.close()
	quit()


func _frame(frames: Array[Image], lines: PackedStringArray, acc: Array, player: Player, tag: String, foes: Array[Enemy]) -> void:
	await RenderingServer.frame_post_draw
	var d := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	var p := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	acc[0] += d
	acc[1] = maxi(acc[1], d)
	acc[2] += p
	acc[3] = maxi(acc[3], p)
	acc[4] += 1
	var img := root.get_texture().get_image()
	var k := img.get_size().x / 720.0
	var at := Vector2i(Vector2(img.get_size()) * 0.5 + Vector2(90, 0) * k)
	var c := (at - CROP / 2).clamp(Vector2i.ZERO, img.get_size() - CROP)
	var r := img.get_region(Rect2i(c, CROP))
	r.convert(Image.FORMAT_RGBA8)
	r.resize(OUT.x, OUT.y)
	frames.append(r)
	var pulled := 0
	for e in foes:
		pulled += 1 if e.launch.active() else 0
	lines.append("%d %s pulled %d" % [Time.get_ticks_msec() - _t0, tag, pulled])


func _wait(seconds: float) -> void:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
