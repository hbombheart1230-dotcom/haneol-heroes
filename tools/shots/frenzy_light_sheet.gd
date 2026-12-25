extends SceneTree
## 광폭 몸빛 열두 대장 낱장 (12-25): 대장마다 서기·걷기를 몸빛 켬/끔으로. 글·졸병 없이.
## godot --rendering-driver opengl3 --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/frenzy_light_sheet.gd -- <출력>
## HH_ONLY = 하나만 볼 때 대장 id. → <출력>/<id>_{idle,run}_{on,off}.png (720×720)

const BOSSES := {
	"waegun_commander": "hansan_1592", "myeongnyang_kurushima": "myeongnyang_1597", "noryang_shimazu": "noryang_1598",
	"boss_general": "manchuria_395", "yodong_murongxi": "yodong_402", "silla_relief_chief": "silla_relief_400",
	"tsushima_pirate_chief": "tsushima_1419", "four_garrisons_chief": "four_garrisons_1443", "jurchen_chieftain": "gyeongbokgung_1433",
	"cc_frog": "chochungdo", "chochungdo2_mantis": "chochungdo2_garden", "mukpodo_squirrel": "mukpodo_garden"}

var _out := ""


func _initialize() -> void:
	_out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_out)
	_run()


func _run() -> void:
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
	await process_frame
	var only := OS.get_environment("HH_ONLY")
	for id: String in BOSSES:
		if only == "" or only == id:
			await _one(id, load("res://data/stages/%s.tres" % BOSSES[id]) as StageTheme)
	quit()


func _one(id: String, st: StageTheme) -> void:
	var world := Node2D.new()
	root.add_child(world)
	var pic := Sprite2D.new()
	pic.texture = load(st.background_path)
	world.add_child(pic)
	var e: Enemy = load("res://scenes/enemy.tscn").instantiate()
	e.data = (load("res://data/enemies/%s.tres" % id) as EnemyData).duplicate()
	e.data.display_name = ""
	e.ai_seed = 1
	world.add_child(e)
	e.set_physics_process(false)
	e.set_process(false)
	for i in 6:
		await process_frame
	var rig := EnemySprite3D.rig_of(e)
	var el := BossFrenzyAura.element_of(e)
	if rig == null or el == null:
		push_error("[light] 몸이나 원소가 없음 %s" % id)
		world.queue_free()
		return
	if GiantForm.data_of(e):  # 다 변신한 거인
		GiantForm.start(e)
		GiantForm.of(e)._set_size(1.0)
		GiantForm.of(e).stage = 3
		e.sprite.scale = Vector2.ONE * EnemySprite.base_scale(e)
	var h := FrenzyAuraFx.body_of(e).y
	var cam := Camera2D.new()
	cam.zoom = Vector2.ONE * minf(400.0 / h, 1.7)
	cam.position = Vector2(0, -h * 0.18)
	world.add_child(cam)
	cam.make_current()
	var a := FrenzyAuraFx.attach(e, el.aura)
	a._clock = 3.0
	var was := Vector2(el.body_rim, el.body_gap)
	for key: String in ["idle", "run"]:
		var face := Vector2(0.35, 1.0) if key == "idle" else Vector2(1.0, 0.25)
		for on: bool in [true, false]:
			if not on:
				FrenzyBodyLight.step(e, el, 0.0, 9.0)
			el.body_rim = was.x if on else 0.0
			el.body_gap = was.y if on else 0.0
			for i in 16 if on else 2:
				rig.set_facing(face, 0.1)
				rig.play_body(key, false, -1.0, 1.0)
				await process_frame
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.get_region(Rect2i(0, 280, 720, 720)).save_png("%s/%s_%s_%s.png" % [_out, id, key, "on" if on else "off"])
	el.body_rim = was.x
	el.body_gap = was.y
	print("[light] %s" % id)
	world.queue_free()
	await process_frame
