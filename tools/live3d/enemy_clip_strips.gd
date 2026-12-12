extends SceneTree
## 실시간 3D 적 하나의 공격 동작들을 크게 찍는다 (12-13 칼 휘어짐 점검): 줄 = 동작(설정 clips의 공격 키), 칸 = 동작 구간
## [start, end]를 고르게 나눈 시각. 칸 위 글자 대신 콘솔에 STRIP 줄로 줄 차례를 남긴다. 게임 화면과 같은 카메라(설정 값).
## 창 모드(GPU): godot --path . --resolution 720x1280 -s res://tools/live3d/enemy_clip_strips.gd -- <live3d 설정 id> <출력.png> [칸=7] [키...]

const Rig := preload("res://scripts/art/live3d/live3d_rig.gd")
const SKIP := ["idle", "run", "hit", "death"]
const CELL := 300
## 3D 화면은 몸 둘레 여백이 커서 몸이 칸의 1/3 정도 → 이만큼 키워 찍는다 (몸 가운데를 칸 가운데로).
const ZOOM := 1.6
const BODY_AT := Vector2(0.5, 0.45)


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var live: Live3DHeroData = load("res://data/live3d/%s.tres" % a[0])
	var out: String = a[1]
	var n := int(a[2]) if a.size() > 2 else 7
	var only: Array = a.slice(3)
	var bg := ColorRect.new()
	bg.color = Color(0.32, 0.33, 0.34)
	bg.size = Vector2(4000, 4000)
	root.add_child(bg)
	var r: Node = Rig.new()
	root.add_child(r)
	r.setup(live, {})
	var spr := Sprite2D.new()
	spr.texture = r.texture()
	spr.scale = Vector2.ONE * ZOOM * float(CELL) / float(r.texture().get_width())
	spr.position = Vector2(CELL / 2.0, CELL / 2.0) - (BODY_AT - Vector2(0.5, 0.5)) * CELL * ZOOM
	root.add_child(spr)
	r.set_facing(Vector2(0.6, 1.0), 10.0)  # 오른쪽 아래를 보게 (무기 쪽이 화면에 보이게)
	var keys: Array = []
	for c in live.clips:
		var k := String(c.get("key", ""))
		if not SKIP.has(k) and (only.is_empty() or only.has(k)):
			keys.append(c)
	var out_img := Image.create(CELL * n, CELL * keys.size(), false, Image.FORMAT_RGBA8)
	for row in keys.size():
		var c: Dictionary = keys[row]
		var anim := load(String(c["file"])) as Animation
		var t0 := float(c.get("start", 0.0))
		var t1 := float(c.get("end", anim.length if anim else 1.0))
		print("STRIP %s row=%d key=%s file=%s %.2f→%.2f strike_i=%s times=%s" % [a[0], row, c["key"],
			String(c["file"]).get_file().get_basename(), t0, t1, c.get("strike_i", "-"), c.get("times", [])])
		for i in n:
			var t := lerpf(t0, t1, i / float(maxi(n - 1, 1)))
			r.play_body(String(c["key"]), true, t, 0.0)
			for k in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			var img: Image = root.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			out_img.blit_rect(img, Rect2i(0, 0, CELL, CELL), Vector2i(i * CELL, row * CELL))
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	print("STRIP-PNG ", out, " ", out_img.save_png(out))
	quit()
