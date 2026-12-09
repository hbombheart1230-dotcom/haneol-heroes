extends SceneTree
## 적 색 조사 (12-09 사용자 "1장 기준으로 칙칙한 애들 추려봐"): 전장마다 실제 게임 화면(그 전장 빛·물들임·정예 테두리 그대로)에
## 그 전장 적을 여섯씩 세우고 멈춘 뒤, 빈 전장 화면과 다른 화소(=적 몸)만 골라 밝기·채도를 잰다. 적마다 잘라낸 그림도 남긴다.
## 전장의 적 = data/stages/<전장>.tres + data/stages/guests/<전장>.tres 가 부르는 data/enemies/*.tres.
## godot --path . --resolution 720x1280 -s res://tools/shots/enemy_color_survey.gd -- <출력 폴더> [전장+전장…]
## 결과 줄: SURVEY <전장> <적> elite <0/1> boss <0/1> v <중앙> <p90> s <중앙> <p90> diff <평균 차이> px <화소 수>

const RING := Vector2(250, 330)
const PER := 6
const DIFF := 45  # 빈 화면과 RGB 차이 합이 이보다 크면 적 몸


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out := a[0]
	DirAccess.make_dir_recursive_absolute(out)
	var stages: PackedStringArray = a[1].split("+") if a.size() > 1 else _all_stages()
	for st in stages:
		await _stage(st, out)
	print("SURVEY done")
	quit()


func _all_stages() -> PackedStringArray:
	var r := PackedStringArray()
	for f in DirAccess.get_files_at("res://data/stages"):
		if f.ends_with(".tres") and not f.contains("clarity"):
			r.append(f.get_basename())
	return r


func _enemies_of(st: String) -> PackedStringArray:
	var ids := PackedStringArray()
	var re := RegEx.create_from_string("res://data/enemies/([a-z0-9_]+)\\.tres")
	for p in ["res://data/stages/%s.tres" % st, "res://data/stages/guests/%s.tres" % st]:
		if not FileAccess.file_exists(p):
			continue
		for m in re.search_all(FileAccess.get_file_as_string(p)):
			if not ids.has(m.get_string(1)):
				ids.append(m.get_string(1))
	return ids


func _stage(st: String, out: String) -> void:
	var ids := _enemies_of(st)
	if ids.is_empty():
		return
	GameSettings.settings_path = OS.get_user_data_dir() + "/survey_%d.cfg" % OS.get_process_id()
	ShotStage.skip_menus(StringName(st), &"sejong")
	GameSettings.save_settings(GameSettings.settings_path)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	spawner.set_physics_process(false)
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(99999.0)
	player.set_physics_process(false)
	player.set_process(false)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 5000:  # 전장 이름 띠가 걷힐 때까지
		await process_frame
	_clear(spawner)
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	var bg := root.get_texture().get_image()
	for k in range(0, ids.size(), PER):
		var batch: Array[Enemy] = []
		var names: Array[String] = []
		for i in mini(PER, ids.size() - k):
			var d := load("res://data/enemies/%s.tres" % ids[k + i]) as EnemyData
			if d == null or d.sprite_sheet == null:
				continue
			var ang := -PI / 2 + TAU * i / PER
			var e := spawner.spawn_at(d, player.global_position + Vector2(cos(ang) * RING.x, sin(ang) * RING.y))
			if e:
				e.set_physics_process(false)
				batch.append(e)
				names.append(ids[k + i])
		for i in 40:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		for i in batch.size():
			if is_instance_valid(batch[i]):
				_measure(st, names[i], batch[i], img, bg, out)
			else:
				print("SURVEY %s %s gone" % [st, names[i]])
		_clear(spawner)
		for i in 10:
			await process_frame
	main.queue_free()
	for i in 10:
		await process_frame


func _clear(spawner: EnemySpawner) -> void:
	for c in spawner.get_children():
		if c is Enemy:
			c.queue_free()


func _measure(st: String, id: String, e: Variant, img: Image, bg: Image, out: String) -> void:
	if not is_instance_valid(e) or e.sprite == null:
		return
	var tex := e.sprite.sprite_frames.get_frame_texture(e.sprite.animation, e.sprite.frame)
	var half := (tex.get_size() * e.sprite.global_scale) * 0.5 if tex else Vector2(80, 120)
	var c := root.get_canvas_transform() * e.sprite.global_position
	var r := Rect2i(Vector2i(c - half), Vector2i(half * 2.0)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	var vs := PackedFloat32Array()
	var ss := PackedFloat32Array()
	var diff := 0.0
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var p := img.get_pixel(x, y)
			var q := bg.get_pixel(x, y)
			var dd := (absf(p.r - q.r) + absf(p.g - q.g) + absf(p.b - q.b)) * 255.0
			if dd > DIFF:
				vs.append(p.v)
				ss.append(p.s)
				diff += dd
	if vs.is_empty():
		print("SURVEY %s %s empty" % [st, id])
		return
	vs.sort()
	ss.sort()
	var n := vs.size()
	print("SURVEY %s %s elite %d boss %d v %.3f %.3f s %.3f %.3f diff %.0f px %d" % [st, id, int(e.data.is_elite),
		int(e.data.is_boss), vs[n / 2], vs[int(n * 0.9)], ss[n / 2], ss[int(n * 0.9)], diff / n, n])
	img.get_region(r.grow(6).intersection(Rect2i(Vector2i.ZERO, img.get_size()))).save_png("%s/%s__%s.png" % [out, st, id])
