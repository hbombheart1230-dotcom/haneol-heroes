extends SceneTree
## 굽기 모양 맞추기 시범 (2026-12-01 밤샘 6번): 커뮤니티 모델(.glb 사본)을 지금 굽기 기본값과 전장 굽기 모양(grade) 둘로
## 한 장씩 그려 비교한다. 게임 파일은 안 바꾼다. 창 모드(GPU) 필요:
##   godot --path . -s res://tools/bake/grade_trial.gd -- --grade=<grade.json> --out=<폴더> <모델.glb> ...
## grade.json: {"light": {...bake_sprites와 같은 이름 + ambient_color}, "recolor": {...}, "ink": {...},
##              "target_value": 0.42 (밝기 맞추기: 불투명 화소 평균 밝기를 이 값으로 — 모델마다 빛 세기를 두 번 굽기로 맞춘다)}
## 기본(지금): bake_sprites 기본 빛 + 왜군 정예 먹 값.

const Bake := preload("res://tools/bake/bake_sprites.gd")
const FRAME := 320
const DEFAULT_INK := {"inner_line": 0.1, "line_px": 1.6, "wash_amount": 0.5, "grain": 0.05}

var _vp: SubViewport
var _post: SubViewport
var _sun: DirectionalLight3D
var _rim: DirectionalLight3D
var _env: Environment
var _pivot: Node3D
var _cam: Camera3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var grade := {}
	var out := "user://grade_trial"
	var models: Array[String] = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--grade="):
			grade = JSON.parse_string(FileAccess.get_file_as_string(a.substr(8)))
		elif a.begins_with("--out="):
			out = a.substr(6)
		else:
			models.append(a)
	DirAccess.make_dir_recursive_absolute(out)
	for path in models:
		var nm := path.get_file().get_basename()
		for yaw in [0.0, 45.0]:
			var tag := "%s_y%d" % [nm, int(yaw)]
			var base := await _shot(path, {}, yaw, false)
			base.save_png("%s/%s_now.png" % [out, tag])
			var g := await _shot(path, grade, yaw, true)
			g.save_png("%s/%s_grade.png" % [out, tag])
			print("[grade] %s now L=%.3f grade L=%.3f" % [tag, _mean_value(base), _mean_value(g)])
	print("GRADE DONE")
	quit(0)


func _shot(path: String, grade: Dictionary, yaw: float, graded: bool) -> Image:
	_build(path, grade, yaw)
	var img := await _render()
	if graded and grade.has("target_value"):  # 밝기 맞추기: 빛 세기를 목표/지금 비율로 한 번 고쳐 다시 굽는다
		var now := _mean_value(img)
		if now > 0.01:
			var k := clampf(float(grade["target_value"]) / now, 0.5, 2.2)
			_sun.light_energy *= k
			_env.ambient_light_energy *= k
			img = await _render()
	_clear()
	return img


func _render() -> Image:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	return (_post if _post else _vp).get_texture().get_image()


func _build(path: String, grade: Dictionary, yaw: float) -> void:
	_vp = SubViewport.new()
	_vp.size = Vector2i(FRAME, FRAME)
	_vp.transparent_bg = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_vp)
	var world := Node3D.new()
	_vp.add_child(world)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.size = 2.4
	var cam_pos := Vector3(0, 6.0, 7.0)
	_cam.transform = Transform3D(Basis.looking_at(Vector3(0, 0.9, 0) - cam_pos, Vector3.UP), cam_pos)
	world.add_child(_cam)
	_cam.current = true
	var light: Dictionary = grade.get("light", {})
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(float(light.get("key_pitch", -50.0)), float(light.get("key_yaw", -30.0)), 0)
	_sun.light_energy = float(light.get("key", 1.2))
	_sun.light_color = Color(light.get("key_color", "#ffffff"))
	world.add_child(_sun)
	if float(light.get("rim", 0.0)) > 0.0:
		_rim = DirectionalLight3D.new()
		_rim.rotation_degrees = Vector3(-25, 160, 0)
		_rim.light_energy = float(light["rim"])
		_rim.light_color = Color(light.get("rim_color", "#cfe0ff"))
		world.add_child(_rim)
	var we := WorldEnvironment.new()
	_env = Environment.new()
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(light.get("ambient_color", "#e6e0d9"))
	_env.ambient_light_energy = float(light.get("ambient", 0.6))
	we.environment = _env
	world.add_child(we)
	_pivot = Node3D.new()
	world.add_child(_pivot)
	var model := _load_glb(path)
	_pivot.add_child(model)
	_fit(model)
	_pivot.rotation_degrees.y = yaw
	if grade.has("recolor"):
		Bake._recolor(model, grade["recolor"])
	_post = _make_post(grade.get("ink", DEFAULT_INK))


## 사본 .glb를 가져오기 없이 읽는다 (원본·프로젝트 파일 안 건드림).
func _load_glb(path: String) -> Node3D:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_file(path, st) != OK:
		push_error("glb 못 읽음: " + path)
		return Node3D.new()
	return doc.generate_scene(st) as Node3D


## 키를 1.8로 맞추고 발을 0에 (모델마다 크기·원점이 달라서).
func _fit(model: Node3D) -> void:
	var box := AABB()
	var first := true
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var b := m.global_transform * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first or box.size.y <= 0.0:
		return
	var s := 1.8 / box.size.y
	model.scale = Vector3.ONE * s
	model.position = -Vector3(box.get_center().x, box.position.y, box.get_center().z) * s


func _make_post(ink: Dictionary) -> SubViewport:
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
	for key in ink:
		mat.set_shader_parameter(key, ink[key])
	rect.material = mat
	vp.add_child(rect)
	return vp


func _clear() -> void:
	for n in [_vp, _post]:
		if n:
			n.queue_free()
	_vp = null
	_post = null
	_rim = null


## 불투명 화소의 평균 밝기 (HSV 명도).
static func _mean_value(img: Image) -> float:
	var sum := 0.0
	var n := 0
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			var c := img.get_pixel(x, y)
			if c.a > 0.5:
				sum += c.v
				n += 1
	return sum / maxf(n, 1)
