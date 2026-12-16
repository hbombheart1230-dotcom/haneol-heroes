extends SceneTree
## 초충도 역사 장면 나비 색 견주기 (12-16 "나비색도 다르게 너무 비슷해"): 실제 초충도 판 위에 사임당·풀벌레(기술 나비·방아깨비)·
## 수박밭 적을 두고, 장면 나비 자리(크게, 적게)에 지금 그림 / 시험 그림들을 바꿔 끼워 한 장씩 찍는다.
## godot --path . --resolution 540x960 -s res://tools/shots/butterfly_board_shot.gd -- <출력 폴더> <시험 png>...

const FOES := ["cc_grasshopper", "cc_mantis", "cc_beetle", "cc_mouse", "cc_grasshopper", "cc_beetle"]


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, &"chochungdo", &"shin_saimdang")
	for i in 200:
		await physics_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	for n in main.find_children("*", "Node2D", true, false):
		if n is BattleEvent or n is LaneStrike:
			n.set_physics_process(false)
			n.visible = false
	var at := player.global_position
	var qs := [Vector2(-150, -190), Vector2(-40, -230), Vector2(90, -200), Vector2(190, -140), Vector2(-200, -90), Vector2(130, -60)]
	for i in qs.size():
		var e := sp.spawn_at(load("res://data/enemies/%s.tres" % FOES[i]) as EnemyData, at + qs[i])
		if e:
			e.set_physics_process(false)
	var skill := (load("res://data/heroes/shin_saimdang.tres") as HeroData).kit.tap as CritterSkill
	var crit := [[SummonCritter.Kind.BUTTERFLY, Vector2(-70, -60), 0.25], [SummonCritter.Kind.BUTTERFLY, Vector2(60, -100), 1.0],
		[SummonCritter.Kind.GRASSHOPPER, Vector2(20, 40), 0.5]]
	for c in crit:
		var s := SummonCritter.new()
		s.kind = c[0]
		s.art = skill.butterfly_art if c[0] == SummonCritter.Kind.BUTTERFLY else skill.grasshopper_art
		s.art_size = skill.critter_size
		s.position = at + c[1]
		main.add_child(s)
		s.set_physics_process(false)
		s._age = c[2]
		s.queue_redraw()
	# 장면 나비 자리: 화면 위쪽을 쓸고 지나가는 큰 떼 (크게 150px, 다섯 마리)
	var spots := [Vector2(-190, -230), Vector2(-60, -160), Vector2(80, -250), Vector2(200, -180), Vector2(-130, -320)]
	var flies: Array[Sprite2D] = []
	for i in spots.size():
		var f := Sprite2D.new()
		f.position = at + spots[i]
		f.rotation = deg_to_rad(-12.0 + i * 7.0)
		f.z_as_relative = false
		f.z_index = 40
		main.add_child(f)
		flies.append(f)
	var now := AtlasTexture.new()
	now.atlas = load("res://assets/vfx/ally/ally_fx.png")
	now.region = Rect2(400, 690, 256, 256)
	var texs: Array[Texture2D] = [now]
	for p in a.slice(1):
		texs.append(ImageTexture.create_from_image(Image.load_from_file(p)))
	for k in texs.size():
		for f in flies:
			f.texture = texs[k]
			f.scale = Vector2.ONE * (100.0 if k == 0 else 150.0) / texs[k].get_width()
		for i in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("bf_%d.png" % k))
	quit()
