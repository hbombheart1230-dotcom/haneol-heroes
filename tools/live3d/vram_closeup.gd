extends SceneTree
## 3D 적 텍스처 압축 전후 비교 (12-15): 적 여럿을 게임과 같은 수묵 재질·화면 배율로 한 줄씩 세워 칸마다 png로 남긴다.
## 내보낸 pck 안에서 돌려 실제 휴대폰 텍스처(ETC2가 PC에서 풀린 것)를 찍는다:
##   godot --main-pack x.pck --resolution 720x1280 -s <이 파일 절대 경로> -- <출력 폴더> <적 id> [<적 id> ...]
## 칸: <적 id>.png (720x1280 세로 화면 배율 그대로, 발밑 기준으로 자른 400x400).

const Rig := preload("res://scripts/art/live3d/live3d_rig.gd")
const ZOOM := 1.09  # 무대 확대 (lineup_shot과 같음)
const CELL := 400


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() < 2:
		printerr("쓰는 법: -- <출력 폴더> <적 id> [...]")
		quit(1)
		return
	var out: String = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	var bg := ColorRect.new()
	bg.color = Color(0.62, 0.58, 0.5)
	bg.size = Vector2(720, 1280)
	root.add_child(bg)
	for i in range(1, a.size()):
		var id := a[i]
		var ed: EnemyData = load("res://data/enemies/%s.tres" % id)
		var live := EnemySprite3D.live_data(ed)
		if live == null:
			print("VRAMSHOT no live3d ", id)
			continue
		var r: Node = Rig.new()
		root.add_child(r)
		r.setup(live, EnemySprite3D.durations(ed.sprite_sheet, live))
		r.play_body("idle", true, 0.3, 0.0)
		r.set_facing(Vector2(0.4, 1.0), 10.0)
		var s := Sprite2D.new()
		s.texture = r.texture()
		var m := EnemySprite3D.material_for(ed, live, null)
		m.set_shader_parameter("texel_scale", live.render_scale)
		s.material = m
		s.scale = Vector2.ONE * ed.sprite_scale * ZOOM / live.render_scale
		s.position = Vector2(360, 640) + ed.sprite_offset * ZOOM
		root.add_child(s)
		for k in 8:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var c := Vector2i(360 - CELL / 2, 640 - CELL / 2 - 60)
		img.get_region(Rect2i(c, Vector2i(CELL, CELL))).save_png(out.path_join(id + ".png"))
		print("VRAMSHOT ok ", id)
		s.queue_free()
		r.queue_free()
		await process_frame
	quit()
