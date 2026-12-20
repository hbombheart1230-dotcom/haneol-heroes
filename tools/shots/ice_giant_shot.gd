extends SceneTree
## 모용희 얼음 거인 (12-20): 변신 전 → 변신(얼음 조각이 돋는 순간) → 변신 뒤 싸움. 거인 키 맞춤 확인 (12-20) 틀: 실제 main, 그 거인 전장 마지막 구역에 순신 + 거인 하나. 영웅은 무적, 평타로 싸우게 둔다.
## 폰 크기(330x587)에서 영웅과 칼질이 거인 몸에 묻히지 않나 보려고 0.5초마다 x1 화면을 남기고, 그 칸의 그리기 호출을 적는다.
## grow면 변신 거인(GiantForm)을 바로 다 큰 모습으로 (모용희 50% 변신 뒤).
## godot --path . --resolution 330x587 -s res://tools/shots/ice_giant_shot.gd -- <출력 폴더> <전장> <거인 id>
## 나오는 것: fight_<k>.png, [dc] 줄 (k draw prim), [dc_avg] 줄.

const HERO := &"yi_sun_sin"
const FRAMES := 8


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var stage := StringName(a[1])
	GameSettings.settings_path = OS.get_user_data_dir() + "/giant_fight_%s.cfg" % a[2]
	DirAccess.remove_absolute(GameSettings.settings_path)
	ShotStage.skip_menus(stage, HERO)
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var stages: Array[StageTheme] = []
	stages.assign(main.get("stages"))
	if HeroRoute.index_of(stages, stage) < 0:
		stages.append(load("res://data/stages/%s.tres" % stage) as StageTheme)
		main.set("stages", stages)
	root.add_child(main)
	for i in 10:
		await process_frame
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	spawner.active = false
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(999.0)
	var hop := main.find_children("*", "Node", false, false).filter(func(n: Node) -> bool: return n is ZoneHop).front() as ZoneHop
	hop.plan.current = hop.plan.zones.size() - 1
	hop._apply(hop.plan.zone(), true)
	player.global_position = hop.plan.zone().entry + Vector2(0, -500)
	(player.get_node("Camera2D") as Camera2D).reset_smoothing()
	await _wait(3.0)
	var base := player.global_position
	var e := spawner.spawn_at(load("res://data/enemies/%s.tres" % a[2]) as EnemyData, base + Vector2(0, -230))
	await _wait(1.0)
	var sum := 0.0
	var n := 0
	for k in 3:  # 변신 전
		await _wait(0.5)
		sum += await _shot(out, "before_%d" % k)
		n += 1
	GiantForm.start(e)
	physics_frame.connect(func() -> void: GiantForm.tick(e, 1.0 / Engine.physics_ticks_per_second) if is_instance_valid(e) else null)  # 바로 부른 우두머리엔 BossStaging이 없다
	var d := GiantForm.data_of(e)
	var grow_at := d.omen_delay + d.omen_time
	await _wait(grow_at + 0.05)
	for k in 5:  # 커지는 동안 (조각이 차례로 돋음)
		await _shot(out, "grow_%d" % k)
		print("[grow] %d progress=%.2f" % [k, GiantForm.progress(e)])
		await _wait(d.grow_time / 5.0)
	await _wait(0.6)
	for k in 6:  # 변신 뒤 싸움
		await _wait(0.5)
		sum += await _shot(out, "after_%d" % k)
		n += 1
	print("[dc_avg] %s %.1f" % [a[2], sum / n])
	if is_instance_valid(e):  # 온몸이 보이게: 영웅을 아래로 물리고 우두머리를 그 자리에 세운다
		e.set_physics_process(false)
		player.global_position = hop.plan.zone().entry + Vector2(0, -760)  # 전장 아래 끝에서 떨어져 카메라가 위로 넉넉히
		e.global_position = player.global_position + Vector2(40, 230)  # 영웅 아래에 세워 머리끝까지 화면 안
		(player.get_node("Camera2D") as Camera2D).reset_smoothing()
		for k in 3:
			await _wait(0.4)
			await _shot(out, "pose_%d" % k)
	main.queue_free()
	await _wait(0.3)
	quit()


func _shot(out: String, name: String) -> float:
	await RenderingServer.frame_post_draw
	var dc := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	print("[dc] %s draw=%d" % [name, dc])
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	return float(dc)


func _wait(sec: float) -> void:
	await create_timer(sec, true, false, true).timeout
