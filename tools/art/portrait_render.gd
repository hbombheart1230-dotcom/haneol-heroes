extends "res://tools/bake/bake_sprites.gd"
## 우두머리·중간 우두머리 소개 원화 굽기 (12-08 "적장 나올 때 원화 넣고 소개 대사"): 시트를 구운 같은 3D 모델·같은 굽기 설정
## (tools/bake/jobs/<이름>.json: 무기 묶기·다시 칠하기·수묵 후처리)으로 상반신을 정면 쪽 3/4에서 원근 카메라로 한 장 찍는다.
## 틀(한지·먹 테두리)은 게임 쪽 BossIntroCard가 씌운다: 여기서는 투명 바탕 인물만.
##   godot --path . -s res://tools/art/portrait_render.gd -- <출력 폴더> <작업 이름>... [--size=512] [--anim=shout]
## 창 모드 필요 (GPU). 작업 이름 하나에 <출력 폴더>/<이름>.png 하나.

const SIZE_DEFAULT := 512
## 상반신 틀: 머리 높이 h 기준 허리(0.42h)~머리 위(1.08h)를 담는다.
const SPAN := Vector2(0.42, 1.08)
const FOV := 28.0
## 정면에서 돌린 각 (라디안, 3/4 얼굴).
const YAW := 0.45


func _initialize() -> void:
	_render_all()


func _render_all() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0]
	var size := SIZE_DEFAULT
	var want_anim := "shout"
	var names: Array = []
	for a: String in args.slice(1):
		if a.begins_with("--size="):
			size = int(a.substr(7))
		elif a.begins_with("--anim="):
			want_anim = a.substr(7)
		else:
			names.append(a)
	DirAccess.make_dir_recursive_absolute(out)
	for job: Dictionary in _all_jobs():
		if names.has(job["name"]):
			await _portrait(job.duplicate(true), size, want_anim, "%s/%s.png" % [out, job["name"]])
	print("PORTRAIT DONE")
	quit()


func _portrait(job: Dictionary, size: int, want_anim: String, png: String) -> void:
	var scale := float(size) / float(job["frame"])
	job["frame"] = size
	if job.has("ink"):  # 선 굵기는 px: 큰 그림에서도 시트와 같은 붓 느낌
		job["ink"]["line_px"] = float(job["ink"].get("line_px", 1.6)) * scale * 0.6
	var ap := _setup(job)
	await process_frame
	var anim := _pick(job, want_anim)
	if ap and not anim.is_empty():
		var src: String = import_anim(ap, anim["from"], anim["src"], anim["key"], anim.get("aim", false)) if anim.has("from") \
			else find_anim(ap, anim["src"])
		if src != "":
			var a := ap.get_animation(src)
			ap.play(src)
			ap.seek(a.length * (0.55 if anim["key"] != "idle" else 0.0), true)
			ap.pause()
			_lock_root(job)
	_pivot.rotation.y = YAW
	await process_frame
	var h := _head_height()
	var mid := (SPAN.x + SPAN.y) * 0.5 * h
	var half := (SPAN.y - SPAN.x) * 0.5 * h
	_cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	_cam.fov = FOV
	var dist := half / tan(deg_to_rad(FOV * 0.5))
	var pos := Vector3(0, mid + dist * 0.12, dist)
	_cam.transform = Transform3D(Basis.looking_at(Vector3(0, mid, 0) - pos, Vector3.UP), pos)
	for i in 3:
		await RenderingServer.frame_post_draw
	var img := (_post if _post else _vp).get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	img.save_png(png)
	print("portrait ", png, " h=", h)
	_vp.queue_free()
	if _post:
		_post.queue_free()


## 찍을 자세: 고른 동작(기본 함성)이 작업에 있으면 그것, 없으면 idle.
static func _pick(job: Dictionary, want: String) -> Dictionary:
	var idle: Dictionary = {}
	for anim: Dictionary in job["anims"]:
		if anim["key"] == want:
			return anim
		if anim["key"] == "idle":
			idle = anim
	return idle


## 머리뼈 높이 (없으면 메시 AABB 꼭대기의 0.93).
func _head_height() -> float:
	if _skel:
		for b in _skel.get_bone_count():
			if _skel.get_bone_name(b).to_lower().contains("head") and not _skel.get_bone_name(b).to_lower().contains("end"):
				return (_skel.global_transform * _skel.get_bone_global_pose(b)).origin.y + 0.12
	var top := 1.8
	for m: Node in _pivot.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		top = maxf(top if top != 1.8 else 0.0, (mi.global_transform * mi.get_aabb()).end.y)
	return top * 0.93
