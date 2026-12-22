extends SceneTree
## 구루시마 사슬 답 영상 (12-22 큰 밀기, 지금/새로): 갈고리가 날아오고 → 밀리고 → 달려가 끊는 것(run) / 늦게 알아채 못 끊는 것(late).
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/shots/chain_run_clip.gd -- <out 폴더> <영웅 id> <run|late> [mode]
## 60fps 한 장씩 f_000.png + times.txt (ms). 줄: CLIP_SUM

func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out := a[0]
	DirAccess.make_dir_recursive_absolute(out)
	var r := ChainRun.new()
	r.hero = StringName(a[1])
	r.dashes = 1 if a[2] == "run" else 0
	r.react = 0.35 if a[2] == "run" else 3.2
	r.mode = int(a[3]) if a.size() > 3 else 0
	r.after = 1.8
	if not await r.open(self):
		print("CLIP 답 창 안 열림")
		quit(1)
		return
	var times := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	var n := 0
	var draws := 0
	var most := 0
	while r.step() and n < 700:
		await RenderingServer.frame_post_draw
		if r.t < 0.7 and r.result == "":  # 던지기 0.3초 앞부터
			continue
		var d := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		draws += d
		most = maxi(most, d)
		root.get_texture().get_image().save_png("%s/f_%03d.png" % [out, n])
		times.store_line("%d f" % roundi(n * 1000.0 / 60.0))
		n += 1
	times.close()
	print("CLIP_SUM hero %s plan %s result %s end %.2f pushed %.0f far %.0f first %.2f hits %d frames %d draws_avg %.1f draws_max %d" % [r.hero, a[2], r.result, r.end_t, r.pushed, r.far, r.first_hit, r.hits, n, float(draws) / maxi(n, 1), most])
	quit()
