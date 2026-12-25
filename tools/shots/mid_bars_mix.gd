extends SceneTree
## 중장 막대 = 졸병과 같은 크기·같은 규칙 (사용자 12-25): 세 칸 ① 아직 안 맞은 중장 셋 ② 하나만 맞음 ③ 셋 다 맞고 졸병·정예와 섞임.
## godot --path . --resolution 540x1200 --fixed-fps 60 -s res://tools/shots/mid_bars_mix.gd -- <출력 앞이름> <h|m>
## 출력: <앞이름>_1.png ~ _3.png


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
	var crowd: Array[Enemy] = []
	for i in 7:
		crowd.append(sp.spawn_at(load("res://data/enemies/waegun_soldier.tres") as EnemyData, o + Vector2(-240 + 80 * i, 150 + 30 * (i % 3))))
	var elite := sp.spawn_at(load("res://data/enemies/waegun_captain.tres") as EnemyData, o + Vector2(-120, 40))
	var aa := p.get_node("AutoAttack") as AutoAttack
	aa.set_physics_process(false)
	for e in crowd + [elite]:
		e.speed_mult = 0.0
	for i in 90:
		await process_frame
	var at: Array = [Vector2(-170, -200), Vector2(20, -270), Vector2(190, -150)]
	for phase in 3:
		if phase == 1:
			mids[1].health.current = roundi(mids[1].health.max * 0.55)
		elif phase == 2:
			mids[0].health.current = roundi(mids[0].health.max * 0.75)
			mids[2].health.current = roundi(mids[2].health.max * 0.4)
			for k in crowd.size():
				if k % 2 == 0:
					crowd[k].health.current = roundi(crowd[k].health.max * 0.6)
			elite.health.current = roundi(elite.health.max * 0.7)
		aa.keep.commit(p, aa.stats(), mids[1])
		for f in 40:
			for i in 3:
				mids[i].global_position = o + at[i]
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s_%d.png" % [out, phase + 1])
	quit()
