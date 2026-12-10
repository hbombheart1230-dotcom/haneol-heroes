extends SceneTree
## 모든 .gdshader를 실제 렌더러(창)에서 한 번씩 그려 컴파일시킨다 — headless(가짜 렌더러)는 셰이더를 컴파일하지 않아
## 오류를 못 잡는다 (0.4.2 enemy_live: varying 선언이 vertex() 뒤라 폰에서 한산 우두머리가 셰이더 없이 그려짐).
## 직접 부르지 말고 tools/test/shader_gl_check.py로 (출력의 "SHADER ERROR"를 세어 판정한다).
## 사용자 인자: --selftest 면 일부러 깨진 셰이더 하나(그 사고와 같은 꼴)를 더 그린다 (도구가 오류를 잡는지 확인용).

const SKIP_DIRS := ["res://addons", "res://.godot", "res://android", "res://build"]
const FRAMES := 12

## 0.4.2 사고와 같은 꼴: vertex()에서 쓰는 varying을 그 뒤에 선언.
const BROKEN := "shader_type canvas_item;\nvoid vertex() { flash_v = 1.0; }\nvarying float flash_v;\nvoid fragment() { COLOR.a *= flash_v; }\n"

var _frames := 0


func _initialize() -> void:
	var files: Array[String] = []
	_walk("res://", files)
	files.sort()
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0, 2)
	root.add_child(cam)
	for p in files:
		var sh := load(p) as Shader
		if sh == null:
			print("[shader-gl] LOAD FAIL ", p)
			continue
		_draw(sh)
		print("[shader-gl] drawn ", p, " mode=", _mode_name(sh.get_mode()))
	if "--selftest" in OS.get_cmdline_user_args():
		var bad := Shader.new()
		bad.code = BROKEN
		_draw(bad)
		print("[shader-gl] drawn <selftest broken varying> mode=canvas_item")
	print("[shader-gl] count=", files.size())


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == FRAMES:
		print("[shader-gl] done frames=", _frames)
	return _frames >= FRAMES


func _draw(sh: Shader) -> void:
	var m := ShaderMaterial.new()
	m.shader = sh
	match sh.get_mode():
		Shader.MODE_CANVAS_ITEM:
			var s := Sprite2D.new()
			s.texture = PlaceholderTexture2D.new()
			s.material = m
			root.add_child(s)
		Shader.MODE_SPATIAL:
			var mi := MeshInstance3D.new()
			mi.mesh = QuadMesh.new()
			mi.material_override = m
			root.add_child(mi)
		_:
			print("[shader-gl] NOT DRAWN (mode ", _mode_name(sh.get_mode()), ") ", sh.resource_path)


func _walk(dir: String, out: Array[String]) -> void:
	if dir.trim_suffix("/") in SKIP_DIRS:
		return
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gdshader"):
			out.append(dir.path_join(f))
	for sub in DirAccess.get_directories_at(dir):
		if not sub.begins_with("."):
			_walk(dir.path_join(sub), out)


static func _mode_name(m: int) -> String:
	return ["spatial", "canvas_item", "particles", "sky", "fog"][m] if m >= 0 and m < 5 else str(m)
