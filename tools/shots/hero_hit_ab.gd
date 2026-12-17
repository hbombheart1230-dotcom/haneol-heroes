extends SceneTree
## 영웅 맞음 보임 시안 전·후 (12-17): 실제 전장 장면에 적이 몰린 뒤 영웅을 한 번 맞히고(가짜 피해, 무적 아님) 실제 프레임을 줄줄이 찍는다.
## HH_HERO_HIT=0(이전) / 1(새로) 환경변수는 이 도구에서만 HeroHitFlash.override_on으로 옮긴다. 그리기 호출 평균·최대도 출력.
## godot --path . --resolution 720x1280 -s res://tools/shots/hero_hit_ab.gd -- <무대 id> <영웅 id> <출력 폴더> [적 수=8] [찍을 칸=30]
## 결과 줄: HEROHIT mode <m> alive <n> draws_avg <x> draws_max <n>

func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[2]
	var want := int(a[3]) if a.size() > 3 else 8
	var frames := int(a[4]) if a.size() > 4 else 30
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	ShotStage.skip_menus(StringName(a[0]), StringName(a[1]))
	GameSettings.save_settings(GameSettings.settings_path)
	HeroHitFlash.override_on = int(OS.get_environment("HH_HERO_HIT")) if OS.has_environment("HH_HERO_HIT") else -1
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	var seal := main.get("seal_choice") as SealChoice
	player.grant_invulnerability(99999.0)  # 몰릴 때까지는 안 맞게
	var t0 := Time.get_ticks_msec()
	while (Time.get_ticks_msec() - t0) / 1000.0 < 150.0:
		await process_frame
		player.get_node("Health").set("current", 99999)
		if seal and seal.is_open():
			seal.pick(0)
			continue
		if _alive(spawner) >= want:
			break
	for i in 45:
		await process_frame
	player._skill_invuln = 0.0
	player._hurt_cd = 0.0
	DirAccess.make_dir_recursive_absolute(out)
	var dc: Array[int] = []
	var hit_at := 5
	for i in frames:
		HeroHitFlash.fake_ms = 100000 + i * 17
		if i == hit_at:
			player._take_hit(12, &"probe")
		await RenderingServer.frame_post_draw
		dc.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		root.get_texture().get_image().save_png(out.path_join("f_%03d.png" % i))
		var hp := player.get_global_transform_with_canvas().origin
		var pv := player.find_children("*", "AnimatedSprite2D", true, false)
		if pv.size() > 0:
			hp = (pv[0] as Node2D).get_global_transform_with_canvas().origin
		FileAccess.open(out.path_join("pos_%03d.txt" % i), FileAccess.WRITE).store_string("%d,%d" % [hp.x, hp.y])
		await process_frame
	var sum := 0
	for v in dc:
		sum += v
	print("HEROHIT mode %d alive %d draws_avg %.1f draws_max %d" % [HeroHitFlash.override_on, _alive(spawner), float(sum) / dc.size(), dc.max()])
	quit()


func _alive(spawner: EnemySpawner) -> int:
	var n := 0
	for c in spawner.get_children():
		if c is Enemy and not (c as Enemy).health.is_dead():
			n += 1
	return n
