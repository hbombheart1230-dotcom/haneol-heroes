extends SceneTree
## Meshy 원본(.glb, gitignore) → 게임에 넣는 가공 리소스 (커밋 가능, README "외부 자산"):
##   assets/live3d/<이름>/albedo.png   텍스처: 원본 크기. 적은 VRAM 압축(휴대폰 ETC2, 12-15 APK −223MiB, 차이 안 보임),
##                                     영웅은 무손실 (화질 우선, 2026-11-23 사용자). tests/test_live3d_vram_import.gd가 지킨다.
##                                     줄이려면 --tex=<px> 또는 굽기 작업의 "live3d_tex" → 그 크기로 줄이고 VRAM 압축
##                                     굽기 작업의 "live3d_max_tex" → 그보다 크면 그 크기로만 줄이고 무손실 그대로 (정예 2048, 사용자 12-14)
##   assets/live3d/<이름>/material.tres
##   assets/live3d/<이름>/model.scn    뼈대 + 스킨 메시 (LOD·그림자 메시·동작 없이)
##   assets/live3d/<이름>/anims/*.res   동작 원본 (구간 자르기는 게임이 한다: live3d_library.gd)
##   data/live3d/<이름>.tres           설정 (굽기 작업 tools/bake/jobs/<이름>.json에서)
## 작업의 "live3d_model"이 있으면 그 모델로 (실시간용으로 면을 줄인 사본 등, 굽기는 "model" 그대로)
## 두 번 돌린다 (사이에 가져오기):
##   godot --headless --path . -s res://tools/live3d/pack_model.gd -- yi_sun_sin --stage=1 [--tex=1024 (줄이기)]
##   godot --headless --path . --import
##   godot --headless --path . -s res://tools/live3d/pack_model.gd -- yi_sun_sin --stage=2
## 굽기 작업의 동작 구간(start·end·loop·times)만 바꿨으면 (예: 평타 다시 자르기) 모델 없이 설정만 맞춘다:
##   godot --headless --path . -s res://tools/live3d/pack_model.gd -- yi_sun_sin --stage=sync
## (구간의 정본은 굽기 작업 JSON. tests/test_live3d.gd가 둘이 다르면 실패한다.)
## 단 sheets_frozen 영웅(3D 영웅 넷)은 3D 설정이 정본: sync는 거절, stage 2는 모델·동작 파일만 새로 하고 설정은 그대로.

const Lib := preload("res://scripts/art/live3d/live3d_library.gd")
const Retarget := preload("res://tools/live3d/retarget_clip.gd")
const RecolorBake := preload("res://tools/live3d/recolor_bake.gd")
## 달리며 공격할 때 공격 동작을 따르는 윗몸 뼈 (Meshy 자동 뼈대 이름).
const UPPER := ["Spine02", "Spine01", "Spine", "neck", "Head", "head_end", "headfront",
	"LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand", "RightShoulder", "RightArm", "RightForeArm", "RightHand"]


func _initialize() -> void:
	await process_frame  # 씬트리에 들어간 뒤라야 동작 자세를 잴 수 있다 (LevelClip)
	var args := {}
	var names: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv := a.trim_prefix("--").split("=", true, 1)
			args[kv[0]] = kv[1] if kv.size() > 1 else ""
		else:
			names.append(a)
	for n in names:
		var job: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/bake/jobs/%s.json" % n))
		var out := "res://assets/live3d/%s" % n
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out + "/anims"))
		if args.get("stage", "1") == "sync":
			_sync(job, n)
		elif args.get("stage", "1") == "1":
			_stage1(job, out, int(args.get("tex", str(job.get("live3d_tex", 0)))))
		else:
			_stage2(job, out, n)
	quit()


## 텍스처 줄이기 + 재질 (가져오기 전이라 텍스트로 쓴다).
func _stage1(job: Dictionary, out: String, tex: int) -> void:
	var model: Node = (load(String(job.get("live3d_model", job["model"]))) as PackedScene).instantiate()
	var mi := model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var src := mi.get_active_material(0) as BaseMaterial3D
	var img := src.albedo_texture.get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGB8)
	if tex > 0 and tex < img.get_width():  # 줄이기는 고를 때만 (VRAM 압축 함께)
		img.resize(tex, tex, Image.INTERPOLATE_LANCZOS)
	var cap := int(job.get("live3d_max_tex", 0))  # 무손실 상한 (압축 없이 크기만)
	if tex <= 0 and cap > 0 and cap < img.get_width():
		img.resize(cap, cap * img.get_height() / img.get_width(), Image.INTERPOLATE_LANCZOS)
	var rough := src.roughness
	var spec := src.metallic_specular
	if job.has("recolor"):  # 굽기와 같은 다시 칠하기를 텍스처에 (게임은 셰이더를 안 돌림)
		RecolorBake.apply(img, job["recolor"])
		rough = float(job["recolor"].get("roughness", 0.55))
		spec = float(job["recolor"].get("specular", 0.45))
	img.save_png(ProjectSettings.globalize_path(out + "/albedo.png"))
	var hero := ResourceLoader.exists("res://data/heroes/%s.tres" % out.get_file())
	var mode := 2 if tex > 0 or not hero else 0  # 0 = 무손실 (영웅), 2 = VRAM 압축 (적은 늘, 12-15)
	_write(out + "/albedo.png.import", "[remap]\n\nimporter=\"texture\"\ntype=\"CompressedTexture2D\"\n\n[params]\n\n"
		+ "compress/mode=%d\ncompress/high_quality=false\nmipmaps/generate=true\ndetect_3d/compress_to=0\n" % mode)
	_write(out + "/material.tres", "[gd_resource type=\"StandardMaterial3D\" format=3]\n\n"
		+ "[ext_resource type=\"Texture2D\" path=\"%s/albedo.png\" id=\"1\"]\n\n[resource]\n" % out
		+ "albedo_texture = ExtResource(\"1\")\nroughness = %s\nmetallic_specular = %s\n" % [rough, spec])
	model.free()
	print("stage1 ", out, " tex ", img.get_width(), " vram" if mode == 2 else " lossless")


## 메시·뼈대 장면, 동작, 설정.
func _stage2(job: Dictionary, out: String, n: String) -> void:
	var model: Node3D = (load(String(job.get("live3d_model", job["model"]))) as PackedScene).instantiate()
	var ap := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var d := Live3DHeroData.from_job(job)
	d.upper_bones = PackedStringArray(UPPER)
	d.skeleton_path = String(model.get_path_to(model.find_children("*", "Skeleton3D", true, false)[0]))
	var saved := {}
	var aims := {}  # 동작 키 → 다른 모델에서 뼈 방향 맞춰 옮김 (굽기 작업의 "aim", 2·3장 우두머리처럼 웹 뼈대 모델)
	for a in job.get("anims", []) + job.get("live_clips", []):
		aims[String(a["key"])] = bool(a.get("aim", false))
	for c in d.clips:
		var f := String(c.get("file", ""))
		var aim: bool = aims.get(String(c["key"]), false)
		var key := f + ":" + String(c["src"]) + (":aim" if aim else "")
		if not saved.has(key):
			saved[key] = _save_clip(ap, f, String(c["src"]), out, model if aim else null)
		c["file"] = saved[key]
		c.erase("src")
	ap.get_parent().remove_child(ap)
	ap.free()
	if job.has("tighten"):  # 굽기처럼: 팔다리에서 먼 도포·칼집은 몸통에 (rigid보다 먼저)
		print("tighten verts: ", SkinTighten.apply(model, job["tighten"]))
	if job.has("arm_rebind"):  # 팔과 옷이 뒤바뀌어 묶인 모델 (명량 쌍칼 검객 12-29)
		print("arm rebind: ", ArmRebind.apply(model, job["arm_rebind"]))
	if job.has("blade_twin"):  # 한 손 칼을 다른 손에도 (ArmRebind 뒤)
		print("blade twin: ", BladeTwin.apply(model, job["blade_twin"]))
	var rig: Variant = job.get("rigid", {})  # 무기를 손뼈에만 묶어 저장 (게임은 다시 하지 않는다: tools/는 APK에 없다)
	for one: Dictionary in (rig as Array if rig is Array else ([rig] if not (rig as Dictionary).is_empty() else [])):  # 두 손 무기면 목록
		print("rigid weapon verts: ", RigidWeapon.apply(model, one))
	if job.has("flag"):  # 깃대는 손뼈에, 천은 새 뼈에 (RigidWeapon 뒤)
		print("flag cloth: ", FlagCloth.apply(model, job["flag"]))
		d.upper_bones.append(String(job["flag"]["bone"]))
	if job.has("mesh_patch"):  # 칼을 뗀 자리의 구멍 (RigidWeapon 뒤)
		print("mesh patch: ", MeshPatch.apply(model, job["mesh_patch"]))
	d.rigid = {}
	var mat := load(out + "/material.tres") as Material
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		mi.mesh = _plain_mesh(mi.mesh as ArrayMesh, mat)
		mi.skin = mi.skin.duplicate() if mi.skin else null
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if job.has("prop"):  # 굽기와 같은 뼈 소품 (북잡이 북·북채, 12-13): 모델 메시 정리 뒤에 붙여 소품 재질은 그대로
		BoneProp.apply(model, job["prop"])
	for node in model.find_children("*", "", true, false):
		if node.owner != null and node.owner != model and not node.owner.scene_file_path.is_empty():
			continue  # 소품 장면(horn.glb 등) 안 노드는 그 장면 것: 가져오면 인스턴스 + 같은 노드가 두 번 저장돼 만들 때마다 Mesh 하나가 고아로 샜다 (12-16 세그폴트)
		node.owner = model
	var ps := PackedScene.new()
	ps.pack(model)
	print("scene ", ResourceSaver.save(ps, out + "/model.scn", ResourceSaver.FLAG_COMPRESS))
	model.free()
	d.model_path = out + "/model.scn"
	LevelClip.patch(root, d.model_path, d, job)  # 손에 든 총을 겨눈 쪽으로 (동작의 "live_level")
	if job.has("flag"):
		FlagCloth.patch(root, d.model_path, d, job["flag"])
	var why := frozen_refusal(data_path(job, n))
	if not why.is_empty():  # 모델·동작 파일은 새로, 3D 설정(동작 구간)은 손대지 않는다
		push_error(why)
		return
	print("data ", ResourceSaver.save(d, data_path(job, n)), " clips ", d.clips.size())


## 설정 파일 경로: data/live3d/<적·영웅 id>.tres. 굽기 작업 이름과 적 id가 다르면 작업의 "live3d_id"
## (예: 만주 우두머리 boss_general은 biryeo_chieftain 시트를 쓴다 — EnemySprite3D.data_path는 적 id로 찾는다).
static func data_path(job: Dictionary, n: String) -> String:
	return "res://data/live3d/%s.tres" % String(job.get("live3d_id", n))


## 시트를 얼린 3D 영웅 (Live3DHeroData.sheets_frozen, 12-16 사용자): 3D 동작 구간이 정본이라 굽기 작업으로
## 되돌리지 않는다 → 거절 까닭 (""이면 해도 된다). 정말 맞추려면 그 .tres의 sheets_frozen을 먼저 끈다.
static func frozen_refusal(path: String) -> String:
	if not ResourceLoader.exists(path):
		return ""
	var d := load(path) as Live3DHeroData
	if d == null or not d.sheets_frozen:
		return ""
	return "%s: sheets_frozen = true — 3D 동작 구간이 정본이라 굽기 작업으로 덮어쓰지 않음 (3D 설정은 손으로 고치거나, 맞추려면 sheets_frozen을 먼저 끈다)" % path


## 설정의 동작 구간을 굽기 작업과 같게 (동작 파일·모델은 그대로: 자르기는 게임이 한다).
func _sync(job: Dictionary, n: String) -> void:
	var path := data_path(job, n)
	var why := frozen_refusal(path)
	if not why.is_empty():
		push_error(why)
		return
	var d: Live3DHeroData = load(path)
	var fresh := Live3DHeroData.from_job(job)
	for c in d.clips:
		var f := fresh.clip(String(c["key"]))
		# 원본 동작이 바뀌었으면 (예: 2타를 다른 동작에서) 이미 꺼내 둔 anims/<이름>.res로. 없으면 stage 2부터 다시.
		var res := "res://assets/live3d/%s/anims/%s.res" % [n, Lib.norm(String(f.get("src", "")))]
		if String(f.get("file", "")).get_extension() == "res":  # 굽기도 쓰는 옮긴 동작 (reuse.from)
			res = String(f["file"])
		if String(c.get("file", "")).get_file().begins_with("horse_"):  # 말 질주를 섞은 동작 (horse_mount.gd, 12-21): 그대로
			res = String(c["file"])
		if ResourceLoader.exists(res):
			c["file"] = res
		else:
			push_error("%s: clip %s not packed yet (%s) — run stage 1·2" % [n, f.get("src", ""), res])
		for k in ["start", "end", "times", "strike_i", "swing_sec", "yaw", "face", "lift_by"]:
			if f.has(k):
				c[k] = f[k]
			else:
				c.erase(k)
		c["loop"] = f.get("loop", false)
	for f in fresh.clips:  # 굽기 작업에 새로 생긴 동작 (예: 대장 땅 찍기·사망) — 이미 옮겨 둔 .res일 때만
		if d.clip(String(f["key"])).is_empty() and String(f.get("file", "")).get_extension() == "res":
			var c := f.duplicate()
			c.erase("src")
			d.clips.append(c)
	print("sync ", path, " ", ResourceSaver.save(d, path), " clips ", d.clips.size())


## LOD·그림자 메시 없이 표면만 새로 (경로 없는 리소스 → 장면 안에 저장된다).
static func _plain_mesh(src: ArrayMesh, mat: Material) -> ArrayMesh:
	var m := ArrayMesh.new()
	for s in src.get_surface_count():
		var fmt := src.surface_get_format(s)
		var flags := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if fmt & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS else 0
		m.add_surface_from_arrays(src.surface_get_primitive_type(s), src.surface_get_arrays(s), [], {}, flags)
		m.surface_set_material(s, mat)
	return m


## 동작 하나 → anims/<이름>.res. file이 비면 모델 안 동작, 아니면 그 .glb의 동작 (여럿이면 src 이름으로).
## aim_to: 다른 메시의 동작을 이 모델 뼈대로 옮긴다 (retarget_clip.gd aim, 굽기와 같은 식).
func _save_clip(ap: AnimationPlayer, file: String, src: String, out: String, aim_to: Node = null) -> String:
	if file.get_extension() == "res":  # 이미 이 뼈대로 옮겨 둔 동작 (retarget_clip.gd, 굽기도 같은 것을 쓴다)
		return file
	var s: Node = null
	if file != "":
		s = (load(file) as PackedScene).instantiate()
		ap = s.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var names := Array(ap.get_animation_list()).filter(func(x: StringName) -> bool: return x != &"RESET")
	var pick: String = names[0] if file != "" and names.size() == 1 else ""
	for x in names:
		if pick == "" and Lib.norm(_bare(x)) == Lib.norm(src):
			pick = x
	if pick == "":
		push_error("clip not found: %s in %s %s" % [src, file, names])
		return ""
	var a := ap.get_animation(pick).duplicate(true) as Animation
	if aim_to and s:
		var ss := s.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var ds := aim_to.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		a = Retarget.retarget(a, String(s.get_path_to(ss)), ss, Retarget._model_xf(s, ss), ds,
			Retarget._model_xf(aim_to, ds), 30.0, true)
		_repath(a, String(aim_to.get_path_to(ds)))  # 웹 뼈대는 SmartRigArmature/Skeleton3D (retarget은 Armature/… 로 씀)
	var path := "%s/anims/%s.res" % [out, Lib.norm(_bare(pick))]
	print(path, " ", ResourceSaver.save(a, path, ResourceSaver.FLAG_COMPRESS))
	if s:
		s.free()
	return path


## 트랙의 뼈대 경로를 이 모델 것으로 (뼈 이름은 그대로).
static func _repath(a: Animation, skel: String) -> void:
	for i in a.get_track_count():
		var p := String(a.track_get_path(i))
		if ":" in p and p.get_slice(":", 0) != skel:
			a.track_set_path(i, NodePath(skel + ":" + p.get_slice(":", 1)))


## "Armature|Mage_Soell_Cast_3|baselayer" → "Mage_Soell_Cast_3"
static func _bare(n: String) -> String:
	return n.get_slice("|", 1) if "|" in n else n


func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()
