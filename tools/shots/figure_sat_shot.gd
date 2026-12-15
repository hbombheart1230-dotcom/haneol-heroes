extends SceneTree
## [probe — 합치지 않음] 인물 대 인물 채도 (사용자 12-08 "구루시마랑 순신이 서 있는 것만 봐도 채도가 다르다").
## 명량 같은 자리·같은 조명에서 영웅 넷과 적을 하나씩 영웅 곁에 세워 반 크기로 찍는다. 적은 재질 값을 단계별로 꺼 가며:
##   s0 지금 / s1 망령 물듦 끔 / s2 몸 값까지 중립(채도·대비 1, 밝기·물들임 0 = 구운 그림 그대로) / fx 고친 안 (HH_FIX_SAT·HH_FIX_LIFT)
##   bg 그 적을 숨긴 같은 화면 (몸 화소 가르기)
## godot --path . --resolution 720x1280 -s res://tools/shots/figure_sat_shot.gd -- <out> <영웅들 쉼표> <적들 쉼표> [pair]
## pair를 주면 마지막에 순신 + 구루시마 + 졸병 셋을 세운 지금/고친 뒤 한 장 재료(pair_now.png, pair_fix.png)도 찍는다.

const STAGE := &"myeongnyang_1597"
const OFF := Vector2(150, 10)
const BOX := Vector2i(280, 360)

var main: Node
var out := ""
var fix_sat := 1.0
var fix_lift := 0.0
var fix_contrast := 1.0


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	fix_sat = float(OS.get_environment("HH_FIX_SAT")) if OS.has_environment("HH_FIX_SAT") else 1.0
	fix_lift = float(OS.get_environment("HH_FIX_LIFT")) if OS.has_environment("HH_FIX_LIFT") else 0.0
	fix_contrast = float(OS.get_environment("HH_FIX_CONTRAST")) if OS.has_environment("HH_FIX_CONTRAST") else 1.0
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_fig_%d.cfg" % OS.get_process_id()
	var heroes := args[1].split(",")
	var foes := args[2].split(",") if args.size() > 2 else PackedStringArray()
	for i in heroes.size():
		await _open(StringName(heroes[i]))
		await _hero_shot(heroes[i])
		if i == 0:
			for f in foes:
				await _foe_shot(f)
			if args.size() > 3 and args[3] == "pair":
				await _pair()
		main.queue_free()
		await _frames(20)
	quit()


func _open(hero: StringName) -> void:
	main = await ShotStage.open(self, STAGE, hero)
	await _frames(60)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.active = false
	for n in get_nodes_in_group(Enemy.GROUP):
		(n as Node).queue_free()
	var p := main.get_node("Player") as Player
	p.grant_invulnerability(9999.0)
	var aa := p.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED
	for i in 20:
		p.facing = Vector2.DOWN
		await process_frame
	p.process_mode = Node.PROCESS_MODE_DISABLED
	main.hud.visible = false  # 물결 띠·단추가 끼지 않게


func _player() -> Player:
	return main.get_node("Player") as Player


func _spot() -> Vector2:
	return _player().global_position


func _snap(name: String, centre: Vector2) -> void:
	for n in root.find_children("*", "CanvasItem", true, false):  # 예고 띠가 몸 화소에 끼지 않게
		var s := n.get_script() as Script
		if s and (String(s.get_global_name()).contains("Telegraph") or RegEx.create_from_string("telegraph|warn|lane|volley|formation|tell").search(s.resource_path.to_lower())):
			(n as CanvasItem).visible = false
	await _frames(3)
	var img := root.get_texture().get_image()
	var k := img.get_height() / main.get_viewport().get_visible_rect().size.y
	var c := (main.get_viewport().get_canvas_transform() * centre) * k
	var size := Vector2i(Vector2(BOX) * k)
	var r := Rect2i(Vector2i(c) - Vector2i(size.x / 2, int(size.y * 0.7)), size).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	img.get_region(r).save_png(out.path_join(name + ".png"))


func _hero_shot(hero: String) -> void:
	var p := _player()
	await _snap("hero_%s_s0" % hero, p.global_position)
	p.visible = false
	await _snap("hero_%s_bg" % hero, p.global_position)
	p.visible = true


func _spawn(id: String, at: Vector2) -> Enemy:
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var e := sp.spawn_at(load("res://data/enemies/%s.tres" % id) as EnemyData, at + Vector2(0, 2400))  # 멀리서 등장 연출을 마치고
	if e.attack:
		e.attack.hold_left = 999.0
	await _frames(45)
	e.process_mode = Node.PROCESS_MODE_DISABLED
	e.global_position = at
	e.modulate = Color.WHITE
	await _frames(2)
	return e


func _mats(e: Node) -> Array[ShaderMaterial]:
	var out_m: Array[ShaderMaterial] = []
	for n in e.find_children("*", "CanvasItem", true, false) + [e]:
		var m := (n as CanvasItem).material as ShaderMaterial
		if m and m.get_shader_parameter("body_sat") != null and not out_m.has(m):
			out_m.append(m)
	return out_m


const KEYS := ["body_sat", "body_contrast", "body_lift", "tint_mix", "ghost_color", "rim_color", "halo_alpha", "ink_outline_alpha"]


func _stage(ms: Array[ShaderMaterial], step: String, keep: Array) -> void:
	for i in ms.size():
		var m := ms[i]
		for j in KEYS.size():
			m.set_shader_parameter(KEYS[j], keep[i][j])
		var g: Color = keep[i][4]
		if not step in ["pic", "pfx"]:  # 재기: 테두리·번짐·먹 테두리 끄고 몸만 (그림용 pic은 그대로)
			m.set_shader_parameter("rim_color", Color(keep[i][5], 0.0))
			m.set_shader_parameter("halo_alpha", 0.0)
			m.set_shader_parameter("ink_outline_alpha", 0.0)
		if step in ["s1", "s2"]:
			m.set_shader_parameter("ghost_color", Color(g, 0.0))
		if step == "s2":
			m.set_shader_parameter("body_sat", 1.0)
			m.set_shader_parameter("body_contrast", 1.0)
			m.set_shader_parameter("body_lift", 0.0)
			m.set_shader_parameter("tint_mix", 0.0)
		if step == "fx" or step == "pfx":
			m.set_shader_parameter("body_sat", maxf(float(keep[i][0]), 1.0) * fix_sat)
			m.set_shader_parameter("body_lift", float(keep[i][2]) + fix_lift)
			m.set_shader_parameter("body_contrast", float(keep[i][1]) * fix_contrast)


func _keep(ms: Array[ShaderMaterial]) -> Array:
	return ms.map(func(m: ShaderMaterial) -> Array: return KEYS.map(func(k: String) -> Variant: return m.get_shader_parameter(k)))


func _foe_shot(id: String) -> void:
	var at := _spot() + OFF
	var e: Enemy = await _spawn(id, at)
	var ms := _mats(e)
	var keep := _keep(ms)
	var steps := ["pic"] if OS.has_environment("HH_FIG_PIC") else ["s0", "s1", "s2", "fx"]
	for step in steps:
		_stage(ms, step, keep)
		await _snap("foe_%s_%s" % [id, step], at)
	_stage(ms, "s0", keep)
	e.visible = false
	await _snap("foe_%s_bg" % id, at)
	print("[fig] %s mats=%d %s" % [id, ms.size(), str(keep)])
	e.queue_free()
	await _frames(5)


func _pair() -> void:
	var p := _spot()
	var a: Enemy = await _spawn("myeongnyang_kurushima", p + Vector2(-190, -20))
	var b: Enemy = await _spawn("myeong_ashigaru", p + Vector2(150, 20))
	var ms := _mats(a) + _mats(b)
	var keep := _keep(ms)
	var img_rect_centre := p + Vector2(-20, 0)
	for step in ["pic", "pfx"]:
		_stage(ms, step, keep)
		await _frames(3)
		var img := root.get_texture().get_image()
		var k := img.get_height() / main.get_viewport().get_visible_rect().size.y
		var c := (main.get_viewport().get_canvas_transform() * img_rect_centre) * k
		var size := Vector2i(Vector2(640, 520) * k)
		img.get_region(Rect2i(Vector2i(c) - Vector2i(size.x / 2, int(size.y * 0.72)), size).intersection(Rect2i(Vector2i.ZERO, img.get_size()))) \
			.save_png(out.path_join("pair_%s.png" % ("now" if step == "pic" else "fix")))
	_stage(ms, "s0", keep)


func _frames(n: int) -> void:
	for i in n:
		await process_frame
