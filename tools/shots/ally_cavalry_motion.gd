extends SceneTree
## 만주 아군 기병 돌격 — 움직임만 (33, 아군 지원 ㉡): 있는 3D 말·기수(yodong_rider_horse)를 말마다 제 리그로 그린다.
## 말마다 다리 박자(시작 위상·배속)·크기·간격·뜸이 다르다. 한 장 그림을 밀지 않는다. 옷은 쪽빛, 말은 잿빛(적 고리 기마와 갈리게), 발밑 불꽃 없음.
## godot --path . --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/ally_cavalry_motion.gd -- <out 폴더> [초=7] [말 수=13]
## 프레임은 {out}/f_NNN.png (30프레임/초) + times.txt (capture.yml gif_dir 용).

const LIVE := "res://data/live3d/yodong_rider.tres"
const ENEMY := "res://data/enemies/yodong_ring_rider.tres"
const RECOLOR := "res://tools/bake/recolor.gdshader"
const VIEW := Vector2(360, 640)
const SHADOW_COLOR := Color(0.08, 0.06, 0.04, 0.34)
## 옷(쪽빛)·말(잿빛) 4단: 어둠·중간·밝음·빛.
const CLOTH := ["#0b1530", "#1d3f7a", "#4f7fc4", "#d6e6f7"]
const HORSE := ["#2a2a2c", "#6d6e70", "#b5b5b2", "#f1efe8"]


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var secs := float(a[1]) if a.size() > 1 else 7.0
	var count := int(a[2]) if a.size() > 2 else 13
	DirAccess.make_dir_recursive_absolute(out)
	root.content_scale_size = Vector2i(VIEW)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	var d := load(LIVE) as Live3DHeroData
	var ed := load(ENEMY) as EnemyData
	var rig_script := load(EnemySprite3D.RIG_SCRIPT) as GDScript
	var durs := EnemySprite3D.durations(ed.sprite_sheet, d)
	var bg := ColorRect.new()
	bg.color = Color(0.72, 0.58, 0.36)
	bg.size = VIEW
	root.add_child(bg)
	var rng := RandomNumberGenerator.new()
	rng.seed = 395
	var slots := _slots(count)
	var run_len := float(durs.get("run", 0.5833))
	var gait := 0.86  # 달리기 배속 (1 = 질주 그대로). 쐐기는 그 배속의 땅 빠르기로 가서 발이 미끄러지지 않게
	var v_form := d.run_px_per_sec * gait
	var horses: Array = []
	for i in slots.size():
		var size_k := rng.randf_range(0.92, 1.08)
		var model: Node3D = rig_script.call("load_model", d.model_path)
		_recolor(model)
		var rig: Node = rig_script.new()
		root.add_child(rig)
		rig.setup(d, durs, model)
		var spr := Sprite2D.new()
		spr.texture = rig.call("texture")
		spr.material = EnemySprite3D.material_for(ed, d, null)
		(spr.material as ShaderMaterial).set_shader_parameter("texel_scale", d.render_scale)
		spr.scale = Vector2.ONE * size_k / d.render_scale
		root.add_child(spr)
		var speed_k := gait * rng.randf_range(0.93, 1.07)  # 말마다 다리 박자
		var phase := rng.randf()
		rig.call("play_body", "run", true, phase * run_len, speed_k)
		rig.call("set_facing", Vector2.RIGHT, 1.0)
		var shadow := Sprite2D.new()  # 발밑 그림자: 말마다 제 크기 (붓 질감 흐린 먹)
		shadow.texture = load("res://assets/vfx/ink_wash.png")
		shadow.modulate = SHADOW_COLOR
		shadow.scale = Vector2(0.34, 0.16) * size_k
		root.add_child(shadow)
		root.move_child(shadow, 1)
		horses.append({"rig": rig, "spr": spr, "sh": shadow, "slot": slots[i], "size": size_k, "speed": speed_k,
			"bob": rng.randf() * TAU, "bobf": rng.randf_range(0.95, 1.2), "drift": rng.randf_range(-6.0, 6.0), "dp": rng.randf() * TAU})
	var shots: Array[Image] = []
	var lines := PackedStringArray()
	var t := 0.0
	var k := 0
	var x0 := -340.0
	while t < secs:
		await process_frame
		var dt := 1.0 / 60.0
		t += dt
		var lead := x0 + v_form * t
		for h in horses:
			var s := h["slot"] as Vector2
			var drift := float(h["drift"]) * sin(t * 1.3 + float(h["dp"]))  # 간격이 조금씩 흔들림
			var p := Vector2(lead + s.x + drift, 330.0 + s.y)
			var hop := -3.5 * absf(sin(t * TAU / run_len * float(h["speed"]) * float(h["bobf"]) + float(h["bob"])))
			(h["spr"] as Sprite2D).position = p + Vector2(0, hop - 40.0)
			(h["sh"] as Sprite2D).position = p + Vector2(0, 10.0)
		await RenderingServer.frame_post_draw
		k += 1
		if k % 2 == 0:
			var img := root.get_texture().get_image()
			img.resize(int(VIEW.x), int(VIEW.y), Image.INTERPOLATE_BILINEAR)
			shots.append(img)
			lines.append("%d" % int(t * 1000.0))
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var fl := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines))
	fl.close()
	quit()


## 쐐기: 맨 앞 하나, 뒤로 갈수록 한 줄씩 넓어진다. 줄마다 앞뒤·좌우를 조금씩 어긋나게 (한 줄로 서지 않게). 위쪽 말이 아래쪽보다 뒤.
static func _slots(n: int) -> Array[Vector2]:
	var rows := [1, 2, 3, 3, 4]
	var out: Array[Vector2] = []
	var r := 0
	for row in rows:
		for j in row:
			if out.size() >= n:
				return out
			var y := (j - (row - 1) * 0.5) * 62.0 + sin(r * 2.1 + j * 1.7) * 9.0
			var x := -r * 64.0 - absf(y) * 0.35 + cos(r * 1.3 + j * 2.9) * 12.0
			out.append(Vector2(x, y))
		r += 1
	return out


## 기수 옷은 쪽빛, 말은 잿빛 (적 고리 기마와 갈리게). 원래 텍스처의 밝기를 4단 색으로 옮긴다.
static func _recolor(model: Node) -> void:
	var shader := load(RECOLOR) as Shader
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var stops: Array = HORSE if String(m.name).to_lower().contains("horse") else CLOTH
		for i in m.mesh.get_surface_count():
			var src := m.get_active_material(i) as BaseMaterial3D
			var mat := ShaderMaterial.new()
			mat.shader = shader
			if src and src.albedo_texture:
				mat.set_shader_parameter("albedo_tex", src.albedo_texture)
			for c in 4:
				mat.set_shader_parameter("c%d" % c, Color(stops[c]))
			mat.set_shader_parameter("mix_amount", 0.8)
			mat.set_shader_parameter("gain", 1.15)
			m.set_surface_override_material(i, mat)
