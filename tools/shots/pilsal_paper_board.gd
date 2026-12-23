extends SceneTree
## 필살의 접히는 종이만 정한 때마다 찍는다 (앞뒤 판을 픽셀로 견주기, S20 12-23). 싸움·난수 없음: 같은 판이면 같은 그림.
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/shots/pilsal_paper_board.gd -- <out 폴더>
## 줄: PAPER cpu = 틀마다 스크립트가 쓴 시간 (ms, 접혀 오는 동안과 덮인 동안의 평균·최대)

const SHOTS := [6, 14, 24, 34, 40, 44, 47, 49, 54, 70, 88, 96]


func _init() -> void:
	_run()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	await process_frame
	var floor_box := ColorRect.new()
	floor_box.color = Color(0.7, 0.69, 0.66)
	floor_box.size = root.get_visible_rect().size
	root.add_child(floor_box)
	for i in 30:  # 잡음 그림이 다 만들어지게
		InkNoise.texture()
		OS.delay_msec(20)
		await process_frame
	for row: Array in [["down", Vector2.DOWN], ["up", Vector2.UP], ["slant", Vector2.from_angle(0.9)]]:
		var v := PilsalPaper.new()
		v.dir = row[1]
		v.position = floor_box.size * 0.5
		root.add_child(v)
		v.set_process(false)
		var spent := PackedFloat32Array()
		for f in 100:
			var t0 := Time.get_ticks_usec()
			if f == 48:
				v.land(true)
			if f < 48:
				v._t = minf(v._t + 1.0 / 60.0, v._lock * 0.995)
				v._flex(1.0 / 60.0)
				if v.has_method(&"_bake"):
					v.call(&"_bake")
				else:
					v.call(&"_pose")
				for c in v.get_children():
					(c as CanvasItem).queue_redraw()
			elif is_instance_valid(v):
				v._process(1.0 / 60.0)
			await RenderingServer.frame_pre_draw
			spent.append((Time.get_ticks_usec() - t0) / 1000.0)
			await RenderingServer.frame_post_draw
			if SHOTS.has(f):
				root.get_texture().get_image().save_png("%s/%s_%02d.png" % [out, row[0], f])
			await process_frame
			if not is_instance_valid(v):
				break
		var sum := 0.0
		for x in spent:
			sum += x
		print("PAPER cpu %s 평균 %.2f 최대 %.2f ms (%d틀)" % [row[0], sum / spent.size(), Array(spent).max(), spent.size()])
		if is_instance_valid(v):
			v.free()
	quit()
