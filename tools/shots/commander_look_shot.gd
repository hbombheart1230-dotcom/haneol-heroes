extends SceneTree
## 정예·우두머리 모습 전후 (12-09 대장 모습: 키 맞춤 ×1.15 · 진영 발 불꽃 · 먹 우두머리 금빛 눈).
## 실제 main 장면(명량 무대)에 졸병 하나를 잣대로 세우고 그 옆에 정예를 한 줄로 세운 뒤, 적을 멈추고 찍는다.
## 전후 비교는 같은 도구를 예전 커밋의 작업 트리에서 한 번 더 돌린다.
## godot --path . --resolution 720x1280 -s res://tools/shots/commander_look_shot.gd -- <출력 폴더>
## 나오는 것: 줄마다 <줄 이름>.png, 그리기 수 [commander-shot] 줄.

const ROWS := {
	"waegun": ["waegun_soldier", "my_raid_warrior", "my_gun_leader", "ny_fire_warrior", "ny_twin_blade", "ny_drum_signal",
		"tsushima_elite_captain"],
	"north": ["jurchen_soldier", "fg_forest_brave", "fg_horn_driver", "fg_hunt_bowman", "gu_jurchen_horn", "gu_khitan_bow",
		"gu_khitan_shaman", "gu_yan_wall_archer", "yodong_elite_captain", "silla_elite_captain"],
	"ink_small": ["mk_mouse", "mk_ink_mantis", "mk_beetle_drummer", "gu_ink_rain_frog"],
	"ink_big": ["gu_painted_toad", "gu_ink_beast", "mk_beast", "mukpodo_squirrel"],
}
const STAGE := &"myeongnyang_1597"

var _out := ""


func _initialize() -> void:
	_run()


func _run() -> void:
	_out = OS.get_cmdline_user_args()[0]
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
	for row in ROWS:
		await _scene(row, ROWS[row])
	quit()


func _scene(row: String, ids: Array) -> void:
	ShotStage.skip_menus(STAGE)
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var stages: Array[StageTheme] = []
	stages.assign(main.get("stages"))
	stages.append(load("res://data/stages/%s.tres" % STAGE) as StageTheme)
	main.set("stages", stages)
	root.add_child(main)
	for i in 10:
		await process_frame
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	spawner.active = false
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(999.0)
	await _wait(4.5)
	player.process_mode = Node.PROCESS_MODE_DISABLED  # 영웅이 줄을 때리지 않게
	player.visible = false
	var enemies: Array[Enemy] = []
	var per_row := 2 if row == "ink_big" else (4 if ids.size() <= 8 else 5)
	var gap := 600.0 / per_row
	for i in ids.size():
		var d := load("res://data/enemies/%s.tres" % ids[i]) as EnemyData
		var col := i % per_row
		var line := i / per_row
		var at := player.global_position + Vector2((col - (per_row - 1) * 0.5) * gap, -300.0 + line * (420.0 if per_row == 2 else 330.0))
		var e := spawner.spawn_at(d, at)
		if e:
			enemies.append(e)
	await _wait(0.7)
	for e in enemies:
		if is_instance_valid(e):
			e.process_mode = Node.PROCESS_MODE_DISABLED  # 자세·자리 고정 (발 불꽃은 따로 그려져 계속 흔들린다)
	await _wait(0.3)
	print("[commander-shot] %s draws=%d prims=%d" % [row, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	root.get_texture().get_image().save_png("%s/%s.png" % [_out, row])
	main.queue_free()
	await _wait(0.5)


func _wait(sec: float) -> void:
	await create_timer(sec, true, false, true).timeout
