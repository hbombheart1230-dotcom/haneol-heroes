extends SceneTree
## 칼자국 터짐 영상 (사용자 12-22 '구루시마에 맞을 때 칼날 큰 거'): 명량 판 + 순신, 구루시마에게 칼자국 규칙을 채워 터뜨리며 60fps 프레임.
## godot --fixed-fps 60 -s res://tools/shots/branch_cut_clip.gd -- <출력 폴더>   → <폴더>/clip/f_000.png …

const CUT := preload("res://data/upgrades/branch_rules/yi_sun_sin_cut.tres")
const BOSS := "res://data/enemies/myeongnyang_kurushima.tres"


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out := (a[0] if a.size() > 0 else "user://branch_clip") + "/clip"
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main := await ShotStage.open(self, &"myeongnyang_1597", &"yi_sun_sin")
	for i in 300:  # 첫 물결 글이 걷힐 때까지
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.active = false
	for n in get_nodes_in_group("enemies"):
		n.queue_free()
	var player := main.get_node("Player") as Player
	player.health.max = 99999
	player.health.current = 99999
	var en := (load("res://scenes/enemy.tscn") as PackedScene).instantiate() as Enemy
	en.data = load(BOSS)
	sp.add_child(en)
	await process_frame
	en.set_physics_process(false)
	en.health.max = 999999
	en.health.current = 999999
	en.global_position = player.global_position + Vector2(20, -170)
	var rule := (CUT as SynergyDef).effect as BranchRuleCut
	var fx := Feedback.instance.fx
	for w in 40:
		await process_frame
	var burst_at := -1
	for f in 150:
		if burst_at < 0 and f >= 20 and (f - 20) % 14 == 0:
			if rule.add(fx, en, 10) > 0:
				burst_at = f
				print("[bcc] burst at frame %d" % f)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/f_%03d.png" % [out, f])
		await process_frame
	print("[bcc] done burst_at %d radius %f mult %f" % [burst_at, en.body_radius, en.size_mult])
	quit()
