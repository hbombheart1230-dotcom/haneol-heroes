extends SceneTree
## 기본 도형 → 붓 그림 전후 (2026-12-03): 경복궁에서 세종이 잡몹을 치는 장면 한 장 — 글자 탄 바탕(GlyphBacker), 처치 먹 방울(KillFx),
## 중간 우두머리 발밑 먹 고리(BossInk) + 그리는 동안 그리기 호출 평균.
## godot --path . -s res://tools/shots/brush_shapes_shot.gd -- <out.png>
## 끝에 "BRUSH_SHAPES drops=… draw_calls_avg=…".

const CROP := Vector2i(360, 400)
const SCALE := 1.5
const SOLDIER := "res://data/enemies/jurchen_soldier.tres"
const CAPTAIN := "res://data/enemies/jurchen_elite.tres"


func _initialize() -> void:
	_run()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var main: Node = await ShotStage.open(self, &"gyeongbokgung_1433", &"sejong")
	for i in 30:
		await process_frame
	if main.is_choosing():
		main.seal_choice.pick(0)
	var player := main.get_node("Player") as Player
	var spot := ShotStage.dark_spot(main)
	ShotStage.move_hero(main, spot)
	for e in get_nodes_in_group(&"enemies"):
		(e as Node).queue_free()
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var t_wait := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_wait < 3500:  # 물결 알림 띠가 지나가게
		player.global_position = spot
		await process_frame
	for e in get_nodes_in_group(&"enemies"):
		(e as Node).queue_free()
	var cap := spawner.spawn_at(load(CAPTAIN), spot + Vector2(110, -190))
	if cap and cap.attack:
		cap.attack.hold(30.0)  # 서 있기만 (먹 고리만 보이게)
	for i in 5:
		var e := spawner.spawn_at(load(SOLDIER), spot + Vector2(-110 + 45 * i, -100))
		if e and e.attack:
			e.attack.hold(30.0)
	spawner.process_mode = Node.PROCESS_MODE_DISABLED
	var draws := 0.0
	var n := 0
	var most := -1
	var shot: Image
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 4000:
		player.global_position = spot
		await RenderingServer.frame_post_draw
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		n += 1
		var drops := Feedback.instance.kill_fx.drop_count() if Feedback.instance and Feedback.instance.kill_fx else 0
		var backers := main.find_children("*", "GlyphBacker", true, false).size()
		var score := backers * 10 + drops  # 글자 탄 바탕이 보이는 순간 먼저
		if Time.get_ticks_msec() - t0 > 600 and score > most:
			most = score
			shot = _grab()
		await process_frame
	if shot:
		shot.save_png(out)
	print("BRUSH_SHAPES score=%d draw_calls_avg=%.1f" % [most, draws / maxf(n, 1)])
	quit()


func _grab() -> Image:
	var img := root.get_texture().get_image()
	var px := Vector2(img.get_size()) / root.get_visible_rect().size
	var c := (img.get_size() / 2 - CROP / 2 - Vector2i(0, roundi(110.0 * px.y))).clamp(Vector2i.ZERO, img.get_size() - CROP)  # 영웅과 적 사이
	var r := img.get_region(Rect2i(c, CROP))
	r.resize(int(CROP.x * SCALE), int(CROP.y * SCALE), Image.INTERPOLATE_BILINEAR)
	r.convert(Image.FORMAT_RGBA8)
	return r
