extends SceneTree
## 명량 고정 거대형 뱃전 그림 확인 (GiantDeck, 12-08): 명량 무대에 구루시마를 세우고 세 장 — 뱃전 높음 · 뱃전 낮아짐(포격 뒤 3초) · 갈고리 예고.
## godot --path . --resolution 720x1280 -s res://tools/shots/giant_shot.gd -- <out 폴더>
## 결과: giant_high.png · giant_low.png · giant_hook.png

const BOSS := "res://data/enemies/myeongnyang_kurushima.tres"


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0] if a.size() > 0 else "user://giant_shot"
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, &"myeongnyang_1597", &"yi_sun_sin")
	for i in 240:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	sp.boss_data = load(BOSS) as EnemyData
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	e.attack.hold(9999.0)
	for i in 150:
		await process_frame
	player.set_physics_process(false)  # 영웅은 우두머리 아래 한 자리에 (카메라가 영웅을 따라감)
	for i in 30:
		player.global_position = e.global_position + Vector2(0, 360)
		await process_frame
	await _shot(out + "/giant_high.png")
	var g := FixedGiant.of(e)
	g.open(3.0)
	for i in 30:
		await process_frame
	await _shot(out + "/giant_low.png")
	for i in 200:
		player.global_position = e.global_position + Vector2(0, 360)
		await process_frame
	for p: EnemyAttackData in e.attack.patterns:
		if p.kind == EnemyAttackData.Kind.PULL:
			AttackSwap.to(e.attack, p)
	e.attack.hold_left = 0.0
	e.attack.state = EnemyAttack.State.READY
	e.attack.begin_windup(e.global_position, player)
	for i in 30:
		await process_frame
	await _shot(out + "/giant_hook.png")
	quit()


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("SHOT ", path)
