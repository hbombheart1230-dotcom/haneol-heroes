extends SceneTree
## 광개토 2번 벽력돌파 끌어모으기 움직이는 그림 (사용자 2026-11-30 "끌어당기기가 안 보인다" 고친 뒤 확인): gather_shot과 같은 판에서
## 내닫기부터 1.3초 동안 그린 프레임마다 찍어 <출력>/f_000.png… 와 times.txt (frames_to_gif.py가 GIF로).
## godot --path . --resolution 720x1280 -s res://tools/shots/gather_gif.gd -- <출력 폴더 절대 경로> [안 off|a|b] [real=적 체력 그대로] [slow=1.0]
## 안 a = 천둥을 끌린 적이 내려앉은 뒤로 미룸, b = 내려앉아 한데 묶인 한 박자(먹 고리·멈춤) 뒤 천둥 (사용자 시험판 8).
## python tools/shots/frames_to_gif.py <출력 폴더> <gif> 1.0

var out_dir := ""


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	out_dir = args[0]
	var mode: String = args[1] if args.size() > 1 else ""
	var real_hp := args.size() > 2 and args[2] == "real"
	var slow := float(args[3]) if args.size() > 3 else 1.0
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"  # 사용자 설정을 건드리지 않게
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.stage_picked = true
	GameSettings.stage_id = &"manchuria_395"
	GameSettings.hero_id = &"gwanggaeto"
	GameSettings.hero_stages = {&"gwanggaeto": &"manchuria_395"}
	GameSettings.tutorial_done = true
	GameSettings.tutorial_enabled = false
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.story_enabled = false
	GameSettings.save_settings()  # main이 설정 파일을 다시 읽어도 이 무대·영웅으로
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _wait(0.1)
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	spawner.active = false
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(999.0)
	await _wait(4.6)  # 무대 제목 띠가 사라질 때까지
	for h in main.find_children("*", "Hud", true, false):  # 무대 제목·첫 물결 띠는 화면 가운데를 가린다: 찍는 동안 비운다
		(h as Hud).hold_stage_title = true
		(h as Hud)._wave_banner = WaveBanner.new()
	var trail := player.hero.kit.dash as ThunderTrailSkill
	match mode:
		"off":
			trail.wait_landing = false
		"a":
			trail.wait_landing = true
			trail.land_gap = 0.12
			trail.land_hold = 0.0
			trail.land_ring = 0.0
			trail.land_stop = 0.0
		"b":
			trail.wait_landing = true
			trail.land_gap = 0.0
			trail.land_hold = 0.22
			trail.land_ring = 110.0
			trail.land_stop = 0.06
	var soldier: EnemyData = load("res://data/enemies/chaser.tres")
	var start := player.global_position + Vector2(-160, 0)
	player.global_position = start
	var foes: Array[Enemy] = []
	for i in 6:  # 길 (start → start + 320) 위아래로 90~160px
		var at := start + Vector2(40 + 50 * i, (90.0 + 14.0 * i) * (1 if i % 2 == 0 else -1))
		var e := spawner.spawn_at(soldier, at)
		if not real_hp:
			e.health.max = 99999
			e.health.current = 99999
		e.attack._cooldown = 999.0 if e.attack else 0.0
		foes.append(e)
	var mark := spawner.spawn_at(soldier, start + Vector2(170, 0))  # 길 위: 내닫기가 닿아 기술이 나간다
	mark.health.max = 99999
	mark.health.current = 99999
	player.request_dash(Vector2.RIGHT)
	GameTime.set_base(slow)  # 멈춤이 풀려도 느린 보기 그대로
	var t0 := Time.get_ticks_msec()
	var shots: Array[Image] = []
	var lines := PackedStringArray()
	while Time.get_ticks_msec() - t0 < int(1300 / slow):
		await RenderingServer.frame_post_draw
		shots.append(root.get_texture().get_image())
		lines.append("%d %s" % [Time.get_ticks_msec() - t0, "s" if player.brace.active() and lines.size() > 0 and not lines[-1].ends_with("s") else ""])
	GameTime.set_base(1.0)
	for i in shots.size():
		shots[i].resize(360, 640)
		shots[i].save_png("%s/f_%03d.png" % [out_dir, i])
	var f := FileAccess.open("%s/times.txt" % out_dir, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	print("[gather-gif] frames %d, foes y %s" % [shots.size(),
		str(foes.map(func(e: Enemy) -> int: return roundi(e.global_position.y - start.y)))])
	quit()


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout
