extends SceneTree
## 요동 어두움 조사 (12-15 사용자 "요동 1장 배경이 너무 어두워, 적들은 허옇고"): 전장 첫 구역을 실제 main 장면으로 띄워
## 빈 바닥 화면을 잰 뒤, 그 전장 1물결 적을 영웅 둘레에 세우고 적 몸·주변 바닥을 잰다. HUD는 숨긴다 (비네트는 그대로).
## args: <출력 폴더> <전장:영웅:판>+...   판 = base | noclar(enemy_clarity 끔) | nolook(바닥 StageLook 끔)
##        | nowash(구역 물들임 끔) | novig(비네트 끔) | 여러 개는 '.'로 (예: noclar.nolook)
## 결과 줄: FLOOR <태그> luma <평균> <중앙> v <중앙> s <중앙>
##          ENEMY <태그> <적> luma <중앙> v <중앙> <p90> s <중앙> white <%> local <주변 바닥 luma> dl <차이> ratio <대비비>

const RING := Vector2(230, 300)
const PER := 6
const DIFF := 45


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out := a[0]
	DirAccess.make_dir_recursive_absolute(out)
	for job in a[1].split("+"):
		var p := job.split(":")
		await _shot(StringName(p[0]), StringName(p[1]), p[2] if p.size() > 2 else "base", out)
	print("PROBE done")
	quit()


func _shot(st: StringName, hero: StringName, variant: String, out: String) -> void:
	var tag := "%s_%s" % [st, variant.replace(".", "_")]
	var theme := load("res://data/stages/%s.tres" % st) as StageTheme
	var keep := {"clar": theme.enemy_clarity, "look": theme.look, "vig": theme.vignette, "fv": theme.floor_value,
		"wash": theme.zones[0].wash if theme.zones.size() > 0 else Color(0, 0, 0, 0)}
	var vs := variant.split(".")
	if vs.has("noclar"):
		theme.enemy_clarity = null
	if vs.has("nolook"):
		theme.look = null
	if vs.has("novig"):
		theme.vignette = 0.0
	if vs.has("nowash") and theme.zones.size() > 0:
		theme.zones[0].wash = Color(0, 0, 0, 0)
	_tweak(theme, vs)
	EnemyLook._cache.clear()
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_%d.cfg" % OS.get_process_id()
	ShotStage.skip_menus(st, hero)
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
	while Time.get_ticks_msec() - t0 < 5000:
		await process_frame
	(main.get_node("HUD") as CanvasLayer).visible = false
	var arena := main.get_node_or_null("Arena") as Arena
	if vs.has("nomat") and arena and arena.map:  # 바닥 보정 재질만 떼기 (빛 웅덩이·영웅 빛은 그대로)
		arena.map.material = null
		arena.map.queue_redraw()
	for v in vs:  # imgN: 바닥 그림 밝기 N% (Image.adjust_bcs, 그림 파일을 바꿨다고 치고)
		if v.begins_with("img") and arena and arena.map and arena.map.texture:
			var im := arena.map.texture.get_image()
			if im.is_compressed():
				im.decompress()
			im.adjust_bcs(float(v.substr(3)) / 100.0, 1.0, 1.0)
			arena.map.texture = ImageTexture.create_from_image(im)
			arena.map.queue_redraw()
	if arena and arena.map:
		var mm := arena.map.material as ShaderMaterial
		print("MAP %s mat %s mod %s self %s" % [tag, [mm.get_shader_parameter("value_mult"), mm.get_shader_parameter("contrast"),
			mm.get_shader_parameter("tint_mix")] if mm else "none", arena.map.modulate, arena.map.self_modulate])
	_clear(spawner)
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	var bg := root.get_texture().get_image()
	bg.save_png("%s/%s_floor.png" % [out, tag])
	_floor(tag, bg)
	var ids := _wave1(theme)
	var batch: Array[Enemy] = []
	for i in mini(PER, ids.size()):
		var d := load(ids[i]) as EnemyData
		if d == null or d.sprite_sheet == null:
			continue
		var ang := -PI / 2 + TAU * i / mini(PER, ids.size())
		var e := spawner.spawn_at(d, player.global_position + Vector2(cos(ang) * RING.x, sin(ang) * RING.y))
		if e:
			e.set_physics_process(false)
			batch.append(e)
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png("%s/%s_enemies.png" % [out, tag])
	for e in batch:
		if is_instance_valid(e):
			_enemy(tag, e, img, bg)
	main.queue_free()
	for i in 10:
		await process_frame
	theme.enemy_clarity = keep["clar"]
	theme.look = keep["look"]
	theme.vignette = keep["vig"]
	theme.floor_value = keep["fv"]
	if theme.zones.size() > 0:
		theme.zones[0].wash = keep["wash"]


## 숫자 판 (100분율): lvN value_mult · lcN contrast · lpN pivot · ltN tint_mix · poolN pools_per_mpx
## · vigN vignette · liftN enemy_clarity.lift_add · washN 구역 물들임 알파.
func _tweak(theme: StageTheme, vs: PackedStringArray) -> void:
	var lk: StageLook = theme.look.duplicate() if theme.look else null
	var cl: EnemyClarity = theme.enemy_clarity.duplicate() if theme.enemy_clarity else null
	for v in vs:
		var m := RegEx.create_from_string("^(lv|lc|lp|lt|ls|fv|pool|vig|lift|wash)(\\d+)$").search(v)
		if m == null:
			continue
		var f := float(m.get_string(2)) / 100.0
		match m.get_string(1):
			"lv": lk.value_mult = f
			"lc": lk.contrast = f
			"lp": lk.pivot = f
			"lt": lk.tint_mix = f
			"ls": lk.saturation = f
			"fv": theme.floor_value = f
			"pool": lk.pools_per_mpx = f
			"vig": theme.vignette = f
			"lift": cl.lift_add = f
			"wash": theme.zones[0].wash.a = f
	if lk:
		theme.look = lk
	if cl and theme.enemy_clarity:
		theme.enemy_clarity = cl


## 1물결 적 종류 (없으면 spawn_table).
func _wave1(theme: StageTheme) -> PackedStringArray:
	var r := PackedStringArray()
	var src: Array = []
	if theme.waves and theme.waves.waves.size() > 0:
		src = theme.waves.waves[0].enemies
	else:
		src = theme.spawn_table
	for d: EnemyData in src:
		if d and not r.has(d.resource_path):
			r.append(d.resource_path)
	return r


func _clear(spawner: EnemySpawner) -> void:
	for c in spawner.get_children():
		if c is Enemy:
			c.queue_free()


static func _luma(c: Color) -> float:
	return c.r * 0.299 + c.g * 0.587 + c.b * 0.114


static func _med(a: PackedFloat32Array) -> float:
	if a.is_empty():
		return -1.0
	a.sort()
	return a[a.size() / 2]


## 바닥: 화면 가운데 (위 10%·아래 10% 빼고), 2화소 간격.
func _floor(tag: String, bg: Image) -> void:
	var ls := PackedFloat32Array()
	var vv := PackedFloat32Array()
	var ss := PackedFloat32Array()
	var sum := 0.0
	var h := bg.get_height()
	for y in range(int(h * 0.1), int(h * 0.9), 2):
		for x in range(0, bg.get_width(), 2):
			var p := bg.get_pixel(x, y)
			var l := _luma(p)
			ls.append(l)
			vv.append(p.v)
			ss.append(p.s)
			sum += l
	print("FLOOR %s luma %.3f %.3f v %.3f s %.3f" % [tag, sum / maxf(ls.size(), 1), _med(ls), _med(vv), _med(ss)])


func _enemy(tag: String, e: Enemy, img: Image, bg: Image) -> void:
	if e.sprite == null:
		return
	var tex := e.sprite.sprite_frames.get_frame_texture(e.sprite.animation, e.sprite.frame)
	var k := root.get_final_transform().get_scale().x  # 330x587 창 = 720x1280 바탕을 줄여 그림
	var half := (tex.get_size() * e.sprite.global_scale) * 0.5 * k if tex else Vector2(80, 120) * k
	var c := root.get_final_transform() * (root.get_canvas_transform() * e.sprite.global_position)
	var full := Rect2i(Vector2i.ZERO, img.get_size())
	var r := Rect2i(Vector2i(c - half), Vector2i(half * 2.0)).intersection(full)
	var ls := PackedFloat32Array()
	var vv := PackedFloat32Array()
	var ss := PackedFloat32Array()
	var white := 0
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var p := img.get_pixel(x, y)
			var q := bg.get_pixel(x, y)
			if (absf(p.r - q.r) + absf(p.g - q.g) + absf(p.b - q.b)) * 255.0 > DIFF:
				ls.append(_luma(p))
				vv.append(p.v)
				ss.append(p.s)
				if _luma(p) > 0.75 and p.s < 0.2:
					white += 1
	var ring := PackedFloat32Array()  # 적 둘레 바닥 (빈 화면에서, 칸 바깥 24px 띠)
	var g := r.grow(24).intersection(full)
	for y in range(g.position.y, g.end.y, 2):
		for x in range(g.position.x, g.end.x, 2):
			if not r.has_point(Vector2i(x, y)):
				ring.append(_luma(bg.get_pixel(x, y)))
	if ls.is_empty():
		print("ENEMY %s %s empty" % [tag, e.data.resource_path.get_file().get_basename()])
		return
	var le := _med(ls)
	var lf := _med(ring)
	vv.sort()
	print("ENEMY %s %s luma %.3f v %.3f %.3f s %.3f white %.1f local %.3f dl %.3f ratio %.2f px %d" % [tag,
		e.data.resource_path.get_file().get_basename(), le, vv[vv.size() / 2], vv[int(vv.size() * 0.9)], _med(ss),
		100.0 * white / ls.size(), lf, le - lf, (maxf(le, lf) + 0.05) / (minf(le, lf) + 0.05), ls.size()])
