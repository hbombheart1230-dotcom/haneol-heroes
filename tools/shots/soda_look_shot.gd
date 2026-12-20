extends SceneTree
## 소다 '불타는 배 거인' 모습 시안 판 (12-20, 분석용 — 합치지 않음): 대마도 마지막 구역, 순신 + 소다 (소다는 서기 자세로 멈춤).
## 안마다 같은 자리에서 x1 화면을 남긴다 (look_<안>_<k>.png) + 그리기 호출 [dc].
##   now   : 지금 (거인 키 맞춤·테두리 보정 가지 그대로)
##   a_fx  : 몸에 붙은 화약 그을음 연기·검붉은 잉걸 (soda_look_proto.gd, 코드 붓)
##   b_wreck: 등에 부서진 배 조각 그림 한 장 (Codex image_gen, tools/shots/data/soda_wreck.png — 없으면 건너뜀)
##   ab_light: a + b + 조명·먹 담채 (안 ③: key 1.6, ambient 0.85, wash 0.25, color_keep 0.8)
## godot --path . --resolution 330x587 -s res://tools/shots/soda_look_shot.gd -- <출력 폴더>

const STAGE := &"tsushima_1419"
const HERO := &"yi_sun_sin"
const PROTO := preload("res://tools/shots/soda_look_proto.gd")
const WRECK := "res://tools/shots/data/soda_wreck.png"


func _initialize() -> void:
	_run()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0]
	GameSettings.settings_path = OS.get_user_data_dir() + "/soda_look.cfg"
	DirAccess.remove_absolute(GameSettings.settings_path)
	ShotStage.skip_menus(STAGE, HERO)
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var stages: Array[StageTheme] = []
	stages.assign(main.get("stages"))
	if HeroRoute.index_of(stages, STAGE) < 0:
		stages.append(load("res://data/stages/%s.tres" % STAGE) as StageTheme)
		main.set("stages", stages)
	root.add_child(main)
	for i in 10:
		await process_frame
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	spawner.active = false
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(999.0)
	var hop := main.find_children("*", "Node", false, false).filter(func(n: Node) -> bool: return n is ZoneHop).front() as ZoneHop
	hop.plan.current = hop.plan.zones.size() - 1
	hop._apply(hop.plan.zone(), true)
	player.global_position = hop.plan.zone().entry + Vector2(0, -500)
	(player.get_node("Camera2D") as Camera2D).reset_smoothing()
	await _wait(3.0)
	var base := player.global_position
	var d := (load("res://data/enemies/tsushima_pirate_chief.tres") as EnemyData).duplicate() as EnemyData
	d.move_speed = 0.0
	var feet := base + Vector2(0, 250)
	player.global_position = base + Vector2(0, 4000)  # 멀리: 소다가 서기 자세로 앞을 본다
	var soda := spawner.spawn_at(d, feet)
	for i in 40:  # 앞을 보는 서기 칸(idle_2)을 기다렸다가 멈춘다
		await _wait(0.15)
		if String(soda.sprite.animation) == "idle_2":
			break
	soda.process_mode = Node.PROCESS_MODE_DISABLED
	player.global_position = feet + Vector2(70, 100)  # 영웅은 소다 발 앞 (가리지 않게, 온몸이 화면 안)
	(player.get_node("Camera2D") as Camera2D).reset_smoothing()
	await _wait(0.8)
	print("[pose] %s" % soda.sprite.animation)
	var fx := PROTO.new() as Node2D
	fx.process_mode = Node.PROCESS_MODE_ALWAYS
	var wreck := _wreck()
	await _shoot(out, "now")
	soda.add_child(fx)
	await _shoot(out, "a_fx")
	soda.remove_child(fx)
	if wreck:
		soda.add_child(wreck)
		soda.move_child(wreck, 0)  # 몸 그림(스프라이트)보다 먼저 = 뒤
		await _shoot(out, "b_wreck")
		soda.add_child(fx)
		_light(soda, 1.6, 0.85, {"wash_amount": 0.25, "color_keep": 0.8})
		await _shoot(out, "ab_light")
	main.queue_free()
	await _wait(0.3)
	quit()


## 등 뒤 배 조각 (Codex image_gen, 초록 바탕은 미리 뺀 RGBA). 크기: 너비 ≈ 몸 키 0.95, 자리: 등 (발 기준 키 0.5).
func _wreck() -> Sprite2D:
	if not FileAccess.file_exists(WRECK):
		return null
	var img := Image.load_from_file(WRECK)  # 초록 바탕은 미리 뺌 (RGBA)
	var s := Sprite2D.new()
	s.texture = ImageTexture.create_from_image(img)
	var h := 660.0
	s.scale = Vector2.ONE * (h * 0.95 / float(img.get_width()))
	s.position = Vector2(h * 0.05, -h * 0.5)
	return s


func _light(e: Enemy, key: float, ambient: float, mat: Dictionary) -> void:
	var m := e.sprite.material as ShaderMaterial
	for k in mat:
		m.set_shader_parameter(k, mat[k])
	var rig: Node = e.get_meta(&"live3d_rig") if e.has_meta(&"live3d_rig") else null
	var vp: Node = rig.get("viewport") if rig else null
	if vp == null:
		return
	for n in vp.find_children("*", "DirectionalLight3D", true, false):
		(n as DirectionalLight3D).light_energy = key
	for n in vp.find_children("*", "WorldEnvironment", true, false):
		var env := (n as WorldEnvironment).environment
		if env:
			env.ambient_light_energy = ambient


func _shoot(out: String, tag: String) -> void:
	for k in 3:
		await _wait(0.55)
		await RenderingServer.frame_post_draw
		print("[dc] %s %d draw=%d" % [tag, k, int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))])
		root.get_texture().get_image().save_png("%s/look_%s_%d.png" % [out, tag, k])


func _wait(sec: float) -> void:
	await create_timer(sec, true, false, true).timeout
