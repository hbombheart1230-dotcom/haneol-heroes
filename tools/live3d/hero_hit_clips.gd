extends SceneTree
## 영웅 맞는 몸 (12-23): 저장소에 이미 있는 졸병 동작(날아가 눕기·엎어지기)을 영웅 뼈대 넷으로 옮기고, 줄마다 시간 순서 그림을 찍는다.
## 옮긴 동작은 <출력>/res/<영웅>/<동작>.res → 사람이 고른 것만 assets/live3d/<영웅>/anims에 넣는다.
## godot --path . --rendering-driver opengl3 -s res://tools/live3d/hero_hit_clips.gd -- <출력 폴더> [영웅+영웅] [칸 수=10]

const Retarget := preload("res://tools/live3d/retarget_clip.gd")
const Pack := preload("res://tools/live3d/pack_model.gd")
const Rig := preload("res://scripts/art/live3d/live3d_rig.gd")
## 옮길 동작: 이름 → [원본 뼈대, 동작].
const FROM := {
	"behitflyup": ["jurchen_soldier", "behitflyup"],
	"dyingbackwards": ["jurchen_soldier", "dyingbackwards"],
}
const OWN := ["hitreaction", "dead"]
const CELL := 230


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var heroes := (a[1] if a.size() > 1 else "yi_sun_sin+gwanggaeto+sejong+shin_saimdang").split("+")
	var n := int(a[2]) if a.size() > 2 else 10
	for h in heroes:
		DirAccess.make_dir_recursive_absolute("%s/res/%s" % [out, h])
		var files := {}
		for k in OWN:
			files[k] = "res://assets/live3d/%s/anims/%s.res" % [h, k]
		for k: String in FROM:
			files[k] = _move(h, FROM[k][0], FROM[k][1], "%s/res/%s/%s.res" % [out, h, k])
		await _strip(h, files, n, "%s/%s.png" % [out, h])
	quit()


static func _model(id: String) -> Node:
	return (load("res://assets/live3d/%s/model.scn" % id) as PackedScene).instantiate()


func _move(hero: String, src_id: String, clip: String, path: String) -> String:
	var sr := _model(src_id)
	var dr := _model(hero)
	var src := sr.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var dst := dr.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var anim := (load("res://assets/live3d/%s/anims/%s.res" % [src_id, clip]) as Animation).duplicate(true) as Animation
	var res := Retarget.retarget(anim, String(sr.get_path_to(src)), src, Retarget._model_xf(sr, src), dst, Retarget._model_xf(dr, dst), 30.0, true)
	Pack._repath(res, String(dr.get_path_to(dst)))
	_flatten(res, dst, Retarget._model_xf(dr, dst))
	print("RETARGET %s %s err %d tracks %d len %.2f" % [hero, clip, ResourceSaver.save(res, path, ResourceSaver.FLAG_COMPRESS), res.get_track_count(), res.length])
	sr.free()
	dr.free()
	return path


## 엉덩이가 선 키보다 높이 뜬 몫을 뺀다: 뜨는 높이는 게임이 그림 자리로 준다 (HeroKnock.lift — 그림자가 땅에 남고 3D 칸 위로 안 잘림).
static func _flatten(a: Animation, sk: Skeleton3D, xf: Transform3D) -> void:
	var up := (xf.basis.inverse() * Vector3.UP).normalized()
	var stand := sk.get_bone_rest(sk.find_bone("Hips")).origin.dot(up)
	for t in a.get_track_count():
		if a.track_get_type(t) != Animation.TYPE_POSITION_3D:
			continue
		for k in a.track_get_key_count(t):
			var v: Vector3 = a.track_get_key_value(t, k)
			a.track_set_key_value(t, k, v - up * maxf(v.dot(up) - stand, 0.0))


func _strip(hero: String, files: Dictionary, n: int, path: String) -> void:
	var d := (load("res://data/live3d/%s.tres" % hero) as Live3DHeroData).duplicate() as Live3DHeroData
	var clips: Array[Dictionary] = [{"key": "idle", "file": "res://assets/live3d/%s/anims/idle.res" % hero, "loop": true}]
	for k: String in files:
		clips.append({"key": k, "file": files[k], "loop": false})
	d.clips = clips
	var bg := ColorRect.new()
	bg.color = Color(0.62, 0.58, 0.5)
	bg.size = Vector2(1280, 1280)
	root.add_child(bg)
	var r: Node = Rig.new()
	root.add_child(r)
	r.setup(d, {})
	r.widen(d.wide_view)
	var spr := Sprite2D.new()
	spr.texture = r.texture()
	spr.position = Vector2(CELL, CELL) * 0.5
	spr.scale = Vector2.ONE * float(CELL) / r.texture().get_width()
	root.add_child(spr)
	r.set_facing(Vector2(0.8, 0.6), 100.0)
	var rows := files.keys()
	var img := Image.create(CELL * n, CELL * rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		var len := (load(files[rows[y]]) as Animation).length
		print("CLIP %s row %d %s len %.2f" % [hero, y, rows[y], len])
		for i in n:
			r.play_body(rows[y], true, len * i / float(maxi(n - 1, 1)), 0.0)
			for w in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			var shot := root.get_texture().get_image()
			shot.convert(Image.FORMAT_RGBA8)
			img.blit_rect(shot, Rect2i(0, 0, CELL, CELL), Vector2i(i * CELL, y * CELL))
	img.save_png(path)
	r.queue_free()
	spr.queue_free()
	bg.queue_free()
	await process_frame
