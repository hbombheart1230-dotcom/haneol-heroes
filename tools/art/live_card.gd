extends SceneTree
## 소개 카드 원화 다시 찍기 (12-15 메인 "카드를 지금 3D 모습에서 새로"): 실제 전장에 적을 세워 게임과 같은 실시간 3D 리그·
## 같은 그림 재료(먹선·붓 테두리·우두머리 먹·무대 색, EnemySprite3D.material_for)로 서기 자세를 크게 한 장 찍는다.
## 리그 화면만 크게 (카메라 폭 그대로) 하고 texel_scale을 올려 선·테두리 굵기를 맞춘다 (--rim 몫, 기본 게임의 0.4).
## 자르기·아래 먹 번짐은 tools/art/live_card_cut.py (portrait_cutout.cutout)가 한다.
##   godot --path . -s res://tools/art/live_card.gd -- <출력 폴더> <전장> <영웅> <id+id+...> [--px=2048] [--yaw=0.45] [--rim=0.4]
## 나오는 것: <출력 폴더>/<id>.png (투명 바탕 온몸), [card] 줄.

var _px := 2048
## 정면에서 돌린 몫 (화면 방향 x: atan2(0.45, 1) ≈ 0.42 라디안, 3/4 얼굴). 옛 카드(portrait_render YAW 0.45)와 비슷하게.
var _yaw := 0.45
## --rim=<몫>: 선·테두리 굵기를 게임 비율의 이만큼 (카드는 인물이 화면 가득이라 게임 굵기면 테두리가 큰 띠가 된다).
var _rim := 0.4


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	for s: String in a.slice(4):
		if s.begins_with("--px="):
			_px = int(s.substr(5))
		elif s.begins_with("--yaw="):
			_yaw = float(s.substr(6))
		elif s.begins_with("--rim="):
			_rim = float(s.substr(6))
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/live_card_%s.cfg" % a[1]
	DirAccess.remove_absolute(GameSettings.settings_path)
	ShotStage.skip_menus(StringName(a[1]), StringName(a[2]))
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var stages: Array[StageTheme] = []
	stages.assign(main.get("stages"))
	stages.append(load("res://data/stages/%s.tres" % a[1]) as StageTheme)
	main.set("stages", stages)
	root.add_child(main)
	for i in 10:
		await process_frame
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	spawner.active = false
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(999.0)
	await _wait(2.0)
	var base := player.global_position
	player.global_position += Vector2(0, 4000)  # 적이 영웅 쪽(화면 아래) = 정면을 보고 서 있게
	for id: String in a[3].split("+", false):
		var path := "res://data/enemies/%s.tres" % id
		if not ResourceLoader.exists(path):
			print("[card] ", id, " 없음")
			continue
		var d := (load(path) as EnemyData).duplicate() as EnemyData
		d.move_speed = 0.0
		var e := spawner.spawn_at(d, base + Vector2(0, -600))
		await _wait(2.0)
		await _shoot(e, "%s/%s.png" % [out, id], id)
		e.queue_free()
		await _wait(0.3)
	print("CARD DONE")
	quit()


func _shoot(e: Enemy, png: String, id: String) -> void:
	var rig := EnemySprite3D.rig_of(e)
	if rig == null:
		print("[card] ", id, " 3D 아님")
		return
	e.process_mode = Node.PROCESS_MODE_DISABLED  # 동작·방향 맞추기를 멈춘다 (리그는 따로 돈다)
	rig.process_mode = Node.PROCESS_MODE_ALWAYS
	rig.play_body("idle", true, 0.0, 0.0)
	rig.pivot.rotation.y = rig.target_yaw(Vector2(_yaw, 1.0).normalized())
	var l: Live3DHeroData = rig.data
	rig.viewport.size = Vector2i(_px, _px)  # 카메라 폭 그대로 = 같은 틀, 해상도만
	var host := SubViewport.new()
	host.size = Vector2i(_px, _px)
	host.transparent_bg = true
	host.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var spr := Sprite2D.new()
	spr.texture = rig.texture()
	spr.centered = false
	var m := (e.sprite.material as ShaderMaterial).duplicate() as ShaderMaterial
	m.set_shader_parameter("texel_scale", float(_px) / float(l.frame) * _rim)
	m.set_shader_parameter("halo_alpha", 0.0)  # 판의 흐린 빛무리는 카드에서 큰 얼룩이 된다: 먹선·붓 테두리만 남긴다
	spr.material = m
	host.add_child(spr)
	root.add_child(host)
	for i in 4:
		await RenderingServer.frame_post_draw
	var img := host.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	img.save_png(png)
	print("[card] ", id, " ", png, " frame=", l.frame, " rs=", l.render_scale)
	host.queue_free()


func _wait(sec: float) -> void:
	var t := 0.0
	while t < sec:
		await process_frame
		t += 1.0 / 60.0
