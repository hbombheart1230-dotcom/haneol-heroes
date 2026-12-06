extends SceneTree
## 영웅 제어 방안 gif (B 연구 12-07, 사용자 "영웅이 넘어지고 기절하고 묶이고 밀리고 이런 게 너무 없어"): 한산 왜군 정예 하나에게
## 지금 게임에 있는 제어 칸(push_distance·root_time)만 넣은 한 방을 쥐여 주고, 예고 시작부터 맞은 뒤까지 프레임을 찍는다.
## 새 동작 없음 — 방안이 지금 코드로 어떻게 보이는지(그리고 몸짓이 없는지) 보이는 용도. f_000.png… + times.txt (capture.yml gif_dir).
## godot --path . --resolution 720x1280 -s res://tools/shots/hero_cc_gif.gd -- <out 폴더> <push|stagger|root> [영웅 id]
##   push    : 큰 한 방 밀림 160px (0.25초)
##   stagger : 짧은 휘청 = 40px 밀림 + 0.25초 묶기
##   root    : 그물 묶기 0.8초 → 0.5초 뒤 내닫기로 풂 (그동안 오른쪽으로 걸으려 함)

const ELITE := "res://data/enemies/waegun_elite.tres"
const DIST := 110.0

var main: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var mode: String = a[1] if a.size() > 1 else "push"
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	main = await ShotStage.open(self, &"hansan_1592", StringName(a[2] if a.size() > 2 else "yi_sun_sin"))
	await _wait(6.0)  # 물결 알림 띠가 지나간 뒤
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.active = false
	for e in get_nodes_in_group(Enemy.GROUP):
		(e as Node).queue_free()
	var player := main.get_node("Player") as Player
	player.health.max = 99999
	player.health.current = 99999
	var aa := player.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED
	var spot := ShotStage.brazier_spot(main) + Vector2(0, 200)
	ShotStage.move_hero(main, spot)
	var e := sp.spawn_at(load(ELITE), spot + Vector2(-DIST, -20))  # 옆에 (영웅이 가리지 않게)
	e.health.max = 99999
	e.health.current = 99999
	var single := (e.data.attack if e.data.attack else e.data.patterns[0]).duplicate() as EnemyAttackData
	single.follow_up = null
	single.pull_distance = 0.0
	single.drop_weight = null  # 무게추 그림 없이 (그림 검사가 기본 도형으로 봄 — 방안과 무관한 지금 정예 효과)
	match mode:
		"push":
			single.push_distance = 160.0
			single.pull_time = 0.25
		"stagger":
			single.push_distance = 40.0
			single.pull_time = 0.12
			single.root_time = 0.25
		"root":
			single.root_time = 0.8
	e.attack.set_patterns([single])
	e.attack.hold_left = 0.0
	var e_at := e.global_position
	var t := 0.0
	while t < 8.0 and not (e.attack.state == EnemyAttack.State.WINDUP and e.attack.data == single):
		e.global_position = e_at
		player.global_position = spot
		await process_frame
		t += 1.0 / 60.0
	var shots: Array[Image] = []
	var lines := PackedStringArray()
	var t0 := Time.get_ticks_msec()
	var struck_ms := -1
	var dashed := false
	while Time.get_ticks_msec() - t0 < 2800:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_msec() - t0
		if is_instance_valid(e):
			e.global_position = e_at
		if struck_ms < 0:
			player.global_position = spot
			if e.attack.state != EnemyAttack.State.WINDUP:
				struck_ms = now
				e.attack.hold_left = 9.0  # 한 번만
		elif mode == "root":
			player.set_move_input(Vector2.RIGHT)  # 걸으려 해도 묶여 있다
			if not dashed and now - struck_ms > 500:
				dashed = player.request_dash(Vector2.RIGHT)
		var img := root.get_texture().get_image()
		img.resize(360, 640, Image.INTERPOLATE_BILINEAR)
		shots.append(img)
		lines.append("%d %d rooted %d pos %.0f" % [now, e.attack.state, int(player.cc_guard.rooted()), player.global_position.distance_to(spot)])
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var fl := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines))
	fl.close()
	print("[hero-cc-gif] %s frames %d struck_ms %d moved %.0f dashed %s" % [mode, shots.size(), struck_ms,
		player.global_position.distance_to(spot), dashed])
	quit()


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout
