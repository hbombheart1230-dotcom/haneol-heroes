extends SceneTree
## 거인 실제 크기 재기 (메인 12-17 '소다 초대형 안 들어갔다'): 판의 우두머리를 진짜 생성 길로 세우고 보이는 몸 높이(텍스처 알파 영역 × 배율)를
## 영웅과 비교해 찍는다 ([giant-probe] BODY … ratio). 내보낸 pck에도 그대로: godot --main-pack <sparsepck> -s <이 파일 절대 경로> -- …
## godot --path . --resolution 720x1280 -s res://tools/shots/giant_probe.gd -- <out 폴더> <전장> <영웅> [frenzy] [noframe] [at=<y>]

func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var stage := StringName(a[1])
	var hero := StringName(a[2])
	var frenzy := a.has("frenzy")
	var noframe := a.has("noframe")  # 거인 화면 맞추기 끔 (전후 비교)
	var tag := "_noframe" if noframe else ""
	var at_y := INF  # at=<y>: 우두머리를 그 y로 옮겨 찍기 (거인 자리 후보)
	for x: String in a:
		if x.begins_with("at="):
			at_y = float(x.substr(3))
			tag += "_at%d" % int(at_y)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_giant_%d.cfg" % OS.get_process_id()
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.stage_picked = true
	GameSettings.stage_id = stage
	GameSettings.hero_id = hero
	GameSettings.tutorial_done = true
	GameSettings.tutorial_enabled = false
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.story_enabled = false
	GameSettings.test_toggles["giant_frame"] = 1 if noframe else 0  # 시험판 스위치가 자료를 다시 쓸 때도 같게
	GiantFrameData.get_default().enabled = not noframe
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 60:
		await process_frame
	for c in main.get_children():  # 우두머리 구역으로 (대장 바로와 같은 길) — 진짜 우두머리 자리에 선다
		if c is ZoneHop:
			(c as ZoneHop).jump_last()
	for i in 30:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.active = false
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	sp.active = false
	if not frenzy:
		e.attack.hold(9999.0)
	if at_y != INF:
		e.global_position.y = at_y
	for i in 200:
		await process_frame
	player.set_physics_process(false)
	for i in 30:
		player.global_position = e.global_position + Vector2(0, 260)
		await process_frame
	await _report("spawn", e, player)
	await _shot(out + "/%s_spawn%s.png" % [stage, tag])
	if frenzy:
		var h := e.get_node("Health")
		e.attack.hold_left = 0.0
		h.current = h.max * 0.47
		BossPhases.on_damaged(e)
		for i in 900:
			if main.seal_choice.is_open():
				main.seal_choice.pick(0)
			player.global_position = e.global_position + Vector2(0, 260)
			await process_frame
		var gf := GiantForm.of(e)
		print("[giant-probe] time_scale %s paused %s fps %s" % [Engine.time_scale, paused, Engine.get_frames_per_second()])
		print("[giant-probe] gf t %s stage %s staging %s" % [gf.t if gf else -1.0, gf.stage if gf else -1, root.find_children("*", "BossStaging", true, false).size()])
		print("[giant-probe] pending %s state %s chain %s form %s grown %s hp %.0f/%.0f" % [e.has_meta(BossFrenzy.PENDING), e.attack.state, e.attack.is_chaining(), GiantForm.on(e), GiantForm.grown(e), h.current, h.max])
		await _report("frenzy", e, player)
		await _shot(out + "/%s_frenzy%s.png" % [stage, tag])
	quit()


func _report(tag: String, e: Enemy, p: Player) -> void:
	await RenderingServer.frame_post_draw
	var hb := 0.0
	for n in p.find_children("*", "AnimatedSprite2D", true, false):
		if (n as AnimatedSprite2D).visible:
			hb = maxf(hb, _body_h(n))
	var eb := _body_h(e.sprite)
	print("[giant-probe] BODY %s boss %.0f hero %.0f ratio %.2f" % [tag, eb, hb, eb / maxf(hb, 1.0)])
	var tex := e.sprite.sprite_frames.get_frame_texture(e.sprite.animation, e.sprite.frame) if e.sprite and e.sprite.sprite_frames else null
	var ph := 0.0
	for n in p.find_children("*", "AnimatedSprite2D", true, false):
		var s := n as AnimatedSprite2D
		var t := s.sprite_frames.get_frame_texture(s.animation, s.frame) if s.sprite_frames else null
		if t and s.visible:
			ph = maxf(ph, t.get_height() * absf(s.global_scale.y))
	print("[giant-probe] %s %s id %s data.art_scale %.3f sprite_scale %.3f hires %.3f body_radius %.1f art_mult %.3f size_mult %.3f look %.3f tex_ratio %s 3d %s sprite.scale %.3f tex %s drawn_h %.0f hero_drawn_h %.0f" % [
		tag, e.data.resource_path, e.data.id, e.data.art_scale, e.data.sprite_scale, e.data.hires_render_scale, e.body_radius,
		e.art_mult, e.size_mult, EnemySprite.look(e), str(e.get_meta(EnemySprite.TEX_RATIO, 1.0)), e.has_meta(&"live3d_rig"),
		e.sprite.scale.x, str(tex.get_size()) if tex else "-", (tex.get_height() * absf(e.sprite.global_scale.y)) if tex else 0.0, ph])


func _body_h(s: AnimatedSprite2D) -> float:
	if s == null or s.sprite_frames == null:
		return 0.0
	var t := s.sprite_frames.get_frame_texture(s.animation, s.frame)
	if t == null:
		return 0.0
	var im := t.get_image()
	if im == null:
		return 0.0
	if im.is_compressed():
		im.decompress()
	return im.get_used_rect().size.y * absf(s.global_scale.y)


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("SHOT ", path)
