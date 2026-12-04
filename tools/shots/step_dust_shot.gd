extends SceneTree
## 걸음 먼지 전후 (붓 그림 조각, 사용자 시험판 12 스크린샷 "회색 덩어리"): 그 전장에서 영웅이 위로 걷는 순간 한 장 + 걷는 동안 그리기 호출 평균.
## godot --path . -s res://tools/shots/step_dust_shot.gd -- <stage_id> <hero_id> <out.png> [hop]
## cover: 경복궁 품계석 하나를 세 번 맞혀 깨고 1초 뒤 한 장 (깨진 돌 조각 — 사용자 스크린샷 "회색 덩어리"의 정체).
## hop: 걷는 대신 전장 넘어가기 연기 (ZoneHopFx 뛰어오름·공중 꼬리 연기, 그 전장 *_hop_fx.tres) — 사용자 스크린샷 "회색 덩어리"의 정체 확인.
## 끝에 "STEP_DUST stage=… parts=… draw_calls_avg=…".

const CROP := Vector2i(360, 400)
const SCALE := 1.5


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var stage := StringName(args[0])
	var hero := StringName(args[1])
	var out: String = args[2]
	var hop := args.size() > 3 and args[3] == "hop"
	var cover_mode := args.size() > 3 and args[3] == "cover"
	var main: Node = await ShotStage.open(self, stage, hero)
	for i in 30:
		await process_frame
	if main.is_choosing():
		main.seal_choice.pick(0)
	var player := main.get_node("Player") as Player
	ShotStage.move_hero(main, ShotStage.dark_spot(main))
	for e in get_nodes_in_group(&"enemies"):  # 먼지만 보이게
		(e as Node).queue_free()
	var spawner := main.get_node_or_null("EnemySpawner") as EnemySpawner
	if spawner:
		spawner.process_mode = Node.PROCESS_MODE_DISABLED
	for i in 20:
		await process_frame
	if cover_mode:
		await _cover_shot(main, player, out)
		return
	var gfx := main.get_node_or_null("PlayerGroundFx") as PlayerGroundFx
	var draws := 0.0
	var n := 0
	var most := 0
	var shot: Image
	var fx: ZoneHopFx = null
	var from := player.global_position
	if hop:
		var key := String(stage).split("_")[0]
		var path := "res://data/stages/zones/%s_hop_fx.tres" % key
		fx = ZoneHopFx.new(load(path if ResourceLoader.exists(path) else "res://data/stages/zones/zone_hop_fx.tres") as ZoneHopFxData)
		fx.takeoff(from, Vector2.UP)
	for i in 70:
		if fx:
			var t := minf(i / 50.0, 1.0)
			var at := from + Vector2.UP * 260.0 * t
			fx.air(t, 1.0 / 60.0, at, at + Vector2(0, -40.0 * sin(PI * t)), Vector2.UP)
		else:
			player.set_move_input(Vector2.UP)
		await RenderingServer.frame_post_draw
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		n += 1
		var parts: Array = (Feedback.instance.skill_vfx.get("_parts") if Feedback.instance and Feedback.instance.skill_vfx else []) if fx 			else (gfx._puffs.get("_parts") if gfx and gfx._puffs else [])
		if i >= (10 if fx else 30) and parts.size() > most:  # 먼지가 가장 많은 순간
			most = parts.size()
			shot = _grab()
		await process_frame
	if shot:
		shot.save_png(out)
	print("STEP_DUST stage=%s hop=%s parts=%d draw_calls_avg=%.1f" % [stage, hop, most, draws / maxf(n, 1)])
	quit()


func _grab() -> Image:
	var img := root.get_texture().get_image()
	var c := (img.get_size() / 2 - CROP / 2).clamp(Vector2i.ZERO, img.get_size() - CROP)
	var r := img.get_region(Rect2i(c, CROP))
	r.resize(int(CROP.x * SCALE), int(CROP.y * SCALE), Image.INTERPOLATE_BILINEAR)
	r.convert(Image.FORMAT_RGBA8)
	return r


func _cover_shot(main: Node, player: Player, out: String) -> void:
	var cover: StoneCover = null
	for n in main.find_children("*", "StoneCover", true, false):
		cover = n as StoneCover
	if cover == null:
		print("STEP_DUST cover=none")
		quit()
		return
	var best := -1
	for j in cover.state.at.size():
		var k := int(cover.data.pieces[j].z)
		if (k >= cover.data.broken.size() or cover.data.broken[k] == null) and (best < 0
				or cover.state.at[j].distance_to(player.global_position) < cover.state.at[best].distance_to(player.global_position)):
			best = j
	ShotStage.move_hero(main, cover.state.at[best] + Vector2(140, 60))
	for i in 20:
		await process_frame
	for n in cover.data.max_hits:
		cover._hit(best, cover.state.at[best])
	var draws := 0.0
	var frames := 0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 1000:
		await RenderingServer.frame_post_draw
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		frames += 1
		await process_frame
	var img := root.get_texture().get_image()
	var cam := player.get_viewport().get_canvas_transform()
	var px := Vector2(img.get_size()) / root.get_visible_rect().size  # 창 픽셀 / 화면 좌표
	var at := Vector2i(((cam * cover.state.at[best]) * px).round())
	var r := img.get_region(Rect2i((at - CROP / 2).clamp(Vector2i.ZERO, img.get_size() - CROP), CROP))
	r.resize(int(CROP.x * SCALE), int(CROP.y * SCALE), Image.INTERPOLATE_BILINEAR)
	r.save_png(out)
	print("STEP_DUST cover=%d draw_calls_avg=%.1f" % [best, draws / maxf(frames, 1)])
	quit()
