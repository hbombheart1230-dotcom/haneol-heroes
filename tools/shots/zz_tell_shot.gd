extends SceneTree
## 임시 촬영 (커밋 안 함): 초충도 사임당 앞에 방아깨비 명궁 하나 + 방아깨비 궁수 셋, 영웅은 서 있고(맞기만), 칸을 찍는다.
## args: <out> [sec]
const CROP := Vector2i(720, 1280)

var main: Node
var player: Player


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var sec := float(a[1]) if a.size() > 1 else 8.0
	main = await ShotStage.open(self, &"chochungdo", &"shin_saimdang")
	await _wait(6.0)
	player = main.get_node("Player") as Player
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	for c in sp.get_children():
		if c is Enemy:
			c.queue_free()
	var spot := ShotStage.brazier_spot(main)
	ShotStage.move_hero(main, spot)
	player.health.max = 999999
	player.health.current = 999999
	var cap := (load("res://data/enemies/cc_hopper_captain.tres") as EnemyData).duplicate() as EnemyData
	cap.xp = 0
	var e := sp.spawn_at(cap, spot + Vector2(0, -340))
	e.health.max = 999999
	e.health.current = 999999
	for i in 3:
		var g := (load("res://data/enemies/cc_grasshopper.tres") as EnemyData).duplicate() as EnemyData
		g.xp = 0
		var o := sp.spawn_at(g, spot + Vector2(-260 + 260 * i, -300 + absf(i - 1) * 80))
		if o:
			o.health.max = 999999
			o.health.current = 999999
	DirAccess.make_dir_recursive_absolute(out)
	var t0 := Time.get_ticks_msec()
	var n := 0
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		player.health.current = player.health.max
		var cam := player.get_node_or_null("Camera2D") as Camera2D
		if cam:
			cam.zoom = Vector2(0.8, 0.8)
			cam.offset = Vector2(0, -150)
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var c := (img.get_size() / 2 - CROP / 2).clamp(Vector2i.ZERO, img.get_size() - CROP)
		var r := img.get_region(Rect2i(c, CROP))
		r.resize(360, 640, Image.INTERPOLATE_BILINEAR)
		r.save_png("%s/f_%03d.png" % [out, n])
		n += 1
		await process_frame
	print("TELL_SHOT frames=%d" % n)
	quit()


func _wait(s: float) -> void:
	var end := Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
