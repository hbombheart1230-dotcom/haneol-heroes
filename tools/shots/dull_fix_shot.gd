extends SceneTree
## 칙칙함 고치기 전후 (12-09 Codex 검토): 고친 적을 제 전장 바닥에 세우고, 같은 바닥에 1장 기준 적 줄을 함께 세워 찍는다.
## 전후 비교는 같은 도구를 예전 파일(git checkout)로 한 번 더 돌린다. 영웅은 숨기고 적은 멈춘다.
## godot --path . --resolution 720x1280 -s res://tools/shots/dull_fix_shot.gd -- <출력 폴더> [줄 이름...]
## 나오는 것: 줄마다 <줄>.png, 그리기 수 [dull-shot] 줄. 윗줄 = 고친 적, 아랫줄 = 1장 기준.

const ROWS := {
	"tsushima": {"stage": &"tsushima_1419", "hero": &"sejong", "fix": ["tsushima_wako_a", "tsushima_ronin"],
		"ref": ["jurchen_soldier", "jurchen_archer"]},
	"myeong": {"stage": &"myeongnyang_1597", "fix": ["myeong_skull_ninja", "my_gun_leader"],
		"ref": ["waegun_soldier", "waegun_elite"]},
	"yodong": {"stage": &"yodong_402", "hero": &"gwanggaeto", "fix": ["yodong_archer", "yodong_horn"],
		"ref": ["chaser", "archer"]},
	# 1장은 고치지 않는다 (사용자 12-09 '한산 애들은 좋은 것 같은데'): 제 전장에서 전후가 같아야 한다
	"hansan": {"stage": &"hansan_1592", "fix": ["waegun_gunner_captain", "waegun_drummer"],
		"ref": ["waegun_soldier", "waegun_elite"]},
	# 전체 펴기 (12-09): 나머지 전장도 1장 기준 줄과 함께
	"noryang": {"stage": &"noryang_1598", "fix": ["noryang_ashigaru", "noryang_ninja"], "ref": ["waegun_soldier", "waegun_elite"]},
	"four_garrisons": {"stage": &"four_garrisons_1443", "hero": &"sejong", "fix": ["fg_soldier", "fg_driver"],
		"ref": ["jurchen_soldier", "jurchen_archer"]},
	"silla": {"stage": &"silla_relief_400", "hero": &"gwanggaeto", "fix": ["silla_wae_soldier", "silla_wae_heavy"],
		"ref": ["chaser", "archer"]},
	"ojukheon": {"stage": &"chochungdo2_garden", "hero": &"shin_saimdang", "fix": ["cc2_mantis", "cc2_toad"],
		"ref": ["cc_mantis", "cc_beetle"]},
	"mukpodo": {"stage": &"mukpodo_garden", "hero": &"shin_saimdang", "fix": ["mk_mouse", "mk_frog"], "ref": ["cc_mouse", "cc_frog"]},
	# 등급 사다리 (12-09): 한 줄에 졸병·정예·중간 우두머리·우두머리 (왼쪽부터)
	"tiers": {"stage": &"myeongnyang_1597", "fix": ["myeong_ashigaru", "my_raid_warrior", "myeong_inferno", "myeongnyang_kurushima"],
		"ref": [], "xs": [-290.0, -170.0, -20.0, 200.0], "top": 160.0, "hold": 1.1},
	# 등급 사다리 전체 펴기 (12-09): 전장마다 네 등급 한 줄
	"tiers_noryang": {"stage": &"noryang_1598", "fix": ["noryang_ashigaru", "ny_twin_blade", "noryang_lantern", "noryang_shimazu"],
		"ref": [], "xs": [-190.0, 150.0, -170.0, 160.0], "ys": [-260.0, -260.0, 110.0, 110.0], "hold": 0.9},
	"tiers_tsushima": {"stage": &"tsushima_1419", "hero": &"sejong", "fix": ["tsushima_wako_a", "tsushima_elite_captain", "tsushima_ronin", "tsushima_pirate_chief"],
		"ref": [], "xs": [-190.0, 150.0, -170.0, 160.0], "ys": [-260.0, -260.0, 110.0, 110.0], "hold": 0.9},
	"tiers_four_garrisons": {"stage": &"four_garrisons_1443", "hero": &"sejong", "fix": ["fg_soldier", "fg_driver_elite", "fg_rider", "four_garrisons_chief"],
		"ref": [], "xs": [-190.0, 150.0, -170.0, 160.0], "ys": [-260.0, -260.0, 110.0, 110.0], "hold": 0.9},
	"tiers_yodong": {"stage": &"yodong_402", "hero": &"gwanggaeto", "fix": ["yodong_soldier", "yodong_elite_captain", "yodong_rider", "yodong_murongxi"],
		"ref": [], "xs": [-190.0, 150.0, -170.0, 160.0], "ys": [-260.0, -260.0, 110.0, 110.0], "hold": 0.9},
	"tiers_silla": {"stage": &"silla_relief_400", "hero": &"gwanggaeto", "fix": ["silla_wae_soldier", "silla_elite_captain", "silla_spear", "silla_relief_chief"],
		"ref": [], "xs": [-190.0, 150.0, -170.0, 160.0], "ys": [-260.0, -260.0, 110.0, 110.0], "hold": 0.9},
	"tiers_ojukheon": {"stage": &"chochungdo2_garden", "hero": &"shin_saimdang", "fix": ["cc2_mouse", "cc2_frog_elite", "cc2_mantis", "chochungdo2_mantis"],
		"ref": [], "xs": [-190.0, 150.0, -170.0, 160.0], "ys": [-260.0, -260.0, 110.0, 110.0], "hold": 0.9},
	"tiers_mukpodo": {"stage": &"mukpodo_garden", "hero": &"shin_saimdang", "fix": ["mk_mouse", "mk_squirrel_elite", "mk_frog", "mukpodo_squirrel"],
		"ref": [], "xs": [-190.0, 150.0, -170.0, 160.0], "ys": [-260.0, -260.0, 110.0, 110.0], "hold": 0.9},
}

var _out := ""


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0]
	var names: Array = args.slice(1) if args.size() > 1 else ROWS.keys()
	for row in names:
		await _scene(row, ROWS[row])
	quit()


func _scene(row: String, cfg: Dictionary) -> void:
	# 새 빈 설정 파일 (예전 촬영이 저장한 stage_id가 고른 전장을 덮지 않게)
	GameSettings.settings_path = OS.get_user_data_dir() + "/dull_probe_%s.cfg" % row
	DirAccess.remove_absolute(GameSettings.settings_path)
	ShotStage.skip_menus(cfg.stage, cfg.get("hero", &"yi_sun_sin"))
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var stages: Array[StageTheme] = []
	stages.assign(main.get("stages"))
	stages.append(load("res://data/stages/%s.tres" % cfg.stage) as StageTheme)
	main.set("stages", stages)
	root.add_child(main)
	for i in 10:
		await process_frame
	print("[dull-shot] stage=", main.call("run_stage_id"))
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	spawner.active = false
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(999.0)
	await _wait(4.5)
	player.process_mode = Node.PROCESS_MODE_DISABLED  # 영웅이 줄을 때리지 않게
	player.visible = false
	var enemies: Array[Enemy] = []
	for line in 2:
		var ids: Array = cfg.fix if line == 0 else cfg.ref
		for i in ids.size():
			var d := load("res://data/enemies/%s.tres" % ids[i]) as EnemyData
			var at := player.global_position + Vector2(float(cfg.xs[i]) if cfg.has("xs") and line == 0 else (i - (ids.size() - 1) * 0.5) * float(cfg.get("gap", 220.0)), float(cfg.get("top", -260.0)) + line * float(cfg.get("line", 300.0)))
			if cfg.has("ys") and line == 0:
				at.y = player.global_position.y + float(cfg.ys[i])  # 큰 등급은 아랫줄 (겹치지 않게)
			var e := spawner.spawn_at(d, at)
			if e:
				enemies.append(e)
	var cam := player.get_viewport().get_camera_2d()
	var keep := cam.global_position if cam else Vector2.ZERO
	player.global_position += Vector2(0, 2400)  # 멀리: 적은 걷기만 (공격 예고·나타남 번쩍임이 지난 뒤 찍는다)
	if cam:
		cam.set_physics_process(false)
		cam.set_process(false)
		cam.global_position = keep
	await _wait(float(cfg.get("hold", 1.6)))
	for e in enemies:
		if is_instance_valid(e):
			e.process_mode = Node.PROCESS_MODE_DISABLED  # 자세·자리 고정
	await _wait(0.3)
	print("[dull-shot] %s draws=%d" % [row, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	root.get_texture().get_image().save_png("%s/%s.png" % [_out, row])
	main.queue_free()
	await _wait(0.5)


func _wait(sec: float) -> void:
	await create_timer(sec, true, false, true).timeout
