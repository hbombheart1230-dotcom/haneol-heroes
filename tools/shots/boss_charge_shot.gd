extends SceneTree
## 우두머리 돌진 전·후 캡처 (boss_identity_options.md §2): 그 무대 우두머리에게 돌진 하나를 시키고 3초 찍는다.
## 영웅은 옆으로 비켜 서서 (무적) 꺾임·미끄러짐이 보이게. 만주는 이어 달리는 돌진(follow_up)이 있는 것을 고른다.
## godot --path . --resolution 720x1280 -s res://tools/shots/boss_charge_shot.gd -- <out 폴더> <무대 id> <영웅 id>


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(3)
	var main: Node = await ShotStage.open(self, StringName(a[1]), StringName(a[2]))
	for i in 200:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	var home := Vector2(-120, -300)
	var hero := Vector2(140, 200)
	for i in 220:
		await process_frame
		if is_instance_valid(e):
			e.global_position = home
			if e.attack:
				e.attack.hold_left = 9.0
		player.global_position = hero
	var pick: EnemyAttackData = null
	for p: EnemyAttackData in e.attack.patterns:  # 이어 달리는 돌진 먼저, 없으면 긴 돌진
		if p.kind == EnemyAttackData.Kind.CHARGE and p.follow_up and p.follow_up.kind == EnemyAttackData.Kind.CHARGE:
			pick = p
	if pick == null:
		for p: EnemyAttackData in e.attack.patterns:
			if p.kind == EnemyAttackData.Kind.CHARGE and (pick == null or p.length > pick.length):
				pick = p
	e.attack.hold_left = 0.0
	e.attack.data = pick
	e.attack.state = EnemyAttack.State.READY
	e.attack.begin_windup(e.global_position, player)
	EnemyActions.on_windup(e)  # 게임처럼 예고 시작 처리 (솟기·뛰기 숨김, 함께 터질 표시)
	var shots: Array[Image] = []
	var lines := PackedStringArray()
	var t0 := Time.get_ticks_msec()
	var moved := false
	while Time.get_ticks_msec() - t0 < 3200:
		await RenderingServer.frame_post_draw
		if not moved and Time.get_ticks_msec() - t0 > 900:
			moved = true
			hero = Vector2(260, 60)  # 첫 돌진 뒤 영웅이 옆으로 비킴 → 이어 달림이 꺾는지
		player.global_position = hero
		if is_instance_valid(e) and e.attack.state == EnemyAttack.State.READY and not e.attack.is_chaining():
			e.attack.hold_left = 9.0  # 한 번(이어치기 포함)만
		var img := root.get_texture().get_image()
		img.resize(360, 640, Image.INTERPOLATE_BILINEAR)
		shots.append(img)
		lines.append(str(Time.get_ticks_msec() - t0))
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var fl := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines))
	fl.close()
	print("[charge-shot] %s %s frames %d" % [a[1], pick.resource_name if pick else "-", shots.size()])
	quit()
