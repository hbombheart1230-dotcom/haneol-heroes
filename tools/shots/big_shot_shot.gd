extends SceneTree
## 정예·우두머리 탄 크기 전·후 캡처 (EnemyData.shot_scale): 한 무대의 정예(또는 우두머리)를 영웅 앞에 세워 쏘게 하고
## 탄이 날아가는 장면을 PNG로. --before면 shot_scale을 1로 눌러 예전 모양.
## godot --path . --resolution 720x1280 -s res://tools/shots/big_shot_shot.gd -- <출력 폴더> <무대 id> <영웅 id> <적 .tres> [--before]

var main: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out := a[0]
	var before := a.has("--before")
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.stage_picked = true
	GameSettings.stage_id = StringName(a[1])
	GameSettings.hero_id = StringName(a[2])
	GameSettings.tutorial_done = true
	GameSettings.tutorial_enabled = false
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.story_enabled = false
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var d := (load(a[3]) as EnemyData).duplicate() as EnemyData
	if before:
		d.shot_scale = 1.0
	var e := sp.spawn_at(d, player.global_position + Vector2(0, -420), Callable(), true)
	var shot := 0
	var arrows: Array = []  # 화살은 생길 때 한 번 모은다 (매 프레임 전체 찾기 안 함)
	e.get_parent().child_entered_tree.connect(func(n: Node) -> void:
		if n is EnemyArrow:
			arrows.append(n))
	for f in 900:
		await process_frame
		if e and is_instance_valid(e):
			e.global_position = player.global_position + Vector2(0, -420)  # 거리 고정 (다가오지 않게)
		for i in range(arrows.size() - 1, -1, -1):  # 제자리에서 지운다 (배열을 바꾸면 람다가 옛 배열을 붙든다)
			if not is_instance_valid(arrows[i]):
				arrows.remove_at(i)
		if not arrows.is_empty() and f % 3 == 0 and shot < 3:
			root.get_texture().get_image().save_png("%s/shot_%d.png" % [out, shot])
			shot += 1
		if shot >= 3:
			break
	print("SHOTS ", shot)
	quit()
