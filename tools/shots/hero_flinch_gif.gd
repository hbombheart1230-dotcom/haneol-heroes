extends SceneTree
## 영웅 맞는 반응 전·후 프레임 (2026-12-03 "영웅이 맞는 리액션이 너무 없어"): 실제 main에서 적을 멈추고 영웅에게
## 작은 맞음(왼쪽에서 5)과 큰 한 방(오른쪽 위에서 최대 체력 30%)을 차례로 주고 매 프레임 영웅 둘레를 찍는다 (f_000.png… + times.txt).
## 끔(on 0) = 고치기 전과 같은 장면 (HeroFlinchData.enabled = false). 결과 줄에 프레임마다 그리기 호출 평균·최대.
## godot --path . --resolution 720x1280 -s res://tools/shots/hero_flinch_gif.gd -- <out 폴더> <on 0·1> [무대 id] [영웅 id]

var main: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var on := a.size() > 1 and a[1] == "1"
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.stage_picked = true
	GameSettings.stage_id = StringName(a[2] if a.size() > 2 else "hansan_1592")
	GameSettings.hero_id = StringName(a[3] if a.size() > 3 else "yi_sun_sin")
	GameSettings.tutorial_done = true
	GameSettings.tutorial_enabled = false
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.story_enabled = false
	seed(5)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	await _wait(2.0)
	sp.process_mode = Node.PROCESS_MODE_DISABLED  # 적 멈춤 (영웅만 보게)
	for e in root.get_tree().get_nodes_in_group(Enemy.GROUP):
		(e as Node).queue_free()
	var aa := player.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED
	player.flinch.data = player.flinch.data.duplicate(true)
	player.flinch.data.enabled = on
	player.health.max = 100
	player.health.current = 100
	await _wait(0.8)
	var shots: Array[Image] = []
	var lines := PackedStringArray()
	var t0 := Time.get_ticks_msec()
	var sum := 0.0
	var mx := 0
	var n := 0
	var small_done := false
	var big_done := false
	var vp := root.get_visible_rect().size
	while Time.get_ticks_msec() - t0 < 2600:
		await RenderingServer.frame_post_draw
		var ms := Time.get_ticks_msec() - t0
		if not small_done and ms > 300:
			small_done = true
			player._hurt_cd = 0.0
			player.apply_hit(5, &"attack", player.global_position + Vector2(-80, 0))
		if not big_done and ms > 1400:
			big_done = true
			player._hurt_cd = 0.0
			player.health.current = 100
			player.apply_hit(30, &"attack", player.global_position + Vector2(70, -60))
		var dc := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		sum += dc
		mx = maxi(mx, dc)
		n += 1
		var img := root.get_texture().get_image()
		var c := Vector2i(img.get_width() / 2, int(img.get_height() * 0.5))
		var half := int(minf(vp.x, vp.y) * 0.2)
		img = img.get_region(Rect2i(c.x - half, c.y - half - half / 6, half * 2, half * 2))
		img.resize(320, 320, Image.INTERPOLATE_BILINEAR)
		shots.append(img)
		lines.append("%d" % ms)
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var fl := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines))
	fl.close()
	print("[flinch-gif] on %s frames %d draws_avg %d draws_max %d" % [on, shots.size(), roundi(sum / maxi(n, 1)), mx])
	quit()


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout
