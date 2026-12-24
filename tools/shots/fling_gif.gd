extends SceneTree
## 졸병 날리기 gif (메인 12-08 '날아감 멀리'): 실제 main에서 영웅 앞 졸병 하나를 EnemyFling으로 날리고 (주사위 없이),
## 날아갈 길에 졸병 몇을 세워 길 치기·벽 박힘까지 찍는다. 카메라는 게임 그대로 영웅을 따라간다 (휴대폰에서 보이는 그대로).
## 프레임 f_000.png… + times.txt (capture.yml gif_dir). 결과 줄에 날아간 거리·벽 박힘·길에서 맞은 적·그리기 호출 평균·최대.
## godot --path . --resolution 720x1280 -s res://tools/shots/fling_gif.gd -- <out 폴더> [무대 id] [영웅 id] [방향 deg, 0=오른쪽 -90=위] [길 졸병 수]

const SOLDIER := preload("res://data/enemies/jurchen_soldier.tres")

var main: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var stage := StringName(a[1] if a.size() > 1 else "hansan_1592")
	var deg := float(a[3]) if a.size() > 3 else -90.0
	var grunts := int(a[4]) if a.size() > 4 else 2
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
	sp.set_process(false)  # 새 적이 끼어들지 않게
	await _wait(2.0)
	for c in sp.get_children():  # 이미 나온 적은 치운다 (날리는 장면만)
		if c is Enemy:
			c.queue_free()
	player.health.max = 99999
	player.health.current = 99999
	var aa := player.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED
	await _wait(0.5)
	var dir := Vector2.from_angle(deg_to_rad(deg))
	var spot := sp.arena_rect.get_center() if sp.arena_rect.has_area() else player.global_position  # 전장 가운데서 (벽까지 여유)
	print("[fling-gif] arena ", sp.arena_rect)
	var target := _soldier(sp, spot + dir * 60.0)
	var line: Array[Enemy] = []
	for i in grunts:  # 날아갈 길에 졸병
		line.append(_soldier(sp, spot + dir * (220.0 + 180.0 * i) + dir.orthogonal() * (14.0 if i % 2 == 0 else -14.0)))
	var keep := {target: true}
	for g in line:
		keep[g] = true
	for i in 30:
		_clear(sp, keep)
		player.global_position = spot
		target.global_position = spot + dir * 60.0
		await process_frame
	var hp_before: Array[int] = []
	for g in line:
		hp_before.append(g.health.current)
	EnemyFling.reset()
	var start := target.global_position
	var flung := EnemyFling.maybe(null, target, 40, player, null, 0.0)
	var shots: Array[Image] = []
	var lines := PackedStringArray()
	var t0 := Time.get_ticks_msec()
	var sum := 0.0
	var mx := 0
	var n := 0
	var walled := false
	var far := 0.0
	while Time.get_ticks_msec() - t0 < 1700:
		await RenderingServer.frame_post_draw
		player.global_position = spot
		_clear(sp, keep)
		var dc := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		sum += dc
		mx = maxi(mx, dc)
		n += 1
		if is_instance_valid(target):
			far = maxf(far, target.global_position.distance_to(start))
		for c in sp.get_children():
			if c is EnemyFling and c.walled():
				walled = true
		var img := root.get_texture().get_image()
		img.resize(360, 640, Image.INTERPOLATE_BILINEAR)
		shots.append(img)
		lines.append("%d 0" % (Time.get_ticks_msec() - t0))
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var fl := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines))
	fl.close()
	var path_hit := 0
	for i in line.size():
		if is_instance_valid(line[i]) and line[i].health.current < hp_before[i]:
			path_hit += 1
	print("[fling-gif] %s deg %d flung %s frames %d moved %d walled %s path_hit %d/%d draws_avg %d draws_max %d" % [stage, roundi(deg),
		str(flung), shots.size(), roundi(far), str(walled), path_hit, line.size(), roundi(sum / maxi(n, 1)), mx])
	quit()


## 장면에 끼어든 다른 적을 치운다 (날리는 졸병과 길 졸병만 남김).
func _clear(sp: Node, keep: Dictionary) -> void:
	for c in sp.get_children():
		if c is Enemy and not keep.has(c) and not c.is_queued_for_deletion():
			c.queue_free()


func _soldier(sp: Node, at: Vector2) -> Enemy:
	var g: Enemy = load("res://scenes/enemy.tscn").instantiate()
	g.data = SOLDIER
	sp.add_child(g)
	g.global_position = at
	return g


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout
