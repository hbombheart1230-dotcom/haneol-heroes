extends SceneTree
## 영웅 날아감·뜸 gif (메인 12-08): 실제 main에서 그 무대 우두머리에게 공격 하나만 쥐여 주고, 영웅 뒤에 졸병 몇을 세운 채
## 예고 시작부터 맞고 날아가 쓰러졌다 일어날 때까지 프레임을 찍는다 (f_000.png… + times.txt, capture.yml gif_dir).
## 새 API를 쓰지 않아 고치기 전 가지에서도 같은 장면 (전·후 그리기 호출 비교). 결과 줄에 프레임마다 그리기 호출 평균·최대.
## godot --path . --resolution 720x1280 -s res://tools/shots/knock_gif.gd -- <out 폴더> [무대 id] [영웅 id] [공격 id] [거리 px] [졸병 수] [follow]
## follow = 카메라를 세우지 않고 게임 그대로 영웅을 따라가게 (휴대폰에서 보이는 그대로).

const SOLDIER := preload("res://data/enemies/jurchen_soldier.tres")

var main: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var stage := StringName(a[1] if a.size() > 1 else "hansan_1592")
	var skill_id := String(a[3] if a.size() > 3 else "Boss_charge")
	var dist := float(a[4]) if a.size() > 4 else 200.0
	var grunts := int(a[5]) if a.size() > 5 else 3
	var follow := a.size() > 6 and a[6] == "follow"
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.stage_picked = true
	GameSettings.stage_id = stage
	GameSettings.hero_id = StringName(a[2] if a.size() > 2 else "yi_sun_sin")
	GameSettings.tutorial_done = true
	GameSettings.tutorial_enabled = false
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.story_enabled = false
	seed(5)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	if sp.waves:
		sp.waves.phase = WaveRunner.Phase.BOSS
	await _wait(3.2)
	player.health.max = 99999
	player.health.current = 99999
	var boss := sp.spawn_boss()
	var atk: EnemyAttackData = null
	var lists: Array = [boss.data.patterns]
	for ph: BossPhaseData in boss.data.phases:
		lists.append(ph.patterns)
	for l: Array in lists:
		for p: EnemyAttackData in l:
			if p.resource_scene_unique_id == skill_id:
				atk = p
	if atk == null:
		print("[knock-gif] no attack ", skill_id)
		quit(1)
		return
	await _wait(4.0)
	var aa := player.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED
	var single := atk.duplicate() as EnemyAttackData
	single.follow_up = null
	boss.attack.set_patterns([single])
	boss.attack.hold_left = 0.0
	var spot := player.global_position
	var line: Array[Enemy] = []
	for i in grunts:  # 영웅 뒤(우두머리 반대쪽) 날아갈 길에 졸병
		var g: Enemy = load("res://scenes/enemy.tscn").instantiate()
		g.data = SOLDIER
		sp.add_child(g)
		line.append(g)
	var hold := func(all: bool) -> void:
		if is_instance_valid(boss):
			boss.global_position = spot + Vector2(0, -dist)
		for i in line.size():
			if is_instance_valid(line[i]):
				line[i].global_position = spot + Vector2((i - (line.size() - 1) * 0.5) * 34.0, 90.0 + 70.0 * i)
		if all:
			player.global_position = spot
	var t := 0.0
	while t < 8.0 and not (boss.attack.state == EnemyAttack.State.WINDUP and boss.attack.data == single):
		hold.call(true)
		await process_frame
		t += 1.0 / 60.0
	var shots: Array[Image] = []
	var lines := PackedStringArray()
	var t0 := Time.get_ticks_msec()
	var sum := 0.0
	var mx := 0
	var n := 0
	var struck_ms := -1
	var lay := 0
	var view := player.get_node_or_null("PlayerView") as Node2D
	var cam: Camera2D = Feedback.instance.camera if Feedback.instance else null
	while Time.get_ticks_msec() - t0 < 3400:
		await RenderingServer.frame_post_draw
		if struck_ms < 0:
			hold.call(true)
		var dc := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		sum += dc
		mx = maxi(mx, dc)
		n += 1
		if struck_ms < 0 and boss.attack.state != EnemyAttack.State.WINDUP:
			struck_ms = Time.get_ticks_msec() - t0
			boss.attack.hold_left = 9.0  # 한 번만
			if cam:  # 카메라를 그 자리에 세워 영웅이 날아가는 것이 화면에서 보이게
				cam.top_level = true
				cam.global_position = spot + Vector2(0, 80)
		if view and absf(view.rotation) > 1.0:
			lay += 1
		var img := root.get_texture().get_image()
		img.resize(360, 640, Image.INTERPOLATE_BILINEAR)
		shots.append(img)
		lines.append("%d %d" % [Time.get_ticks_msec() - t0, boss.attack.state])
		if cam and n % 4 == 1:  # 카메라가 영웅을 따라가나 (화면 중심·영웅 자리·한계)
			print("[knock-gif-cam] ms %d hero %s screen %s cam %s off %s smooth %s/%.1f cur %s top %s ts %.2f dt %.3f pm %d" % [Time.get_ticks_msec() - t0,
				str(player.global_position.round()), str(cam.get_screen_center_position().round()), str(cam.global_position.round()),
				str(cam.offset.round()), str(cam.position_smoothing_enabled), cam.position_smoothing_speed, str(cam.is_current()), str(cam.top_level),
				Engine.time_scale, get_root().get_process_delta_time() if false else 0.0, cam.process_mode])
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var fl := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines))
	fl.close()
	var moved := player.global_position.distance_to(spot)
	print("[knock-gif] %s %s frames %d struck_ms %d hero_moved %d lay_frames %d draws_avg %d draws_max %d" % [stage, skill_id, shots.size(), struck_ms,
		roundi(moved), lay, roundi(sum / maxi(n, 1)), mx])
	quit()


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout
