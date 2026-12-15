extends SceneTree
## 적 품질 비교판 (12-15 '2·3장 적 품질 들쑥날쑥' 분석): 한 전장 바닥에 영웅 + 적을 세 줄로 세워 찍고 (세로 330x587 등),
## 적마다 따로 그려 화면 키(영웅=100)·늘림·몸 밝기/채도·세부 밀도·셰이더 값을 잰다. 분석용, 게임 코드는 바꾸지 않는다.
## godot --path . --resolution 330x587 -s res://tools/shots/quality_lineup_shot.gd -- <출력 폴더> <이름> <전장> <영웅> <대장> <중장 id+id..> <정예> <졸병> [look=번호]
## 졸병 줄의 맨 앞에 영웅이 선다. 나오는 것: <이름>.png, [q] 줄 (godot.log), <이름>_<id>.png (따로 그린 것).

const KEYS := ["line_px", "inner_line", "wash_amount", "grain", "tone", "sat_boost", "mid_lift", "line_alpha",
	"rim_width", "rim_halo", "body_lift", "body_contrast", "tint_mix", "ink_px", "ink_alpha", "halo"]
var _out := ""
var _hero_h := 0.0


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	_out = a[0]
	var name: String = a[1]
	GameSettings.settings_path = OS.get_user_data_dir() + "/quality_probe_%s.cfg" % name
	DirAccess.remove_absolute(GameSettings.settings_path)
	ShotStage.skip_menus(StringName(a[2]), StringName(a[3]))
	# 9번째 인자 look=<번호>: 적 보기값 한 벌 후보 (data/feel/enemy_look_unify.tres presets, -1 = 지금 그대로)
	if a.size() > 8 and a[8].begins_with("look="):
		var i := int(a[8].substr(5))
		var cfg := load("res://data/feel/enemy_look_unify.tres") as EnemyLookUnifyConfig
		EnemyLookUnify.set_preset(cfg.presets[i] if i >= 0 and i < cfg.presets.size() else null)
		print("[q] look %d" % i)
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var stages: Array[StageTheme] = []
	stages.assign(main.get("stages"))
	stages.append(load("res://data/stages/%s.tres" % a[2]) as StageTheme)
	main.set("stages", stages)
	root.add_child(main)
	for i in 10:
		await process_frame
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	spawner.active = false
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(999.0)
	await _wait(4.5)
	var cam := player.get_viewport().get_camera_2d()
	var inv := player.get_viewport().get_canvas_transform().affine_inverse()  # 화면 → 세계 (카메라 고정 뒤 그대로)
	var vr := player.get_viewport().get_visible_rect().size
	var hero_pos := Vector2.ZERO
	var cam_keep := cam.global_position if cam else Vector2.ZERO
	player.global_position += Vector2(0, 2400)  # 세우는 동안 적이 영웅을 노리지 않게
	if cam:
		cam.set_physics_process(false)
		cam.set_process(false)
		cam.global_position = cam_keep
	var zoom := cam.zoom.x if cam else 1.0
	var row_y := [0.34, 0.555, 0.745, 0.915]  # 발 높이 (화면 위에서 아래로 몫)
	var enemies: Array[Enemy] = []
	for c in main.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	for line in 4:
		var ids: Array = Array(a[4 + line].split("+", false)) if a.size() > 4 + line else []
		if line == 3:
			ids.push_front("@hero")
		for i in ids.size():
			var x := (float(i) + 0.5) / float(ids.size()) * 2.0 - 1.0
			var pos: Vector2 = inv * Vector2((x * 0.84 + 1.0) * 0.5 * vr.x, row_y[line] * vr.y)
			if ids[i] == "@hero":
				hero_pos = pos
				continue
			var path := "res://data/enemies/%s.tres" % ids[i]
			if not ResourceLoader.exists(path):
				print("[q] %s missing" % ids[i])
				continue
			var d := (load(path) as EnemyData).duplicate() as EnemyData
			d.move_speed = 0.0  # 제자리 (영웅은 멀리 있어 공격도 안 닿는다)
			var e := spawner.spawn_at(d, pos)
			if e:
				enemies.append(e)
	await _wait(2.0)  # 나타나기(흐려짐) 끝날 때까지
	for e in enemies:
		if is_instance_valid(e):
			e.process_mode = Node.PROCESS_MODE_DISABLED
	player.global_position = hero_pos
	if cam:
		cam.global_position = cam_keep
	await _wait(0.3)
	player.process_mode = Node.PROCESS_MODE_DISABLED
	await _wait(1.2)
	for e in enemies:
		if is_instance_valid(e):
			e.process_mode = Node.PROCESS_MODE_DISABLED
	await _wait(0.3)
	root.get_texture().get_image().save_png("%s/%s.png" % [_out, name])
	print("[q] zoom %.3f" % zoom)
	var hs := _sprite_of(player)
	if hs:
		_hero_h = (await _measure(name, "hero_" + a[3], hs, zoom, 0))["h"]
	for e in enemies:
		if is_instance_valid(e) and e.sprite:
			var d := e.data
			var tier := 3 if d.is_boss else (2 if d.boss_feel != null else (1 if d.is_elite else 0))
			var live := e.sprite.has_meta(&"live3d_rig") or e.has_meta(&"live3d_rig")
			await _measure(name, String(d.id), e.sprite, zoom, tier, live)
	main.queue_free()
	await _wait(0.3)
	quit()


func _sprite_of(p: Node) -> AnimatedSprite2D:
	for n in p.find_children("*", "AnimatedSprite2D", true, false):
		var s := n as AnimatedSprite2D
		if s.visible and s.sprite_frames:
			return s
	return null


## 따로 그려 잰다: 불투명 높이(world px) → 영웅 대비, 늘림(텍스처 1px이 S20 화면 몇 px), 몸 밝기·채도, S20 크기에서의 세부(밝기 기울기 평균).
func _measure(name: String, id: String, src: AnimatedSprite2D, zoom: float, tier: int, live := false) -> Dictionary:
	var tex := src.sprite_frames.get_frame_texture(src.animation, src.frame)
	var gs := src.global_transform.get_scale().abs()
	var size := Vector2i((Vector2(tex.get_size()) * gs).ceil()) + Vector2i(8, 8)
	var vp := SubViewport.new()
	vp.size = size
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var s := Sprite2D.new()
	s.texture = tex
	s.material = src.material
	s.scale = gs
	s.flip_h = src.flip_h
	s.modulate = Color(src.modulate.r, src.modulate.g, src.modulate.b, minf(src.modulate.a, 1.0))
	s.position = Vector2(size) * 0.5
	vp.add_child(s)
	root.add_child(vp)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.save_png("%s/%s_%s.png" % [_out, name, id])
	var top := -1
	var bottom := -1
	var n := 0
	var sl := 0.0
	var ss := 0.0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.5:
				if top < 0:
					top = y
				bottom = y
				n += 1
				sl += 0.299 * c.r + 0.587 * c.g + 0.114 * c.b
				ss += c.s
	var h := float(bottom - top + 1) if top >= 0 else 0.0
	var k := zoom * 1.5  # world px → S20 화면 px (기준 720 폭 → 1080)
	var small := img.duplicate() as Image
	small.resize(maxi(1, int(img.get_width() * k)), maxi(1, int(img.get_height() * k)), Image.INTERPOLATE_BILINEAR)
	var g := 0.0
	var gn := 0
	for y in range(1, small.get_height() - 1):
		for x in range(1, small.get_width() - 1):
			var c := small.get_pixel(x, y)
			if c.a > 0.9:
				var dx := small.get_pixel(x + 1, y).get_luminance() - small.get_pixel(x - 1, y).get_luminance()
				var dy := small.get_pixel(x, y + 1).get_luminance() - small.get_pixel(x, y - 1).get_luminance()
				g += sqrt(dx * dx + dy * dy)
				gn += 1
	var params := ""
	var sm := src.material as ShaderMaterial
	if sm and sm.shader:
		params = sm.shader.resource_path.get_file()
		for key in KEYS:
			var v: Variant = sm.get_shader_parameter(key)
			if v is float or v is int:
				params += " %s=%.2f" % [key, v]
	var rel := h / _hero_h * 100.0 if _hero_h > 0.0 else 100.0
	print("[q] %s tier=%d live=%s size=%.0f h=%.0f S20px=%.0f tex=%dx%d stretch=%.2f L=%.3f S=%.3f detail=%.3f | %s" % [
		id, tier, live, rel, h, h * k, tex.get_width(), tex.get_height(), gs.y * k, sl / maxf(n, 1), ss / maxf(n, 1),
		g / maxf(gn, 1), params])
	vp.queue_free()
	return {"h": h}


func _wait(sec: float) -> void:
	await create_timer(sec, true, false, true).timeout
