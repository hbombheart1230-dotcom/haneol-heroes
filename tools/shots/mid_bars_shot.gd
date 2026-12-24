extends SceneTree
## 중장 셋의 체력 보기 (사용자 12-24): 한산 셋째 물결의 중장 셋을 다친 채로 세우고 하나씩 차례로 친다. 앞뒤 커밋에서 같은 자리.
## godot --path . --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/mid_bars_shot.gd -- <출력 폴더>
## 출력: spread_0~2.png (벌려 섬, 친 차례), tight.png (뭉침), 줄 [mid-bars] 그리기 호출.


func _initialize() -> void:
	_run()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/mid_bars_%d.cfg" % OS.get_process_id()
	seed(3)
	var main: Node = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	GameSettings.enemy_hp_bars = true
	var p := main.get_node("Player") as Player
	p.grant_invulnerability(99999.0)
	(main.get_node("TouchController") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	if sp.waves:
		sp.waves.phase = WaveRunner.Phase.BOSS
	for n in main.find_children("*", "Node", true, false):
		if n is StageHazards or n is BattleEvent or n is AllyShow:
			n.process_mode = Node.PROCESS_MODE_DISABLED
	for i in 200:
		await process_frame
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	ShotStage.move_hero(main, ShotStage.brazier_spot(main) + Vector2(0, 160))
	var o := p.global_position
	var mids: Array[Enemy] = []
	for id in ["waegun_elite", "waegun_gunner_captain", "waegun_drummer"]:
		var e := sp.spawn_at(load("res://data/enemies/%s.tres" % id) as EnemyData, o + Vector2(0, -200))
		e.speed_mult = 0.0
		if e.attack:
			e.attack.hold(9999.0)
		mids.append(e)
	for i in 6:
		sp.spawn_at(load("res://data/enemies/waegun_soldier.tres") as EnemyData, o + Vector2(-220 + 90 * i, 170)).speed_mult = 0.0
	var aa := p.get_node("AutoAttack") as AutoAttack
	aa.set_physics_process(false)
	for i in 90:
		await process_frame
	for i in 3:
		mids[i].health.current = roundi(mids[i].health.max * [0.75, 0.45, 0.9][i])
	for shot in 4:
		var at: Array = [Vector2(-190, -170), Vector2(20, -260), Vector2(200, -120)] if shot < 3 else [Vector2(-60, -210), Vector2(30, -190), Vector2(80, -240)]
		aa.keep.commit(p, aa.stats(), mids[shot % 3])
		var draws := 0.0
		for f in 40:
			for i in 3:
				mids[i].global_position = o + at[i]
			await RenderingServer.frame_post_draw
			draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		root.get_texture().get_image().save_png("%s/%s.png" % [out, "spread_%d" % shot if shot < 3 else "tight"])
		print("[mid-bars] %d draws %.1f" % [shot, draws / 40.0])
	quit()
