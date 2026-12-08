extends SceneTree
## 실제 전장에 같은 적을 여럿 세우고 각자 정해 준 동작 칸에 멈춰 한 장 (12-08 늑대 넘어짐·날아감·죽음 전후).
## godot --path . --resolution 720x1280 -s res://tools/shots/pose_freeze_shot.gd -- <무대 id> <출력 png> <적 id> <동작:칸+동작:칸…>
## 시트에 그 동작이 없으면 이름표에 '없음'을 달고 지금 게임이 대신 보이는 그림(맞음·대기)으로 둔다.
## 결과 줄: POSES <무대> <적> draws <n>

const LABEL := {"run": "달리기", "attack": "달려들기", "down": "넘어짐", "fly": "날아감", "death": "죽음", "hit": "맞음", "idle": "대기"}


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	ShotStage.skip_menus(StringName(a[0]), &"sejong")
	GameSettings.save_settings(GameSettings.settings_path)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	spawner.set_physics_process(false)
	for c in spawner.get_children():
		if c is Enemy:
			c.queue_free()
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(99999.0)
	player.set_physics_process(false)  # 영웅이 세워 둔 적을 치지 않게
	player.set_process(false)
	var d := load("res://data/enemies/%s.tres" % a[2]) as EnemyData
	var picks: PackedStringArray = a[3].split("+")
	for i in picks.size():
		var p := picks[i].split(":")
		var anim := p[0]
		var frame := int(p[1]) if p.size() > 1 else 0
		var col := i % 2
		var row := i / 2
		var e := spawner.spawn_at(d, player.global_position + Vector2(-170 + col * 340, -330 + row * 380))
		if e == null:
			continue
		e.set_physics_process(false)
		e.set_process(false)
		if e.health:  # 영웅 자동 공격에 쓰러지지 않게 (찍는 동안 그대로)
			e.health.damageable = false
		var has := d.sprite_sheet.has_anim(anim)
		var show := anim if has else ("hit" if d.sprite_sheet.has_anim("hit") else "idle")
		await process_frame
		if e.sprite:
			e.sprite.animation = StringName("%s_1" % show)
			e.sprite.frame = mini(frame, d.sprite_sheet.frame_count(show) - 1)
			e.sprite.pause()
		var lb := Label.new()
		lb.text = LABEL.get(anim, anim) + ("" if has else " (없음)")
		lb.add_theme_font_size_override("font_size", 24)
		lb.add_theme_color_override("font_color", Color(1, 1, 1))
		lb.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		lb.add_theme_constant_override("outline_size", 6)
		lb.position = Vector2(-60, 24)
		e.add_child(lb)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 5000:  # 전장 이름·물결 띠가 걷힐 때까지
		await process_frame
	await RenderingServer.frame_post_draw
	print("POSES %s %s draws %d" % [a[0], a[2], int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
	root.get_texture().get_image().save_png(a[1])
	quit()
