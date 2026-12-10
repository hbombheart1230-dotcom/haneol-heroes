extends SceneTree
## 따라붙는 내닫기 캡처 (BossChaseDash): 영웅을 멀리(공격 거리 밖) 세워 두고 우두머리(또는 중간 우두머리)의 좁은 예고 → 내닫기를 찍는다.
## godot --path . --resolution 720x1280 -s res://tools/shots/boss_chase_shot.gd -- <out 폴더> [무대 id] [boss|중간 우두머리 적 id] [간격]

func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	var main: Node = await ShotStage.open(self, StringName(a[1] if a.size() > 1 else "hansan_1592"), &"yi_sun_sin")
	var mid := a.size() > 2 and a[2] != "boss"
	var gap := float(a[3]) if a.size() > 3 else (560.0 if mid else 780.0)
	for i in 240:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	sp.waves.phase = WaveRunner.Phase.BOSS  # 물결은 멈추고 한 놈만
	sp.active = true
	player.global_position = Vector2(0, gap * 0.5)
	var e: Enemy
	if mid:
		e = sp.spawn_elite(Vector2(0, -gap * 0.5), load("res://data/enemies/%s.tres" % a[2]) as EnemyData)
	else:
		e = sp.spawn_boss()
		e.global_position = Vector2(0, -gap * 0.5)
	for cam in main.find_children("*", "Camera2D", true, false):
		(cam as Camera2D).zoom *= 0.6  # 공격 거리 밖 간격이 한 화면에 들어오게 (캡처만)
	for i in 200:  # 이름 띠가 지나갈 때까지 붙잡아 둔다
		await process_frame
		if e.attack:
			e.attack.hold_left = 9.0
		e.global_position = Vector2(0, -gap * 0.5)
		player.global_position = Vector2(0, gap * 0.5)
	if e.attack:
		e.attack.hold_left = 0.0
	var shot := 0
	for i in 240:
		await process_frame
		player.global_position = Vector2(0, gap * 0.5)  # 영웅은 제자리 (멀리 선 장면)
		if i % 2 == 0:
			var c: Node = e.get_meta(BossChaseDash.META) if is_instance_valid(e) and e.has_meta(BossChaseDash.META) else null
			var st: int = (c as BossChaseDash).state if c else -1
			var img := root.get_texture().get_image()
			img.resize(360, 640, Image.INTERPOLATE_BILINEAR)
			img.save_png("%s/f_%04d_s%d.png" % [out, shot, st])
			shot += 1
	quit()
