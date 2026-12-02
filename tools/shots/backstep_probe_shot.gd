extends SceneTree
## 순신의 뒤로 빠지는 동작(web_swordparrybackward)을 다른 세 영웅 3D 모델에 그대로 붙일 수 있는지 (크레딧 없이):
## 뼈 이름이 맞는 트랙 수를 세고, 영웅마다 그 동작 다섯 시각을 그려 한 장씩 (출력/<영웅>.png).
## godot --path <wt> --resolution 720x1280 -s <이 파일> -- <출력 폴더>

const RIG := "res://scripts/art/live3d/live3d_rig.gd"
const CLIP := "res://assets/live3d/yi_sun_sin/anims/web_swordparrybackward.res"
const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
const TIMES := [0.0, 0.15, 0.3, 0.45, 0.6]


func _initialize() -> void:
	_run()


func _bones(d: Live3DHeroData) -> Dictionary:
	var m: Node = (load(d.model_path) as PackedScene).instantiate()
	var sk := m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var out := {}
	for i in sk.get_bone_count():
		out[sk.get_bone_name(i)] = true
	m.free()
	return out


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var clip := load(CLIP) as Animation
	var bone_tracks: Array[String] = []
	for t in clip.get_track_count():
		var p := String(clip.track_get_path(t))
		if p.contains(":"):
			bone_tracks.append(p.get_slice(":", 1))
	print("[backstep] clip %.2fs tracks %d bone tracks %d" % [clip.length, clip.get_track_count(), bone_tracks.size()])
	for h in HEROES:
		var d := (load("res://data/live3d/%s.tres" % h) as Live3DHeroData).duplicate(true) as Live3DHeroData
		var bones := _bones(d)
		var hit := 0
		for b in bone_tracks:
			if bones.has(b):
				hit += 1
		print("[backstep] %s bones %d matched %d/%d" % [h, bones.size(), hit, bone_tracks.size()])
		var has := false
		for c in d.clips:
			if String(c.get("key", "")) == "backstep":
				has = true
		if not has:
			var cl := d.clips.duplicate()
			cl.append({"file": CLIP, "key": "backstep", "loop": false, "start": 0.07, "end": 0.73})
			d.clips = cl
		var rig: Node = (load(RIG) as Script).new()
		root.add_child(rig)
		rig.call("setup", d, {})
		var strip := Image.create(1, 1, false, Image.FORMAT_RGBA8)
		var frames: Array[Image] = []
		for t in TIMES:
			rig.call("play_body", "backstep", false, t, 0.0)
			for i in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			var im := (rig.call("texture") as Texture2D).get_image()
			frames.append(im)
		var w := frames[0].get_width()
		var hgt := frames[0].get_height()
		strip = Image.create(w * frames.size(), hgt, false, frames[0].get_format())
		strip.fill(Color(0.42, 0.37, 0.28))
		for i in frames.size():
			strip.blend_rect(frames[i], Rect2i(0, 0, w, hgt), Vector2i(i * w, 0))
		strip.save_png(out + "/%s.png" % h)
		rig.queue_free()
		await process_frame
	quit()
