extends SceneTree
## 영웅 동작 빠르기 재기 (12-24 "빨리감기 느낌"): 원본 동작마다 전체 길이·손 빠르기(어느 순간이 휘두름인지)·달리기 보폭을 적고,
## 원본을 1/15초마다 한 칸씩 띠로 찍는다 (짧은 조각 고르기). 몸은 실시간 3D 그대로, 배경만 회색.
## godot --path . -s res://tools/live3d/tempo_probe.gd -- <출력 폴더> <영웅 id> [띠 간격 초=0.0667]
## 출력: <동작 파일>.png (가로 10칸, 칸 위 숫자 = 원본 초), 로그 "HAND 파일 초 오른손·왼손 m/s", "RUN …".

const Rig := preload("res://scripts/art/live3d/live3d_rig.gd")
const CELL := 200
const COLS := 10


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var step := float(a[2]) if a.size() > 2 else 1.0 / 15.0
	DirAccess.make_dir_recursive_absolute(out)
	var src: Live3DHeroData = load("res://data/live3d/%s.tres" % a[1])
	var files := {}
	for c in src.clips:
		files[String(c["file"])] = String(c["key"])
	for f in DirAccess.get_files_at("res://assets/live3d/%s/anims" % a[1]):
		var p := "res://assets/live3d/%s/anims/%s" % [a[1], f.trim_suffix(".remap")]
		if p.ends_with(".res") and not files.has(p):
			files[p] = "-"
	var skip := ["behitflyup", "dyingbackwards", "dead", "web_victory", "web_runandleap", "idle"]
	for file: String in files:
		var stem := file.get_file().get_basename()
		if stem in skip:
			continue
		await _clip(src, file, stem, out, step)
	quit()


func _clip(src: Live3DHeroData, file: String, stem: String, out: String, step: float) -> void:
	var anim := load(file) as Animation
	var d := src.duplicate() as Live3DHeroData
	d.resource_path = ""
	d.clips = [{"key": "idle", "file": file, "loop": false}] as Array[Dictionary]
	d.set_meta(&"live3d_src", "probe_" + stem)
	var rig: Node = Rig.new()
	root.add_child(rig)
	rig.setup(d, {})
	rig.set_facing(Vector2(1.0, 0.45), 10.0)
	var skel := rig.pivot.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	print("LEN %s %.3f" % [stem, anim.length])
	var n := int(anim.length / step) + 1
	var rows := ceili(n / float(COLS))
	var sheet := Image.create(CELL * COLS, (CELL + 16) * rows, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.62, 0.62, 0.6))
	for i in n:
		var t := i * step
		rig.play_body("idle", true, t, 0.0)
		for k in 2:
			await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = rig.texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		img.resize(CELL, CELL, Image.INTERPOLATE_BILINEAR)
		var at := Vector2i((i % COLS) * CELL, (i / COLS) * (CELL + 16))
		sheet.blend_rect(img, Rect2i(0, 0, CELL, CELL), at + Vector2i(0, 16))
		for b in int(round(t / step)) % 10:  # 칸 번호 눈금 (열 자리)
			sheet.fill_rect(Rect2i(at + Vector2i(4 + b * 8, 4), Vector2i(5, 8)), Color.BLACK)
	sheet.save_png("%s/%s.png" % [out, stem])
	var line := PackedStringArray()
	var fine := 1.0 / 30.0
	var last := {}
	var feet := PackedStringArray()
	for i in int(anim.length / fine) + 1:
		rig.play_body("idle", true, i * fine, 0.0)
		await process_frame
		await process_frame
		var now := {}
		for b in ["RightHand", "LeftHand", "LeftFoot", "RightFoot"]:
			now[b] = skel.global_transform * skel.get_bone_global_pose(skel.find_bone(b)).origin
		if not last.is_empty():
			line.append("%.2f:%.1f/%.1f" % [i * fine, (now["RightHand"] as Vector3).distance_to(last["RightHand"]) / fine,
				(now["LeftHand"] as Vector3).distance_to(last["LeftHand"]) / fine])
			for b in ["LeftFoot", "RightFoot"]:  # 보는 쪽으로 뒤로 밀리는 빠르기 (m/s)와 발 높이
				var fwd := Vector3(1.0, 0.0, 0.45).normalized()
				feet.append("%.2f/%.2f" % [((last[b] as Vector3) - (now[b] as Vector3)).dot(fwd) / fine, (now[b] as Vector3).y])
		last = now
	print("HAND %s %s" % [stem, " ".join(line)])
	if stem.begins_with("run") or stem.begins_with("walking"):
		print("RUN %s ortho=%.2f %s" % [stem, d.ortho_size, " ".join(feet)])
	rig.queue_free()
	await process_frame
