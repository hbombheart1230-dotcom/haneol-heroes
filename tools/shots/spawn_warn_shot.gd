extends SceneTree
## 적 출현 예고(SpawnWarning) 캡처: 영웅 둘레에 예고 넷을 길게 깔고 중간쯤 한 장 찍는다 (무대 바닥 위에 보이는지).
## godot --path . --resolution 720x1280 -s res://tools/shots/spawn_warn_shot.gd -- <out 파일.png> [무대 id] [old]

func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	var main: Node = await ShotStage.open(self, StringName(a[1] if a.size() > 1 else "hansan_1592"), &"yi_sun_sin")
	for i in 240:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	sp.active = false  # 물결은 멈춘다 (예고만)
	for en in sp.get_children():
		if en is Enemy:
			en.queue_free()
	var d := load("res://data/enemies/waegun_soldier.tres") as EnemyData  # 그림만 본다 (active가 꺼져 적은 안 나온다)
	for off in [Vector2(-180, -220), Vector2(180, -220), Vector2(-180, 220), Vector2(180, 220)]:
		sp.warn_spawn(d, player.global_position + off, false, 3.0)
	for i in 40:
		await process_frame
		if a.size() > 2 and a[2] == "old":  # 비교용: 고치기 전 값 (z -1 = 바닥 아래)
			for w in sp.get_children():
				if w is SpawnWarning:
					w.z_index = -1
	var img := root.get_texture().get_image()
	img.resize(360, 640, Image.INTERPOLATE_BILINEAR)
	img.save_png(out)
	quit()
