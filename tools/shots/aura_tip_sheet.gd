extends SceneTree
## 광폭 기운 끝 낱장 (12-25, 사용자 "불꽃 끝이 잘리는 경우"): 열두 대장 × 외침 무적·풀리는 순간·평소·이동·걷힘(꿇은 몸)을 세 시각씩.
## godot --rendering-driver opengl3 --resolution 1080x1256 --fixed-fps 60 -s res://tools/shots/aura_tip_sheet.gd -- <출력>
## → <출력>/<id>.png (가로 상태 다섯 × 세로 시각 셋)
## HH_POSE=noryang_shimazu:attack → 그 대장 하나, 그 동작의 시각 다섯(가로) × 보는 쪽 셋(세로): 가로로 누운 총·창 옆 톱니 보기

const BOSSES := {
	"waegun_commander": "hansan_1592", "myeongnyang_kurushima": "myeongnyang_1597", "noryang_shimazu": "noryang_1598",
	"boss_general": "manchuria_395", "yodong_murongxi": "yodong_402", "silla_relief_chief": "silla_relief_400",
	"tsushima_pirate_chief": "tsushima_1419", "four_garrisons_chief": "four_garrisons_1443", "jurchen_chieftain": "gyeongbokgung_1433",
	"cc_frog": "chochungdo", "chochungdo2_mantis": "chochungdo2_garden", "mukpodo_squirrel": "mukpodo_garden"}
## 상태: [동작, 껍질, 걷힘, 끌림(세계 px/초)]
const STATES := [["shout", 1.0, 0.0, 0.0], ["idle", 0.0, 0.8, 0.0], ["idle", 0.0, 0.0, 0.0], ["run", 1.0, 0.0, 420.0], ["groggy", 0.25, 0.0, 0.0]]
const CLOCKS := [3.2, 5.9, 8.3]
const CELL := Vector2i(420, 490)

## HH_POSE의 보는 쪽
const FACES := [Vector2(-1.0, 0.1), Vector2(-0.6, 0.8), Vector2(1.0, 0.1)]

var _out := ""
var _pose := PackedStringArray()


func _initialize() -> void:
	_out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_out)
	_run()


func _run() -> void:
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
	await process_frame
	if OS.get_environment("HH_POSE") != "":
		_pose = OS.get_environment("HH_POSE").split(":")
	for id: String in BOSSES:
		if _pose.size() == 2 and id != _pose[0]:
			continue
		await _one(id, load("res://data/stages/%s.tres" % BOSSES[id]) as StageTheme)
	quit()


func _one(id: String, st: StageTheme) -> void:
	var world := Node2D.new()
	root.add_child(world)
	var pic := Sprite2D.new()
	pic.texture = load(st.background_path)
	pic.modulate = Color(0.45, 0.45, 0.5)
	world.add_child(pic)
	var e: Enemy = load("res://scenes/enemy.tscn").instantiate()
	e.data = (load("res://data/enemies/%s.tres" % id) as EnemyData).duplicate()
	e.data.display_name = ""
	e.ai_seed = 1
	world.add_child(e)
	e.set_physics_process(false)
	e.set_process(false)
	for i in 4:
		await process_frame
	var rig := EnemySprite3D.rig_of(e)
	var el := BossFrenzyAura.element_of(e)
	if GiantForm.data_of(e):  # 다 변신한 거인
		GiantForm.start(e)
		GiantForm.of(e)._set_size(1.0)
		GiantForm.of(e).stage = 3
		e.sprite.scale = Vector2.ONE * EnemySprite.base_scale(e)
	var view := root.get_visible_rect().size
	var cam := Camera2D.new()
	world.add_child(cam)
	cam.make_current()
	var sheet := Image.create(CELL.x * STATES.size(), CELL.y * CLOCKS.size(), false, Image.FORMAT_RGB8)
	for s in STATES.size():
		var q: Array = STATES[s] if _pose.is_empty() else [_pose[1], 1.0, 0.0, 0.0]
		var leave := s == STATES.size() - 1 and _pose.is_empty()
		var a := FrenzyAuraFx.release(e, el.aura, 20.0, BossFallData.get_default().tall) if leave else FrenzyAuraFx.attach(e, el.aura)
		a.set_process(false)
		cam.zoom = Vector2.ONE * minf(view.y / (a._rect.size.y * 1.08), view.x / 640.0)
		var key: String = q[0] if rig.has_anim(q[0]) else "idle"
		for c in CLOCKS.size():
			for i in 7 if c == 0 else 3:
				if q[3] > 0.0:
					e.global_position.x += q[3] / 60.0
				rig.set_facing(Vector2(1.0, 0.25) if q[3] > 0.0 else Vector2(0.35, 1.0), 0.2)
				if _pose.is_empty():
					rig.play_body(key, false, -1.0, 1.0)
				else:
					rig.set_facing(FACES[c], 1.0)
					rig.play_body(key, false, 0.45 + 0.5 * s, 0.0)
				a._follow(1.0 / 60.0)
				for m in a._mats:
					m.set_shader_parameter("seconds", CLOCKS[c])
					m.set_shader_parameter("level", 1.0)
					m.set_shader_parameter("shell", q[1])
					m.set_shader_parameter("burst", q[2])
					if leave:
						m.set_shader_parameter("rest", 1.0)
						m.set_shader_parameter("flow", el.aura.flow * 1.7)
				cam.global_position = a.global_position + a._rect.get_center()
				await process_frame
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			img.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(img, Rect2i(Vector2i.ZERO, CELL), Vector2i(s * CELL.x, c * CELL.y))
		a.free()
		e.global_position = Vector2.ZERO
	sheet.save_png("%s/%s.png" % [_out, id])
	print("[tip] %s" % id)
	world.queue_free()
	await process_frame
