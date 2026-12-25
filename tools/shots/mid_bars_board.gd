extends SceneTree
## 중장 막대 시안판 (사용자 12-25 "체력 게이지가 너무 커"): 중장 셋을 벌려 세우고(겨눈 하나) 뭉쳐 세워 시안마다 한 장씩.
## godot --path . --resolution 540x1200 --fixed-fps 60 -s res://tools/shots/mid_bars_board.gd -- <출력 앞이름> <h|m> now
## 지금 = 코드 그대로 (옛 커밋에서도 돎). 시안 가·나는 mid_bars_board_ab.gd. 출력: <앞이름>_<시안>_spread.png, _tight.png


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var myeong := a[1] == "m"
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	GameSettings.settings_path = OS.get_user_data_dir() + "/mid_bars_%d.cfg" % OS.get_process_id()
	seed(3)
	var main: Node = await ShotStage.open(self, &"myeongnyang_1597" if myeong else &"hansan_1592", &"yi_sun_sin")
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
	for id in (["myeong_inferno", "myeong_ronin", "myeong_shadow"] if myeong else ["waegun_elite", "waegun_gunner_captain", "waegun_drummer"]):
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
	var styles: Array = [-1] if a[2] == "now" else [0, 1]
	for st: int in styles:
		if st >= 0:
			pass  # 시안(가·나)은 mid_bars_board_ab.gd
		for shot in 2:  # 0 벌려 섬 (둘째를 겨눔) · 1 뭉침 (첫째를 겨눔)
			var at: Array = [Vector2(-190, -170), Vector2(20, -260), Vector2(200, -120)] if shot == 0 else [Vector2(-60, -210), Vector2(30, -190), Vector2(80, -240)]
			aa.keep.commit(p, aa.stats(), mids[1 if shot == 0 else 0])
			for f in 40:
				for i in 3:
					mids[i].global_position = o + at[i]
				await RenderingServer.frame_post_draw
			var tag := "now" if st < 0 else ("ga" if st == 0 else "na")
			root.get_texture().get_image().save_png("%s_%s_%s.png" % [out, tag, "spread" if shot == 0 else "tight"])
	quit()
