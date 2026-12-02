extends SceneTree
## 영웅 효과 9곳 붓 그림 전후 한 장 (게임 코드 그대로 부름): 모으기 길·원·별자리, 번개·띠, 막기 고리, 받아치기, 물결 탄.
## godot --path <wt> --resolution 720x1280 -s <이 파일> -- <출력 png>

class FxPanel extends Node2D:
	var kind := ""
	var aim := ChargeAim.new()
	var d: ChargeMarkerData

	func _draw() -> void:
		match kind:
			"line":
				aim.active = true
				aim.dir = Vector2(1, -0.35).normalized()
				aim.draw(self, 260.0, 44.0, 0.8, d)
			"circle":
				ChargeAim.draw_circle_aim(self, Vector2(60, -40), 90.0, 0.8, d)
			"stars":
				ChargeAim.draw_polyline_aim(self, PackedVector2Array([Vector2(-80, 40), Vector2(0, -50), Vector2(90, 10), Vector2(170, -70)]), 30.0, 0.8, d)


func _initialize() -> void:
	_run()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var bg := ColorRect.new()
	bg.color = Color(0.42, 0.37, 0.28)
	bg.size = Vector2(720, 1280)
	root.add_child(bg)
	var d := (load("res://data/heroes/charge/yi_sun_sin.tres") as ChargeMarkerData)
	var y := 130.0
	for k in ["line", "circle", "stars"]:
		var p := FxPanel.new()
		p.kind = k
		p.d = d
		p.position = Vector2(220, y)
		root.add_child(p)
		y += 210.0
	var fx := FxLayer.new()
	root.add_child(fx)
	fx.add_bolt(Vector2(470, 80), Vector2(620, 420), 14.0, 5.0, Color(0.75, 0.7, 1.0), 6, 26.0)
	fx.add_ribbon(PackedVector2Array([Vector2(440, 520), Vector2(520, 560), Vector2(600, 540), Vector2(680, 590)]), 40.0, 5.0, Color(0.55, 0.85, 1.0))
	var player := Player.new()
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = load("res://data/heroes/yi_sun_sin.tres")
	root.add_child(player)
	player.global_position = Vector2(200, 900)
	player.set_physics_process(false)
	var g := PlayerGuard.attach(player)
	ParrySlash.spawn(root, Vector2(380, 820), Vector2(640, 720), 60.0, 5.0, Color(0.95, 0.9, 0.75))
	var proj: Node2D = load("res://scenes/projectile.tscn").instantiate()
	proj.set("wave_style", true)
	proj.set("lifetime", 99.0)
	root.add_child(proj)
	proj.global_position = Vector2(520, 1080)
	proj.set_process(false)
	proj.set_physics_process(false)
	for i in 3:
		await process_frame
	if g:
		g.left = 2
		g.set_process(false)
		g.queue_redraw()
	for n in [fx, proj]:
		(n as CanvasItem).queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out)
	print("[fx-sheet] saved")
	quit()
