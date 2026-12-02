extends SceneTree
## 간판 기술 난이도판 캡처 (BossLevels): 한산 우두머리 갈고리(중력장)를 난이도 0·1·2로 한 번씩 던지게 하고 3초 찍는다.
## 영웅은 우두머리에게서 540px 떨어져 가만히 선다 (체력을 크게 줘 죽지 않게, 무적이면 끌리지 않으므로): 보통 갈고리(480)는 못 닿고
## 어려움(560)·지옥(640)은 닿아 300·380px 끌어온다.
## godot --path . --resolution 720x1280 -s res://tools/shots/boss_hook_level_shot.gd -- <out 폴더> <난이도 0|1|2>


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var level := int(a[1]) if a.size() > 1 else 0
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(3)
	var main: Node = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	for i in 200:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.health.max = 100000
	player.health.current = 100000
	sp.difficulty_mode = level
	sp.boss_data = BossLevels.apply(sp.boss_data, level)
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	var home := Vector2(0, -360)
	var hero := Vector2(0, 180)
	for i in 220:
		await process_frame
		if is_instance_valid(e):
			e.global_position = home
			if e.attack:
				e.attack.hold_left = 9.0
		player.global_position = hero
		player.health.current = 100000
	var pick: EnemyAttackData = null
	for p: EnemyAttackData in e.attack.patterns:
		if p.kind == EnemyAttackData.Kind.PULL and p.follow_up == null:
			pick = p
	if pick == null:
		for p: EnemyAttackData in e.attack.patterns:
			if p.kind == EnemyAttackData.Kind.PULL:
				pick = p
	e.attack.hold_left = 0.0
	e.attack.data = pick
	e.attack.state = EnemyAttack.State.READY
	e.attack.begin_windup(e.global_position, player)
	EnemyActions.on_windup(e)
	var shots: Array[Image] = []
	var lines := PackedStringArray()
	var t0 := Time.get_ticks_msec()
	var free_hero := false
	while Time.get_ticks_msec() - t0 < 3000:
		await RenderingServer.frame_post_draw
		if is_instance_valid(e):
			e.global_position = home
			if e.attack.state == EnemyAttack.State.READY:
				e.attack.hold_left = 9.0
				free_hero = true
		if not free_hero and e.attack.state == EnemyAttack.State.WINDUP:
			player.global_position = hero  # 예고 동안만 붙잡아 둠 (맞은 뒤 끌림은 그대로 보이게)
		player.health.current = 100000
		var img := root.get_texture().get_image()
		img.resize(360, 640, Image.INTERPOLATE_BILINEAR)
		shots.append(img)
		lines.append(str(Time.get_ticks_msec() - t0))
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var fl := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines))
	fl.close()
	print("[hook-level] level %d length %.0f width %.0f pull %.0f hero_end %s frames %d" % [level, pick.length, pick.width, pick.pull_distance, str(player.global_position), shots.size()])
	quit()
