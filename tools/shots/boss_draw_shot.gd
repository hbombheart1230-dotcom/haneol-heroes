extends SceneTree
## 우두머리 뽑기 기술 캡처 (BossDraw): 그 무대 우두머리에게 기술 하나만 쥐여 주고 (처음 쓸 때 외침 포함) 예고 → 타격을 찍는다.
## godot --path . --resolution 720x1280 -s res://tools/shots/boss_draw_shot.gd -- <out 폴더> <묶음/기술 (data/enemies/draw/ 아래, 예: hansan/powder_jars)>

func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	var stages := {"hansan": &"hansan_1592", "manchuria": &"manchuria_395", "gyeongbok": &"gyeongbokgung_1433", "chochung": &"chochungdo"}
	var main: Node = await ShotStage.open(self, stages.get(a[1].get_slice("/", 0), &"hansan_1592"), &"yi_sun_sin")
	for i in 240:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	sp.waves.phase = WaveRunner.Phase.BOSS  # 물결은 멈추고 우두머리만
	sp.active = true
	var skill := load("res://data/enemies/draw/%s.tres" % a[1]) as EnemyAttackData
	var d := sp.boss_data.duplicate() as EnemyData
	d.attack = skill
	d.patterns = [skill]
	d.phases = []
	sp.boss_data = d
	var e := sp.spawn_boss()
	for cam in main.find_children("*", "Camera2D", true, false):
		(cam as Camera2D).zoom *= 0.75  # 둘레 표시·긴 띠가 한 화면에 들어오게 (캡처만)
	for i in 200:  # 이름 띠가 지나갈 때까지 붙잡아 둔다
		await process_frame
		e.attack.hold_left = 9.0
		e.global_position = Vector2(0, -150)
		player.global_position = Vector2(0, 150)
	e.attack.hold_left = 0.0
	var shot := 0
	for i in 150:
		await process_frame
		player.global_position = Vector2(0, 150)
		if i % 3 == 0:
			var img := root.get_texture().get_image()
			img.resize(360, 640, Image.INTERPOLATE_BILINEAR)
			img.save_png("%s/f_%04d_s%d.png" % [out, shot, int(e.attack.state)])
			shot += 1
	quit()
