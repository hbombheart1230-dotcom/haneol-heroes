extends SceneTree
## 재주 적 보이기 전/후 gif (12-09, 사용자: 재주가 드물고 안 보인다): 같은 장면에서 차례로
##   땅굴 공병(요동) → 검은 자객 그림자 걸음(명량) → 붉은 자객 분신(노량). 영웅은 서서 치지 않는다 (재주만 보이게).
## '전'은 19.0 코드 위에 이 도구만 얹은 가지에서, '후'는 작업 가지에서 같은 명령으로 찍는다.
## godot --path . --resolution 720x1280 -s res://tools/shots/trait_gif.gd -- <출력 폴더> [한 적 초=4.5] [무대=hansan_1592]
## 출력: <폴더>/f_000.png… (영웅 둘레 360×640 원래 크기) + times.txt + 콘솔 "TRAIT ... draws avg/max".

const ORDER := [["yodong_sapper", 600.0], ["myeong_dark_ninja", 230.0], ["noryang_assassin", 330.0]]
const OUT_SIZE := Vector2i(360, 640)


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var each := float(args[1]) if args.size() > 1 else 4.5
	var stage := StringName(args[2] if args.size() > 2 else "hansan_1592")  # 맨 바닥(만주 모래)이 금·잔상이 잘 보인다
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.tips_seen = PackedStringArray()  # 처음 만남 안내가 보이게
	GameSettings.tips_enabled = OS.get_environment("HH_NO_TIPS") != "1"  # 1 = 안내 띠 없이 (그리기 호출 나눠 재기)
	var main: Node = await ShotStage.open(self, stage, &"yi_sun_sin")
	await _wait(5.0)
	var player := main.get_node("Player") as Player
	var spot := ShotStage.brazier_spot(main)
	ShotStage.move_hero(main, spot)
	player.health.max = 99999
	player.health.current = 99999
	var aa := player.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var lines: PackedStringArray = []
	var shots: Array[Image] = []
	var draws: Array[int] = []
	var t0 := Time.get_ticks_msec()
	var cur: Array[Enemy] = []
	var idx := -1
	while true:
		var t := float(Time.get_ticks_msec() - t0) / 1000.0
		var want := int(t / each)
		if want >= ORDER.size():
			break
		if want != idx:
			idx = want
			for e in spawner.get_children():  # 앞 적과 분신 모두 치운다
				if e is Enemy:
					(e as Enemy).queue_free()
			var d := load("res://data/enemies/%s.tres" % ORDER[idx][0]) as EnemyData
			var e := spawner.spawn_at(d, spot + Vector2(0, -float(ORDER[idx][1])))
			e.health.max = 999999
			e.health.current = 999999
		await RenderingServer.frame_post_draw
		draws.append(int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
		var img := root.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		var crop := Vector2i(600, 1066)  # 영웅 둘레 1.2배 확대 (안내 띠 글이 잘리지 않게)
		var c := (img.get_size() / 2 - crop / 2).clamp(Vector2i.ZERO, img.get_size() - crop)
		img = img.get_region(Rect2i(c, crop))
		img.resize(OUT_SIZE.x, OUT_SIZE.y, Image.INTERPOLATE_BILINEAR)
		shots.append(img)
		lines.append("%d %s" % [Time.get_ticks_msec() - t0, ORDER[idx][0]])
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
	print("TRAIT frames=%d draws avg=%.1f max=%d" % [shots.size(), float(sum) / maxf(draws.size(), 1), mx])
	quit()


func _wait(sec: float) -> void:
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
