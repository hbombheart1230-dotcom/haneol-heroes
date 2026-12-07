extends SceneTree
## 적이 흐리다 (사용자 12-08 "영웅들에 비해 적들이 흐리멍텅하고 개성이 없다") 재기: 실제 판 바닥 위에 영웅 + 그 전장의
## 졸병 셋·정예·중간 우두머리 둘·마무리 대장을 늘어놓고 두 장 찍는다 — A(다 보임), B(몸 그림만 숨김, 그림자·바닥 그대로).
## A−B가 몸 가리개, B가 그 밑 바닥. 수치는 tools/shots/enemy_read.py가 낸다. variant로 방안 미리보기(enemy_read_variants.gd).
## godot --path . --resolution 720x1280 -s res://tools/shots/enemy_read.gd -- <out 폴더> <stage> [variant] [dark]

const HERO := {&"hansan_1592": &"yi_sun_sin", &"manchuria_395": &"gwanggaeto", &"gyeongbokgung_1433": &"sejong",
	&"chochungdo": &"shin_saimdang"}
## 영웅 둘레 자리 (세계 px): 위 줄 졸병 셋, 아래 줄 정예·중간 둘, 맨 아래 대장.
const SLOTS := [Vector2(-230, -300), Vector2(0, -330), Vector2(230, -300), Vector2(-200, 160), Vector2(200, 160),
	Vector2(-200, 440), Vector2(200, 440)]

var main: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var stage := StringName(args[1]) if args.size() > 1 else &"hansan_1592"
	var variant := args[2] if args.size() > 2 else "base"
	var dark := args.size() > 3 and args[3] == "dark"
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	main = await ShotStage.open(self, stage, HERO.get(stage, &"yi_sun_sin"))
	await _wait(5.0)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.active = false
	for n in get_nodes_in_group(Enemy.GROUP):
		(n as Node).queue_free()
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	var aa := player.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED
	# 화톳불 바로 아래(영웅이 불에 가리지 않게)
	var spot := ShotStage.dark_spot(main) if dark else ShotStage.brazier_spot(main) + Vector2(0, 120)
	ShotStage.move_hero(main, spot)
	await _wait(0.4)
	var st: StageTheme = main.run_config.stage
	var roster := _roster(st)
	var actors: Array = []
	for i in mini(roster.size(), SLOTS.size()):
		var d: EnemyData = roster[i][1]
		if variant != "base":
			d = EnemyReadVariants.apply(variant, d)
		var e := sp.spawn_at(d, spot + SLOTS[i])
		e.target = null
		actors.append([roster[i][0], e])
	for i in 30:
		player.global_position = spot
		await process_frame
	var ambush := {}
	for a in actors:
		var e: Enemy = a[1]
		e.process_mode = Node.PROCESS_MODE_DISABLED
		if e.modulate.a < 0.99 or (e.sprite and e.sprite.modulate.a < 0.99):  # 매복(ambush_alpha) 중: 드러난 모습으로 잰다
			ambush[e.data.id] = true
			e.modulate.a = 1.0
			if e.sprite:
				e.sprite.modulate.a = 1.0
	player.process_mode = Node.PROCESS_MODE_DISABLED
	await _wait(0.2)
	paused = true  # 불꽃·물결도 멈춤 (A·B 차이 = 몸만)
	var draws := 0
	for i in 10:
		await RenderingServer.frame_post_draw
		draws += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	root.get_texture().get_image().save_png(out.path_join("A.png"))
	var info := {"stage": String(stage), "variant": variant, "dark": dark, "draws": draws / 10.0, "actors": [],
		"ambush": ambush.keys().map(func(k: StringName) -> String: return String(k)),
		"vp_h": main.get_viewport().get_visible_rect().size.y}
	var xf := main.get_viewport().get_canvas_transform()
	info["actors"].append(_info("hero", player, _hero_sprites(player), xf))
	for a in actors:
		var e: Enemy = a[1]
		info["actors"].append(_info(a[0], e, [e.sprite] if e.sprite else [], xf))
	# 몸 하나씩 숨겨 B_i (다른 몸과 겹쳐도 그 몸만의 가리개)
	var groups: Array = [_hero_sprites(player)]
	for a in actors:
		groups.append([(a[1] as Enemy).sprite] if (a[1] as Enemy).sprite else [])
	for i in groups.size():
		for s in groups[i]:
			s.visible = false
		for k in 3:
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("B%d.png" % i))
		for s in groups[i]:
			s.visible = true
	var f := FileAccess.open(out.path_join("info.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(info, "  "))
	f.close()
	print("[enemy-read] %s %s draws %.1f" % [stage, variant, info["draws"]])
	quit()


## [(tier, EnemyData)]: 졸병 셋(spawn_table 앞에서부터) · 정예(3물결 elite_group 첫째) · 중간 둘 · 마무리 대장.
func _roster(st: StageTheme) -> Array:
	var out: Array = []
	var seen := {}
	for row in st.spawn_table:
		var d := _data_of(row)
		if d and not seen.has(d.id) and out.size() < 3:
			seen[d.id] = true
			out.append(["grunt", d])
	var mids: Array = []
	var captain: EnemyData = null
	for w in st.waves.waves:
		for d0 in w.elite_group:
			var d := d0 as EnemyData
			if d and not seen.has(d.id):
				seen[d.id] = true
				mids.append(d)
		for d0 in w.enemies:
			var d := _data_of(d0)
			if d and d.is_elite and d.boss_feel == null and captain == null:
				captain = d
	for i in mids.size():
		out.append(["elite" if i == 0 else "mid", mids[i]])
	if captain and not seen.has(captain.id):
		out.append(["captain", captain])
	return out


func _data_of(row: Variant) -> EnemyData:
	if row is EnemyData:
		return row
	if row is Resource and (row as Resource).get("data") is EnemyData:
		return (row as Resource).get("data")
	if row is Resource and (row as Resource).get("enemy") is EnemyData:
		return (row as Resource).get("enemy")
	if row is Array and not (row as Array).is_empty() and row[0] is EnemyData:
		return row[0]
	return null


func _hero_sprites(p: Player) -> Array:
	var v := p.get_node_or_null("PlayerView")
	return v.find_children("*", "AnimatedSprite2D", true, false) if v else []


func _info(tier: String, n: Node2D, sprites: Array, xf: Transform2D) -> Dictionary:
	var c := xf * n.global_position
	var r := Rect2(c, Vector2.ZERO)
	var sheet := {}
	for s0 in sprites:
		var s := s0 as AnimatedSprite2D
		var tex := s.sprite_frames.get_frame_texture(s.animation, s.frame) if s.sprite_frames else null
		if tex == null:
			continue
		var sz := tex.get_size() * s.global_scale.abs() * xf.get_scale()
		var sc := xf * s.global_position
		r = r.merge(Rect2(sc - sz * 0.5 + (s.offset * s.global_scale * xf.get_scale() if not s.centered else Vector2.ZERO), sz))
		sheet = {"tex_px": [tex.get_width(), tex.get_height()], "screen_scale": (s.global_scale.abs() * xf.get_scale()).x}
	var d: EnemyData = n.data if n is Enemy else null
	if d and d.sprite_sheet:
		var ss := d.sprite_sheet
		sheet["frame_size"] = ss.frame_size
		var counts := {}
		for k in ss.anim_names.size():
			counts[String(ss.anim_names[k])] = ss.frame_counts[k] if k < ss.frame_counts.size() else -1
		sheet["counts"] = counts
		sheet["live3d"] = n is Enemy and EnemySprite3D.rig_of(n) != null
	var alpha := n.modulate.a * (sprites[0] as CanvasItem).self_modulate.a * (sprites[0] as CanvasItem).modulate.a if not sprites.is_empty() else n.modulate.a
	var state := String(EnemyAttack.State.find_key((n as Enemy).attack.state)) if n is Enemy and (n as Enemy).attack else "-"
	return {"tier": tier, "alpha": alpha, "attack_state": state, "attack": String((n as Enemy).attack.data.id) if n is Enemy and (n as Enemy).attack and (n as Enemy).attack.data and "id" in (n as Enemy).attack.data else "-", "center": [c.x, c.y], "id": String(d.id) if d else String((n as Player).hero.id), "rect": [r.position.x, r.position.y,
		r.size.x, r.size.y], "sheet": sheet}


func _wait(s: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < s * 1000.0:
		await process_frame
