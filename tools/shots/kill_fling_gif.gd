extends SceneTree
## 처치 날림 전/후 gif (12-09 사용자 승인): 요동에서 졸병 9가 영웅을 둘러싸고, 영웅은 평타 + 1초마다 기술 (탭·기 모으기 번갈아).
## '전'은 19.0 위에 이 도구만 얹은 가지(measure/trait-base), '후'는 작업 가지에서 같은 명령으로.
## godot --path . --resolution 720x1280 -s res://tools/shots/kill_fling_gif.gd -- <출력 폴더> [초=7] [무대=yodong_402] [영웅=gwanggaeto]
## 출력: f_000.png… (360×640) + times.txt + 콘솔 "KFLING kills=.. flung=.. draws avg/max".

const GRUNT := "res://data/enemies/yodong_soldier.tres"
const OUT_SIZE := Vector2i(360, 640)


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var seconds := float(a[1]) if a.size() > 1 else 7.0
	var main: Node = await ShotStage.open(self, StringName(a[2] if a.size() > 2 else "yodong_402"), StringName(a[3] if a.size() > 3 else "gwanggaeto"))
	DirAccess.make_dir_recursive_absolute(out)
	await _wait(5.0)
	var player := main.get_node("Player") as Player
	var spot := ShotStage.brazier_spot(main)
	ShotStage.move_hero(main, spot)
	player.health.max = 99999
	player.health.current = 99999
	var caster := player.get_node("SkillCaster") as SkillCaster
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var kills := [0]
	var flung := {}
	var d := load(GRUNT) as EnemyData
	var lines: PackedStringArray = []
	var shots: Array[Image] = []
	var draws: Array[int] = []
	var t0 := Time.get_ticks_msec()
	var next_cast := 0.6
	var next_wave := 0.0
	var turn := 0
	while Time.get_ticks_msec() - t0 < int(seconds * 1000.0):
		var t := float(Time.get_ticks_msec() - t0) / 1000.0
		if t >= next_wave:  # 둘러싼 무리를 다시 세운다
			next_wave = t + 3.5
			for i in 9:
				var e := spawner.spawn_at(d, spot + Vector2.RIGHT.rotated(TAU * float(i) / 9.0) * (150.0 + float(i % 3) * 45.0))
				if e:
					e.health.died.connect(func(_x: Node) -> void: kills[0] += 1)
		if t >= next_cast:
			next_cast = t + 1.0
			var slot := SkillCaster.Slot.TAP if turn % 2 == 0 else SkillCaster.Slot.CHARGE
			turn += 1
			caster.reset_cooldown(slot)
			caster.cast(slot, 1.0)
		for c in spawner.get_children():
			if c is EnemyFling and c.get("dead") == true:  # 19.0에는 dead가 없어 null
				flung[c.get_instance_id()] = true
		await RenderingServer.frame_post_draw
		draws.append(int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
		var img := root.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		img.resize(OUT_SIZE.x, OUT_SIZE.y, Image.INTERPOLATE_BILINEAR)
		shots.append(img)
		lines.append("%d" % (Time.get_ticks_msec() - t0))
		await process_frame
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var f := FileAccess.open("%s/times.txt" % out, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	var sum := 0
	var mx := 0
	for v in draws:
		sum += v
		mx = maxi(mx, v)
	print("KFLING kills=%d flung=%d frames=%d draws avg=%.1f max=%d" % [kills[0], flung.size(), shots.size(), float(sum) / maxf(draws.size(), 1), mx])
	quit()


func _wait(sec: float) -> void:
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
