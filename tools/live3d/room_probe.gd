extends SceneTree
## 3D 몸이 제 칸 밖으로 얼마나 나가는지 재기 (37: 대장이 치켜든 도끼·칼이 곧게 잘림): 동작마다 여덟 쪽·여러 때를 두 배 넓은 칸에 그려 알파를 읽는다.
## 줄: [room] <id> 지금 <room> 든다 <모든 동작의 가장 큰 배> | <동작 키> <배>@<초>/<쪽> …  (1.00 = 원래 칸에 꼭 맞음. Live3DHeroData.room에 넣을 값)
## 창 모드: godot --path . --resolution 330x587 -s res://tools/live3d/room_probe.gd -- <출력 폴더(안 씀)> <id+id…>

const Rig := preload("res://scripts/art/live3d/live3d_rig.gd")
const WIDE := 2.4
const TIMES := 14
const DIRS := 8
const SEEN := 0.3  # 이보다 옅은 끝은 잘려도 안 보인다


func _initialize() -> void:
	_run()


func _run() -> void:
	for id in OS.get_cmdline_user_args()[1].split("+"):
		var e := load("res://data/enemies/%s.tres" % id) as EnemyData
		var d := (load("res://data/live3d/%s.tres" % id) as Live3DHeroData).duplicate() as Live3DHeroData
		var had := d.room
		d.room = WIDE
		d.render_scale = 0.75
		var secs: Dictionary = EnemySprite3D.durations(e.sprite_sheet, d)
		var r: Node = Rig.new()
		root.add_child(r)
		r.setup(d, secs)
		await process_frame
		var worst := 0.0
		var line := ""
		for c in d.clips:
			var key := String(c["key"])
			var top := Vector3.ZERO
			var long: float = float(c["end"]) - float(c.get("start", 0.0)) if c.has("end") else float(secs.get(key, 1.0))
			for t in TIMES:
				r.play_body(key, true, long * t / (TIMES - 1.0), 0.0)
				for k in DIRS:
					r.set_facing(Vector2.from_angle(TAU * k / DIRS), 100.0)
					await process_frame
					await RenderingServer.frame_post_draw
					var need := _need(r.texture().get_image())
					if need > top.x:
						top = Vector3(need, long * t / (TIMES - 1.0), k)
			line += " %s %.2f@%.2f/%d" % [key, top.x, top.y, int(top.z)]
			if not key in ["death", "groggy"]:
				worst = maxf(worst, top.x)
		print("[room] %s 지금 %.2f 든다 %.2f |%s" % [id, had, worst, line])
		r.queue_free()
		await process_frame
	quit()


## 이 그림을 담는 데 드는 칸 (원래 칸의 배).
func _need(im: Image) -> float:
	im.convert(Image.FORMAT_RGBA8)
	var b := im.get_data()
	var n := im.get_width()
	var lim := int(SEEN * 255.0)
	var far := 0
	var h := n / 2
	for y in range(0, n, 2):
		for x in range(0, n, 2):
			var away := maxi(absi(x - h), absi(y - h))
			if away > far and b[(y * n + x) * 4 + 3] > lim:
				far = away
	return float(far + 1) / h * WIDE
