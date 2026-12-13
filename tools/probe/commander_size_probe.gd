extends SceneTree
## 측정 전용 (measure/boss-size, 합치지 않음): 대장·중간 우두머리·정예·중장병·영웅의 그려진 키(px)를 잰다.
## 적마다 투명 SubViewport에 하나만 세우고 그림(스프라이트)만 보이게 한 뒤 알파 > 0.1 칸의 사각형을 잰다 (세계 px, 확대 1).
## 창 모드(GPU): godot --path . --resolution 720x1280 -s res://tools/probe/commander_size_probe.gd -- <out.json> <duel_scale 0|0.68|0.62>

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PlayerView3D := preload("res://scripts/player/player_view_3d.gd")
const Rig := preload("res://scripts/art/live3d/live3d_rig.gd")
const HEROES := ["yi_sun_sin", "gwanggaeto", "shin_saimdang", "sejong"]
const VP := 900


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var ds := float(args[1]) if args.size() > 1 else 0.0
	png_dir = args[2] if args.size() > 2 else ""
	var cs := CommanderSize.new()
	cs.duel_scale = ds
	cs.blade_kinds = [EnemyAttackData.Kind.CONE, EnemyAttackData.Kind.THRUST]
	CommanderSize._data = cs
	var rows: Array = []
	for f in DirAccess.get_files_at("res://data/enemies"):
		if not f.ends_with(".tres"):
			continue
		var d := load("res://data/enemies/" + f) as EnemyData
		if d == null or d.sprite_sheet == null:
			continue
		var mid := d.boss_feel != null and not d.is_boss
		if not (d.is_boss or d.is_elite or mid or d.super_armor):
			continue
		rows.append(await _measure_enemy(f.get_basename(), d, mid))
	for h in HEROES:
		rows.append(await _measure_hero(h))
	var fa := FileAccess.open(out, FileAccess.WRITE)
	fa.store_string(JSON.stringify(rows, "  "))
	fa.close()
	print("[size-probe] wrote ", rows.size(), " rows ", out)
	quit()


func _viewport() -> SubViewport:
	var v := SubViewport.new()
	v.size = Vector2i(VP, VP)
	v.transparent_bg = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var cam := Camera2D.new()
	cam.position = Vector2(0, -150)
	v.add_child(cam)
	return v


static var png_dir := ""
static var png_name := ""


func _bbox(v: SubViewport) -> Rect2i:
	var img := v.get_texture().get_image()
	if png_dir != "":
		img.save_png(png_dir.path_join(png_name + ".png"))
	var minx := VP
	var miny := VP
	var maxx := -1
	var maxy := -1
	for y in range(0, VP, 2):
		for x in range(0, VP, 2):
			if img.get_pixel(x, y).a > 0.1:
				minx = mini(minx, x)
				maxx = maxi(maxx, x)
				miny = mini(miny, y)
				maxy = maxi(maxy, y)
	if maxx < 0:
		return Rect2i()
	return Rect2i(minx, miny, maxx - minx + 2, maxy - miny + 2)


func _measure_enemy(id: String, d: EnemyData, mid: bool) -> Dictionary:
	var v := _viewport()
	var target := Node2D.new()
	target.position = Vector2(0, 600)
	v.add_child(target)
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = d
	v.add_child(e)
	e.set_physics_process(false)
	e.target = target
	for k in 3:
		await process_frame
	e.self_modulate.a = 0.0  # 몸 그리기(그림자·고리)는 빼고 그림만
	for c in e.get_children():
		if c is CanvasItem and c != e.sprite:
			(c as CanvasItem).visible = false
	if e.attack:
		e.attack.aim_dir = Vector2.DOWN
	e.velocity = Vector2.ZERO
	EnemySprite.update(e, false)
	for k in 8:
		EnemySprite.update(e, false)
		await process_frame
	await RenderingServer.frame_post_draw
	png_name = id
	var r := _bbox(v)
	var live := EnemySprite3D.live_data(d)
	var row := {
		"id": id, "name": d.display_name, "boss": d.is_boss, "elite": d.is_elite, "mid": mid, "heavy": d.super_armor,
		"sprite_scale": d.sprite_scale, "duel_scale": d.duel_scale, "size_mult": e.size_mult,
		"body_radius": d.body_radius, "hit_r": d.body_radius * e.size_mult,
		"h": r.size.y, "w": r.size.x, "top": r.position.y - 600, "left": r.position.x - 450, "live3d": live != null,
		"ortho": live.ortho_size if live else 0.0, "render_scale": live.render_scale if live else 0.0,
		"sprite_node_scale": e.sprite.scale.x if e.sprite else 0.0,
	}
	print("[size-probe] ", JSON.stringify(row))
	v.queue_free()
	await process_frame
	return row


func _measure_hero(id: String) -> Dictionary:
	var hero: HeroData = load("res://data/heroes/%s.tres" % id)
	var v := _viewport()
	var path := PlayerView3D.data_path(StringName(id))
	var live := ResourceLoader.exists(path)
	if live:
		var l: Live3DHeroData = load(path)
		var r: Node = Rig.new()
		v.add_child(r)
		r.setup(l, PlayerView3D.durations(hero.sprite_sheet))
		r.play_body("idle", true, 0.0, 0.0)
		var s := Sprite2D.new()
		s.texture = r.texture()
		s.scale = Vector2.ONE * hero.sprite_scale
		s.position = hero.sprite_offset
		v.add_child(s)
	else:
		var b := AnimatedSprite2D.new()
		b.sprite_frames = hero.sprite_sheet.build_sprite_frames()
		b.animation = &"idle_2"
		b.scale = Vector2.ONE * hero.sprite_scale
		b.position = hero.sprite_offset
		v.add_child(b)
	for k in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	png_name = id
	var bb := _bbox(v)
	var row := {"id": id, "name": id, "hero": true, "sprite_scale": hero.sprite_scale, "h": bb.size.y, "w": bb.size.x, "top": bb.position.y - 600, "left": bb.position.x - 450,
		"live3d": live, "hit_r": 0.0}
	print("[size-probe] ", JSON.stringify(row))
	v.queue_free()
	await process_frame
	return row
