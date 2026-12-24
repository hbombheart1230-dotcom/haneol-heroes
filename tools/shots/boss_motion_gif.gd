extends SceneTree
## 우두머리 움직임 gif (손맛 연구 12-08): 실제 main에서 그 무대 우두머리(또는 중간 우두머리 id)에게 공격 하나만 쥐여 주고
## 예고 시작부터 회복 끝까지 우두머리 둘레를 잘라 찍는다 (f_000.png… + times.txt, capture.yml gif_dir). 영웅은 날아가지 않게.
## 새 API를 쓰지 않아 고치기 전 가지에서도 같은 장면 (전·후 비교). 결과 줄에 프레임마다 그리기 호출 평균·최대.
## godot --path . --resolution 720x1280 -s res://tools/shots/boss_motion_gif.gd -- <out 폴더> [무대 id] [영웅 id] [공격 id] [거리 px] [적 id(비우면 무대 우두머리, - 도 됨)] [효과 등급 0|1|2 — 전후 비교]

var main: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var stage := StringName(a[1] if a.size() > 1 else "hansan_1592")
	var skill_id := String(a[3] if a.size() > 3 else "Boss_charge")
	var dist := float(a[4]) if a.size() > 4 else 200.0
	var who := String(a[5]) if a.size() > 5 and a[5] != "-" else ""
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
	FightRng._rng.seed = 5  # 항아리 자리가 실행마다 같게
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
	var aa := player.get_node_or_null("AutoAttack")
	if aa:  # 기다리는 동안 영웅이 중간 우두머리를 잡지 않게
		aa.process_mode = Node.PROCESS_MODE_DISABLED
	var boss: Enemy = sp.spawn_boss() if who == "" else sp.spawn_at(load("res://data/enemies/%s.tres" % who), player.global_position + Vector2(0, -dist))
	if a.size() > 6 and boss.data.attack_fx:  # 효과 등급 전후 (지금·강하게·영웅급, 대장 영웅급 효과 12-14)
		boss.data.attack_fx.grade = int(a[6]) as EnemyFxSet.Grade
	var atk: EnemyAttackData = null
	var src := load("res://data/enemies/%s.tres" % boss.data.id) as EnemyData  # 원본에서 찾기 (난이도 사본은 id가 빠질 수 있음)
	if src == null:
		src = boss.data
	var lists: Array = [src.patterns, [src.attack]]
	if src.behaviour:
		lists.append(src.behaviour.patterns)
	for ph: BossPhaseData in src.phases:
		lists.append(ph.patterns)
	if src.boss_feel and src.boss_feel.draw_pool:
		lists.append(src.boss_feel.draw_pool.skills)
	if src.boss_feel and src.boss_feel.big_beat and src.boss_feel.big_beat.attack:
		lists.append([src.boss_feel.big_beat.attack])  # 필살 (기술 4개 대장의 ④, 예: 와키 Beat_wind_sweep)
	var flat: Array = []
	for l: Array in lists:
		flat.append_array(l)
	var k := 0
	while k < flat.size():  # 이어치기까지
		var p := flat[k] as EnemyAttackData
		k += 1
		if p == null:
			continue
		if p.follow_up and not flat.has(p.follow_up):
			flat.append(p.follow_up)
		if p.resource_scene_unique_id == skill_id or p.resource_path.get_file().get_basename() == skill_id:
			atk = p
	if atk == null:
		print("[boss-motion-gif] no attack ", skill_id)
		quit(1)
		return
	await _wait(4.0)
	var single := atk.duplicate() as EnemyAttackData
	single.follow_up = null
	if "hero_knock" in single:
		single.set("hero_knock", 1)  # 날아감 없음 (우두머리 몸만 보게)
	boss.attack.set_patterns([single])
	boss.attack.hold_left = 0.0
	var spot := player.global_position
	var hold := func(all: bool) -> void:
		if is_instance_valid(boss):
			boss.global_position = spot + Vector2(0, -dist)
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
	var span := int((single.windup + single.recovery + 0.6) * 1000.0)
	var sum := 0.0
	var mx := 0
	var n := 0
	var struck_ms := -1
	var cam: Camera2D = Feedback.instance.camera if Feedback.instance else null
	if cam:  # 카메라를 세워 우두머리 내딛기가 화면 흔들림에 묻히지 않게
		cam.top_level = true
		cam.global_position = spot + Vector2(0, -dist * 0.5)
	while Time.get_ticks_msec() - t0 < span:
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
		var full := root.get_texture().get_image()
		var c := Vector2i((boss.get_global_transform_with_canvas().origin + Vector2(0, 30)) * Vector2(full.get_size()) / root.get_visible_rect().size) if is_instance_valid(boss) else full.get_size() / 2
		var side := 520
		var img := full.get_region(Rect2i(clampi(c.x - side / 2, 0, full.get_width() - side), clampi(c.y - side / 2 - 40, 0, full.get_height() - side), side, side))
		img.resize(360, 360, Image.INTERPOLATE_BILINEAR)
		shots.append(img)
		lines.append("%d %d" % [Time.get_ticks_msec() - t0, boss.attack.state])
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var fl := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines))
	fl.close()
	print("[boss-motion-gif] %s %s %s frames %d windup %.2f recovery %.2f struck_ms %d draws_avg %d draws_max %d" % [stage, boss.data.id, skill_id, shots.size(),
		single.windup, single.recovery, struck_ms, roundi(sum / maxi(n, 1)), mx])
	quit()


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout
