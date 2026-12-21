extends SceneTree
## 칼자국 터짐 보기 (12-20 사용자 '회색 X … 때리면 적 몸통에 크게'): 실제 한산 판 + 순신, 칼자국 규칙(yi_rule_cut)으로
## 앞 적 하나에 칼자국을 채워 터뜨린 뒤 프레임마다 <폴더>/b_##.png (터지기 직전 1장 + 0.7초). 줄: [bc] 터짐 시각·적 화면 자리.
## godot --path . --resolution 330x587 -s res://tools/shots/branch_cut_burst_shot.gd -- <출력 폴더>

const CUT := preload("res://data/upgrades/branch_rules/yi_sun_sin_cut.tres")


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out := a[0] if a.size() > 0 else "user://branch_cut"
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main := await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	for i in 300:  # 첫 물결 글이 걷힐 때까지
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.active = false
	var player := main.get_node("Player") as Player
	player.health.max = 99999
	player.health.current = 99999
	var en: Enemy = null
	for n in get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e and e.health.is_alive():
			if en == null:
				en = e
			else:
				e.queue_free()  # 한 적만 (터짐만 보이게)
	if en == null:  # 첫 물결 전이면 병사 하나를 판에 세운다 (전장 그대로)
		en = (load("res://scenes/enemy.tscn") as PackedScene).instantiate() as Enemy
		en.data = load("res://data/enemies/waegun_soldier.tres")
		main.add_child(en)
		await process_frame
	en.set_physics_process(false)
	en.health.max = 99999
	en.health.current = 99999
	en.global_position = player.global_position + Vector2(40, -150)
	var rule := (CUT as SynergyDef).effect as BranchRuleCut
	var fx := Feedback.instance.fx
	for w in 20:
		await process_frame
	var got := 0
	var f := 0
	for i in rule.need_of(en) + 2:
		if i == rule.need_of(en) - 1:
			root.get_viewport().get_texture().get_image().save_png("%s/b_00.png" % out)  # 터지기 직전 (칼자국 줄 다 참 직전)
		got = rule.add(fx, en, 10)
		if got > 0:
			break
		for w in 6:
			await process_frame
	var sc := en.get_global_transform_with_canvas().origin
	print("[bc] burst %s at screen %s" % [got > 0, sc])
	for k in 42:
		f += 1
		root.get_viewport().get_texture().get_image().save_png("%s/b_%02d.png" % [out, f])
		var l := BranchCutLayer.instance
		if k % 6 == 0:
			print("[bc] f %d layer %s live %d vis %s en %s" % [f, l != null, l.live_count() if l else -1, l.is_visible_in_tree() if l else false, en.global_position])
		await process_frame
	print("[bc] done %d" % f)
	quit()
