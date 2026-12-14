extends SceneTree
## 묵포공 걸음 전후 gif (12-14 말발굽 세션: 걷기 보정값 43.7 + 싸우며 걷기 동작이라 280px/s에서 발이 미끄러짐).
## 묵포도 마지막 구역에서 묵포공(공격 없음)이 멀리 선 영웅 쪽으로 걸어오는 것을 게임 시각 약 2초, 몸 둘레를 잘라 찍는다.
## before = 예전 걷기(walkfightforward.res, 43.7px/s)를 메모리에서 되돌려 찍음, after = 데이터 그대로.
## godot --path . --resolution 720x1280 -s res://tools/shots/mukpodo_walk_gif.gd -- <출력 폴더> <before|after|sprint>
## 출력: f_000.png…, times.txt (tools/shots/frames_to_gif.py, capture.yml gif_dir). 결과 줄에 걷기 재생 배율.

const CROP := Vector2i(440, 520)
## 비교 안: [걷기 동작, 보정값]. after = 데이터 그대로 (Run_02).
const VARIANTS := {
	"before": ["res://assets/live3d/mukpodo_squirrel/anims/walkfightforward.res", 43.7],
	"sprint": ["res://assets/live3d/mukpodo_squirrel/anims/leanforwardsprint.res", 185.5],
}

var _keep: Live3DHeroData  # 고친 설정이 캐시에서 풀려 다시 읽히지 않게 붙잡아 둔다


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out := a[0]
	var variant := a[1] if a.size() > 1 else "after"
	DirAccess.make_dir_recursive_absolute(out)
	if VARIANTS.has(variant):  # 처음 불러온 공유 설정을 고친다 (고해상 사본은 이것을 복제한다)
		var l := load("res://data/live3d/mukpodo_squirrel.tres") as Live3DHeroData
		_keep = l
		l.run_px_per_sec = VARIANTS[variant][1]
		for c in l.clips:
			if c["key"] == "run":
				c["file"] = VARIANTS[variant][0]
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	ShotStage.skip_menus(&"mukpodo_garden", &"shin_saimdang")
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	spawner.active = false
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(999.0)
	player.process_mode = Node.PROCESS_MODE_DISABLED
	var hop := main.find_children("*", "Node", false, false).filter(func(n: Node) -> bool: return n is ZoneHop).front() as ZoneHop
	hop.plan.current = hop.plan.zones.size() - 1
	hop._apply(hop.plan.zone(), true)
	player.global_position = hop.plan.zone().entry + Vector2(0, -200)
	(main.get_node("HUD") as CanvasLayer).visible = false
	await create_timer(3.0).timeout
	var data := (load("res://data/enemies/mukpodo_squirrel.tres") as EnemyData).duplicate() as EnemyData
	var boss := spawner.spawn_at(data, player.global_position + Vector2(-60, -1300))
	var cam := Camera2D.new()
	cam.zoom = (player.get_node("Camera2D") as Camera2D).zoom
	main.add_child(cam)
	cam.make_current()
	cam.global_position = boss.global_position
	boss.target = player
	for i in 600:  # 혼 불 등장이 끝나 걷기 시작할 때까지 (공격은 계속 미룬다: 걷기만)
		if boss.attack:
			boss.attack.hold(0.2)
		cam.global_position = boss.global_position + Vector2(0, -60)
		await process_frame
		if boss.velocity.length() > 100.0:
			break
	print("[walk] start v=%.0f dist=%.0f" % [boss.velocity.length(), boss.global_position.distance_to(player.global_position)])
	Engine.time_scale = 0.25  # 느린 클라우드 그리기에서도 칸을 촘촘히 (시각은 게임 시각)
	var shots: Array[Image] = []
	var lines: PackedStringArray = []
	var t0 := Time.get_ticks_msec()
	var rates: Array = []
	var speeds: Array = []
	var rig := EnemySprite3D.rig_of(boss)
	while Time.get_ticks_msec() - t0 < 6000 and is_instance_valid(boss) and shots.size() < 70 and boss.global_position.distance_to(player.global_position) > 260.0:
		if boss.attack:
			boss.attack.hold(0.2)
		cam.global_position = boss.global_position + Vector2(0, -60)
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var c := (img.get_size() / 2 - CROP / 2).clamp(Vector2i.ZERO, img.get_size() - CROP)
		shots.append(img.get_region(Rect2i(c, CROP)))
		lines.append("%d" % int((Time.get_ticks_msec() - t0) * Engine.time_scale))
		if rig:
			rates.append(EnemySprite3D.run_rate(boss, rig.data))
			speeds.append(boss.velocity.length())
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var f := FileAccess.open("%s/times.txt" % out, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	var avg := 0.0
	for r: float in rates:
		avg += r
	var sp := 0.0
	for v: float in speeds:
		sp += v
	print("[walk] %s frames=%d speed_avg=%.0f run_px=%.1f rate_avg=%.2f" % [variant, shots.size(), sp / maxf(speeds.size(), 1),
		rig.data.run_px_per_sec if rig else -1.0, avg / maxf(rates.size(), 1)])
	quit()
