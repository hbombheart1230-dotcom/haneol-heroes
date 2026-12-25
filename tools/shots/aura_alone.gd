extends SceneTree
## 광폭 기운만 보기 (메인 12-24): 졸병·기술·글 없이 대장 하나가 서기 → 걷기 (오른쪽·왼쪽) → 크게 휘두르기 → 서기.
## godot --rendering-driver opengl3 --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/aura_alone.gd -- <출력>
## HH_LIGHT=0 몸빛 끔 (견주기), HH_ZOOM = 확대 % (비면 125).
## HH_ALONE = 대장 id.전장 id.휘두르기 동작 (예: noryang_shimazu.noryang_1598.l_combo). → <출력>/turn/f_*.png (720×720)

const STAND := 110
const WALK := 80
const SWING := 110
const SPEED := 190.0
const ZOOM := 1.25

var _out := ""


func _initialize() -> void:
	_out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_out + "/turn")
	_run()


func _run() -> void:
	var p := OS.get_environment("HH_ALONE").split(".")
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
	var st := load("res://data/stages/%s.tres" % p[1]) as StageTheme
	var world := Node2D.new()
	root.add_child(world)
	var floor_pic := Sprite2D.new()
	floor_pic.texture = load(st.background_path)
	floor_pic.modulate = Color(0.42, 0.40, 0.46)  # 기운이 바닥 색에 묻히지 않게
	world.add_child(floor_pic)
	var fb := Feedback.new()
	world.add_child(fb)
	var e: Enemy = load("res://scenes/enemy.tscn").instantiate()
	e.data = (load("res://data/enemies/%s.tres" % p[0]) as EnemyData).duplicate()
	e.data.display_name = ""  # 이름표는 빼고
	e.ai_seed = 1
	world.add_child(e)
	e.set_physics_process(false)
	e.set_process(false)
	var cam := Camera2D.new()
	var zoom := OS.get_environment("HH_ZOOM")
	cam.zoom = Vector2.ONE * (zoom.to_float() / 100.0 if zoom != "" else ZOOM)
	cam.position = Vector2(126, -110)
	world.add_child(cam)
	cam.make_current()
	for i in 20:
		await process_frame
	var rig := EnemySprite3D.rig_of(e)
	if rig == null:
		push_error("[alone] 3D 몸이 없음 %s" % p[0])
		quit(1)
		return
	var el := BossFrenzyAura.element_of(e)
	if OS.get_environment("HH_LIGHT") == "0":
		el.body_rim = 0.0
		el.body_gap = 0.0
	FrenzyAuraFx.attach(e, el.aura)
	var total := STAND + WALK * 2 + 30 + SWING + 60
	for f in total + 60:
		var i := f - 60  # 앞 1초는 기운이 다 차기까지
		var v := Vector2.ZERO
		var key := "idle"
		var face := Vector2(0.35, 1.0)
		if i >= STAND and i < STAND + WALK:
			v = Vector2(SPEED, 0)
		elif i >= STAND + WALK and i < STAND + WALK * 2:
			v = Vector2(-SPEED, 0)
		if v != Vector2.ZERO:
			key = "run"
			face = v.normalized() + Vector2(0, 0.25)
		var s0 := STAND + WALK * 2 + 30
		if i >= s0 and i < s0 + SWING:
			key = p[2]
			if i - s0 > 30 and i - s0 < 48:
				v = Vector2(120, 40)
		e.global_position += v / 60.0
		e.velocity = v
		rig.set_facing(face, 1.0 / 60.0)
		rig.play_body(key, i == s0, 0.0 if i == s0 else -1.0, 1.0)
		await RenderingServer.frame_post_draw
		if i >= 0:
			var img := root.get_texture().get_image()
			img = img.get_region(Rect2i(0, 230, 720, 720))
			img.save_png("%s/turn/f_%04d.png" % [_out, i])
			if i % 60 == 30:
				img.save_png("%s/z_%04d.png" % [_out, i])
		await process_frame
	var t := FileAccess.open("%s/turn/times.txt" % _out, FileAccess.WRITE)
	t.store_string("\n".join(range(total).map(func(k: int) -> String: return "%d 0" % (k * 1000 / 60))))
	t.close()
	print("[alone] %s %d틀" % [p[0], total])
	quit()
