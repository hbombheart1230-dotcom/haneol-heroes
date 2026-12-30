extends SceneTree
## 3D 캐릭터(.glb) → 쿼터뷰 8방향 2D 스프라이트 시트 굽기 도구 (하데스식 "3D로 만들어 2D로 굽기").
## 창 모드로 실행해야 한다 (GPU 렌더링 필요):
##   godot --path . -s res://tools/bake/bake_sprites.gd
## 결과: assets/sprites/<name>/<anim>.png (행 = 방향 8개, 열 = 프레임) + <name>.tres (SpriteSheetSet)
## 모델·애니메이션 설정은 tools/bake/jobs/<이름>.json에서 바꾼다. 새 모델(AI·외주)도 같은 방식으로 굽는다.

const DIRS := 8
const Anims := preload("res://tools/bake/bake_anims.gd")

## 명령줄 인자 --only=<name>이면 그 하나만 굽는다.
var _vp: SubViewport
var _pivot: Node3D
var _shield: Node3D  # 방패병 방패 (ShieldProp, 몸 앞에 똑바로)
## "style": "ink"이면 3D 렌더를 수묵 후처리 셰이더로 한 번 더 그린 화면 (없으면 null).
var _post: SubViewport
var _skel: Skeleton3D
var _cam: Camera3D
## 지금 칸이 바라보는 방향(라디안, 동작별 yaw를 더하기 전). 무기 끝 찾기는 이 방향으로 걷는다.
var _face := 0.0
## 굽는 모델과 흔들기 전 변환 (BakeWobble: 동작 없는 모델).
var _model: Node3D
var _model_rest := Transform3D()
## 굽기용 질주 다리 뼈 (ProcGallop, 다리가 굳은 말 모델).
var _gallop: Array = []


func _initialize() -> void:
	_bake_all()


func _bake_all() -> void:
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.substr(7)
	var copy_to := ""  # --out=<폴더>: 구운 시트 폴더를 그 아래로도 복사 (Actions capture.yml에서 받기, 12-22)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			copy_to = arg.substr(6)
	for job in _all_jobs():
		if only == "" or job["name"] == only:
			await _bake(job)
			if copy_to != "":
				_copy_dir("res://assets/sprites/%s" % job["name"], copy_to.path_join(String(job["name"])))
	print("BAKE DONE")
	quit()


## tools/bake/jobs/*.json (AI 3D 도구 tools/ai3d가 만든 굽기 설정, 예전 코드 안 KayKit 작업도 json으로 옮김).
func _all_jobs() -> Array:
	var jobs: Array = []
	var dir := "res://tools/bake/jobs"
	for file in DirAccess.get_files_at(dir):
		if file.ends_with(".json"):
			var job: Variant = JSON.parse_string(FileAccess.get_file_as_string("%s/%s" % [dir, file]))
			if job is Dictionary:
				jobs.append(job)
	return jobs


## 동작 이름 찾기·맞추기·가져오기는 bake_anims.gd (나눔). 같은 이름으로 넘겨 준다.
static func find_anim(ap: AnimationPlayer, src: String, quiet: bool = false) -> String:
	return Anims.find_anim(ap, src, quiet)


static func normalize_name(n: String) -> String:
	return Anims.normalize_name(n)


static func name_matches(anim_name: String, cand: String) -> bool:
	return Anims.name_matches(anim_name, cand)


static func import_anim(ap: AnimationPlayer, from_path: String, src: String, key: String, aim: bool = false) -> String:
	return Anims.import_anim(ap, from_path, src, key, aim)


func _setup(job: Dictionary) -> AnimationPlayer:
	_vp = SubViewport.new()
	_vp.size = Vector2i(int(job["frame"]), int(job["frame"]))
	_vp.transparent_bg = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_vp)
	var world := Node3D.new()
	_vp.add_child(world)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = job["ortho_size"]
	# 쿼터뷰: 앞에서 40도 내려다봄 (화면 아래 = 모델 앞 +Z)
	var cam_pos := Vector3(0, 6.0, 7.0)
	cam.transform = Transform3D(Basis.looking_at(Vector3(0, 0.9, 0) - cam_pos, Vector3.UP), cam_pos)
	world.add_child(cam)
	cam.current = true
	_cam = cam
	# 조명 (작업의 "light"로 바꿀 수 있다): 주광 + 주변광 + 뒤쪽 테두리 빛. 기본값은 예전 그대로.
	var light: Dictionary = job.get("light", {})
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(float(light.get("key_pitch", -50.0)), float(light.get("key_yaw", -30.0)), 0)
	sun.light_energy = float(light.get("key", 1.2))
	sun.light_color = Color(light.get("key_color", "#ffffff"))
	world.add_child(sun)
	var rim_energy := float(light.get("rim", 0.0))
	if rim_energy > 0.0:
		var rim := DirectionalLight3D.new()
		rim.rotation_degrees = Vector3(-25, 160, 0)  # 뒤 위쪽에서: 윤곽이 빛나 입체감
		rim.light_energy = rim_energy
		rim.light_color = Color(light.get("rim_color", "#cfe0ff"))
		world.add_child(rim)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.9, 0.88, 0.85)
	env.environment.ambient_light_energy = float(light.get("ambient", 0.6))
	world.add_child(env)
	_pivot = Node3D.new()
	world.add_child(_pivot)
	var model: Node3D = (load(job["model"]) as PackedScene).instantiate()
	_pivot.add_child(model)
	if job.has("offset"):  # 원점이 몸 가운데인 모델(네 발 Meshy)은 발이 땅에 닿게 올린다 [x, y, z] m
		var o: Array = job["offset"]
		model.position = Vector3(float(o[0]), float(o[1]), float(o[2]))
	_model = model
	_model_rest = model.transform
	if job.has("tighten"):  # 팔다리에서 먼 도포·칼집은 몸통에 (rigid보다 먼저: 손에 묶을 무기는 다시 손으로)
		print("tighten verts: ", SkinTighten.apply(model, job["tighten"]))
	if job.has("arm_rebind"):  # 팔과 옷이 뒤바뀌어 묶인 모델 (pack_model과 같게)
		print("arm rebind: ", ArmRebind.apply(model, job["arm_rebind"]))
	if job.has("blade_twin"):  # 한 손 칼을 다른 손에도 (ArmRebind 뒤)
		print("blade twin: ", BladeTwin.apply(model, job["blade_twin"]))
	if job.has("rigid"):  # 무기를 손뼈에만 묶어 구겨지지 않게
		for one: Dictionary in (job["rigid"] if job["rigid"] is Array else [job["rigid"]]):  # 두 손 무기면 목록
			print("rigid weapon verts: ", RigidWeapon.apply(model, one))
	if job.has("mesh_patch"):  # 칼을 뗀 자리의 구멍 (RigidWeapon 뒤)
		print("mesh patch: ", MeshPatch.apply(model, job["mesh_patch"]))
	_gallop = ProcGallop.setup(model, job["gallop"]) if job.has("gallop") else []  # 굳은 말 다리에 질주 뼈 (12-14)
	_shield = null
	if job.has("shield"):
		_shield = ShieldProp.make(job["shield"])
		world.add_child(_shield)
		model.visible = not job["shield"].get("hide_model", false)  # 방패만 찍기 (세워 두는 방패)
	if job.has("prop"):  # 뼈에 붙이는 소품 (북)
		BoneProp.apply(model, job["prop"])
	if job.has("recolor"):
		_recolor(model, job["recolor"])
	_post = _make_post(job) if job.get("style", "") == "ink" else null
	_skel = _find_skeleton(model)
	var ap := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if ap == null:  # 실시간 3D용 모델(model.scn)에는 없다: 빈 것 하나 (동작은 "from" .res로, 12-22 기마)
		ap = AnimationPlayer.new()
		model.add_child(ap)
	return ap


## 작업의 "recolor": {"stops": [어둠, 중간, 밝음, 빛 (#rrggbb)], "mix", "contrast", "roughness", "specular"}
## 모든 메시 표면을 원래 텍스처를 쓰는 다시 칠하기 셰이더로 바꾼다 (recolor.gdshader).
static func _recolor(model: Node, cfg: Dictionary) -> void:
	var shader := load("res://tools/bake/recolor.gdshader") as Shader
	var stops: Array = cfg.get("stops", [])
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var is_horse := String(m.name).to_lower().contains("horse")
		var ramp: Array = cfg.get("horse_stops", stops) if is_horse else stops  # 말 몸만 다른 색 (아군 기병)
		var cloth := not is_horse and cfg.has("cloth_stops")  # 기수는 붉은 옷감만 (recolor_cloth.gdshader), 갑옷은 원래 색
		if cloth:
			ramp = cfg["cloth_stops"]
		for i in m.mesh.get_surface_count():
			var src := m.get_active_material(i) as BaseMaterial3D
			var mat := ShaderMaterial.new()
			mat.shader = load("res://tools/bake/recolor_cloth.gdshader") as Shader if cloth else shader
			if src and src.albedo_texture:
				mat.set_shader_parameter("albedo_tex", src.albedo_texture)
			for k in mini(ramp.size(), 4):
				mat.set_shader_parameter("c%d" % k, Color(ramp[k]))
			mat.set_shader_parameter("mix_amount", float(cfg.get("mix", 0.85)))
			if cloth:
				mat.set_shader_parameter("red_min", float(cfg.get("red_min", 0.08)))  # 살갗까지 물들면 올린다
			mat.set_shader_parameter("contrast", float(cfg.get("contrast", 1.25)))
			mat.set_shader_parameter("gain", float(cfg.get("gain", 1.0)))
			mat.set_shader_parameter("roughness_v", float(cfg.get("roughness", 0.55)))
			mat.set_shader_parameter("specular_v", float(cfg.get("specular", 0.45)))
			m.set_surface_override_material(i, mat)


static func locked_root_position(rest: Vector3, pose: Vector3) -> Vector3:
	return Vector3(rest.x, pose.y, rest.z)


static func _find_skeleton(n: Node) -> Skeleton3D:
	var found := n.find_children("*", "Skeleton3D", true, false)
	return found[0] as Skeleton3D if not found.is_empty() else null


## 동작이 몸을 앞으로 옮기는 경우(루트 모션) 뿌리 뼈의 수평 위치를 쉬는 자세(rest) 값으로 되돌려
## 칸 가운데에 둔다. 0이 아니라 rest로 돌리는 이유: 모델마다 뿌리 뼈의 원래 위치가 원점이 아닐 수 있다.
## 높이(Y)는 그대로 둔다 (점프·웅크림 유지).
## 작업 설정 "lock_root": false로 끈다.
func _lock_root(job: Dictionary) -> void:
	if _skel == null or not job.get("lock_root", true):
		return
	for b in _skel.get_bone_count():
		if _skel.get_bone_parent(b) == -1:
			_skel.set_bone_pose_position(b, locked_root_position(_skel.get_bone_rest(b).origin,
				_skel.get_bone_pose_position(b)))


func _make_post(job: Dictionary) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = _vp.size
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var rect := TextureRect.new()
	rect.texture = _vp.get_texture()
	rect.size = Vector2(_vp.size)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://tools/bake/ink_post.gdshader")
	for key in job.get("ink", {}):
		var v: Variant = job["ink"][key]
		mat.set_shader_parameter(key, Color(v[0], v[1], v[2], v[3]) if v is Array else v)  # 색은 [r,g,b,a]
	rect.material = mat
	vp.add_child(rect)
	return vp


func _bake(job: Dictionary) -> void:
	var ap := _setup(job)
	if _shield:  # 방패 자리는 뼈의 세계 좌표가 필요: 장면에 든 뒤부터
		await process_frame
	for i in 3:  # 첫 칸이 동작 대신 기본 자세로 찍히지 않게 (명량·노량 졸병 쉬기 첫 칸, 12-29)
		await RenderingServer.frame_post_draw
	var out_dir := "res://assets/sprites/%s" % job["name"]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var meta: Array = []
	for anim in job["anims"]:
		if anim.get("live3d_only", false):  # 3D에서만 쓰는 동작 (예: 대장 사망 — 넘어지지 않아 그림이 나올 일이 없다)
			continue
		var frames: int = int(anim["frames"])
		var FRAME := int(anim.get("frame", job["frame"]))  # "frame": 이 동작만 큰 칸 (그림 밀도 같음, 치켜든 팔이 잘리지 않게)
		_set_cell(job, FRAME)
		var nd := mini(int(job.get("dirs", DIRS)), DIRS)  # "dirs": 앞의 몇 방향만 (아군 기병은 오른쪽 한 줄)
		var sheet := Image.create(FRAME * frames, FRAME * nd, false, Image.FORMAT_RGBA8)
		var pose := String(anim.get("src", "")) == ""  # 동작 없는 모델: 쉬는 자세 + 통째 흔들기 (BakeWobble)
		var src := ""
		var length := 1.0
		if not pose:
			if anim.has("from"):
				src = import_anim(ap, anim["from"], anim["src"], anim["key"], anim.get("aim", false))
			else:
				src = find_anim(ap, anim["src"])
			if src == "":
				continue
			length = ap.get_animation(src).length
		var win := BakeTip.window(anim, length)  # 굽기 구간 (start~end, 없으면 전체)
		var want_tips := BakeTip.wants_tips(anim["key"]) and BakeTip.hand_bone(_skel) >= 0
		var tips := PackedVector2Array()
		for d in nd:
			# 방향 d: 화면 오른쪽(0)부터 시계 방향 45도씩 (화면 y는 아래)
			var sd := Vector2.from_angle((d + int(job.get("dir_first", 0))) * TAU / DIRS)  # "dir_first": 줄 0이 바라보는 방향 (보병 벽은 위 = 6)
			_face = atan2(sd.x, sd.y)
			_pivot.rotation.y = _face + BakeTip.yaw_offset(anim)
			var row: Array[Image] = []
			for f in frames:
				if pose:
					_model.transform = BakeWobble.transform(_model_rest, anim.get("wobble", {}), f, frames)
				else:
					_model.transform = _model_rest.translated(Vector3(0.0, float(anim.get("lift", 0.0)), 0.0))  # 흔든 동작 뒤에도 제자리 (검토 12-08). "lift": 다른 뼈대에서 옮긴 동작이 땅에서 뜬 만큼 내리기 (m, 음수 = 아래, 12-28)
					ap.play(src)
					var t := BakeTip.sample_time(anim, win, f, frames, anim["loop"])
					ap.seek(minf(t, length), true)
					ap.pause()
					if anim.has("lift_by"):  # 때마다 다른 만큼 (실시간 3D의 Live3DHeroData.clips lift_by와 같은 표)
						_model.position.y += ClipSlicer.beat_source(t, anim["lift_by"])
					if anim.has("wobble"):  # 클립 자세를 통째로 눕히고 굴리기 (늑대 넘어짐·날아감·죽음, BakeWobble)
						_model.transform = BakeWobble.transform(_model_rest, anim["wobble"], f, frames)
				_lock_root(job)
				if not _gallop.is_empty():
					ProcGallop.pose(_skel, job["gallop"], _gallop, anim["key"], f, frames)
				if anim.has("level"):  # 겨누는 것의 끝을 앞쪽 수평으로 (총병)
					LevelWeapon.apply(_pivot, _skel, anim["level"], Basis(Vector3.UP, _face) * Vector3(0, 0, 1))
				if anim.has("aims"):  # 칸마다 무기 끝이 향할 쪽 (LevelWeapon.aim_dir, 없는 적은 그대로)
					LevelWeapon.aim(_pivot, _skel, anim, d, f, _face)
				if _shield:
					ShieldProp.place(_shield, _skel, job["shield"], String(anim.get("shield", "hold")), float(f) / maxi(frames - 1, 1), _face)
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				if _post:
					await RenderingServer.frame_post_draw
				var img := (_post if _post else _vp).get_texture().get_image()
				img.convert(Image.FORMAT_RGBA8)
				if want_tips:
					tips.append(_tip(img))
				row.append(img)
			if anim.has("snap"):  # 발을 땅 줄에 (BakeSnap)
				var dy := BakeSnap.shifts(PackedInt32Array(row.map(BakeSnap.low)), anim["snap"])
				for f in frames:
					row[f] = BakeSnap.moved(row[f], dy[f])
					if want_tips:
						tips[d * frames + f] += Vector2(0, dy[f])
			for f in frames:
				sheet.blit_rect(row[f], Rect2i(0, 0, FRAME, FRAME), Vector2i(f * FRAME, d * FRAME))
		var png := "%s/%s.png" % [out_dir, anim["key"]]
		sheet.save_png(ProjectSettings.globalize_path(png))
		_write_import(png, float(job.get("lossy_quality", 0.5 if _post else 0.75)))
		meta.append({"key": anim["key"], "png": png, "frames": frames, "fps": float(anim["fps"]), "loop": anim["loop"],
			"strike": BakeTip.strike_frame(anim, win, frames, anim["loop"]), "tips": tips,
			"row_shift": int(anim.get("row_shift", 0))})
		print("baked ", png)
	_write_set(job["name"], out_dir, meta, int(job["frame"]))
	_vp.queue_free()
	if _post:
		_post.queue_free()


## 칸 크기를 바꾼다: 화면이 보는 넓이도 같은 비로 (그림 밀도·칸 가운데 그대로).
func _set_cell(job: Dictionary, px: int) -> void:
	_vp.size = Vector2i(px, px)
	_cam.size = float(job["ortho_size"]) * px / float(job["frame"])
	if _post:
		_post.size = _vp.size
		(_post.get_child(0) as TextureRect).size = Vector2(_vp.size)


## 무기 끝 (칸 가운데 기준 px): 오른손에서 모델 앞쪽(+Z)으로 걸어 마지막 불투명 픽셀.
func _tip(img: Image) -> Vector2:
	var hand := _skel.global_transform * _skel.get_bone_global_pose(BakeTip.hand_bone(_skel)).origin
	var fwd := Basis(Vector3.UP, _face) * Vector3(0, 0, 1)
	var pr := BakeTip.project(_cam, hand, fwd, Vector2.ONE)
	return BakeTip.find_tip(img, pr[0], pr[1])


## 처음 구운 시트는 손실 압축으로 가져오게 한다 (APK 30 MiB 제한). 이미 있으면 그대로 둔다.
## 수묵 시트는 먹선·결 때문에 압축이 덜 돼 품질을 더 낮춘다.
func _write_import(png: String, quality: float) -> void:
	var path := ProjectSettings.globalize_path(png + ".import")
	if FileAccess.file_exists(path):
		return
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\n'
		+ "compress/mode=1\ncompress/lossy_quality=%s\nmipmaps/generate=false\n" % quality)
	f.close()


## SpriteSheetSet .tres를 텍스트로 쓴다 (PNG는 다음 import 때 텍스처가 된다).
func _write_set(name: String, out_dir: String, meta: Array, frame_px: int) -> void:
	var lines := PackedStringArray()
	lines.append('[gd_resource type="Resource" script_class="SpriteSheetSet" format=3]\n')
	lines.append('[ext_resource type="Script" path="res://scripts/art/sprite_sheet_set.gd" id="1_set"]')
	lines.append("\n[resource]")
	lines.append('script = ExtResource("1_set")')
	lines.append("frame_size = %d" % frame_px)
	lines.append("directions = %d" % DIRS)
	var keys: Array = []
	var tex: Array = []
	var counts: Array = []
	var fps: Array = []
	var loops: Array = []
	var strikes: Array = []
	var tips: Array = []
	var shifts := PackedInt32Array()
	for i in meta.size():
		shifts.append(int(meta[i].get("row_shift", 0)))
		strikes.append(str(meta[i].get("strike", -1)))
		var pts := PackedStringArray()
		for v in (meta[i].get("tips", PackedVector2Array()) as PackedVector2Array):
			pts.append("%.1f, %.1f" % [v.x, v.y])
		tips.append("PackedVector2Array(%s)" % ", ".join(pts))
		keys.append('"%s"' % meta[i]["key"])
		tex.append('"%s"' % meta[i]["png"])
		counts.append(str(meta[i]["frames"]))
		fps.append(str(meta[i]["fps"]))
		loops.append("true" if meta[i]["loop"] else "false")
	lines.append("anim_names = PackedStringArray(%s)" % ", ".join(keys))
	lines.append("texture_paths = PackedStringArray(%s)" % ", ".join(tex))  # 그림은 처음 쓸 때 읽는다 (SpriteSheetSet.texture)
	lines.append("frame_counts = PackedInt32Array(%s)" % ", ".join(counts))
	lines.append("fps = PackedFloat32Array(%s)" % ", ".join(fps))
	lines.append("loops = Array[bool]([%s])" % ", ".join(loops))
	lines.append("strike_frames = PackedInt32Array(%s)" % ", ".join(strikes))
	if shifts.count(0) < shifts.size():  # 옆으로 겨누는 활 동작 (SpriteSheetSet.row_shifts)
		lines.append("row_shifts = PackedInt32Array(%s)" % ", ".join(Array(shifts).map(str)))
	lines.append("tips = Array[PackedVector2Array]([%s])" % ", ".join(tips))
	var f := FileAccess.open("%s/%s.tres" % [out_dir, name], FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()


static func _copy_dir(src: String, dst: String) -> void:
	DirAccess.make_dir_recursive_absolute(dst)
	for f in DirAccess.get_files_at(src):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(src.path_join(f)), dst.path_join(f))
