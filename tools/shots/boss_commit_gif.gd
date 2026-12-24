extends SceneTree
## 대장 결정타 전후 gif (12-14): 실제 main에서 무대 우두머리에게 기술 사슬 하나씩(이어치기·둘째 타까지, 난이도 사본 그대로) 쥐여 주고
## 예고 시작부터 사슬 끝 회복까지 우두머리 둘레를 잘라 찍는다. 기술 여럿을 한 폴더에 이어서 (f_000.png… + times.txt, capture.yml gif_dir).
## 영웅은 제자리 (무적·안 날아감, 갈고리 끝 베기만 끌려온 자리에 둠), 첫 타 전까지 둘 자리를 붙잡고 그 뒤 우두머리는 풀어 내딛기·돌진이 보이게.
## godot --path . --resolution 720x1280 -s res://tools/shots/boss_commit_gif.gd -- <out 폴더> [무대 id] [영웅 id] [기술 키들 combo+hook+flag] [기술마다 거리 px, +로 이음]

const KEYS := {"combo": "부채바람 세 자락", "hook": "쇠사슬 끌기", "flag": "군기 꽂기"}

var main: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var stage := StringName(a[1] if a.size() > 1 else "hansan_1592")
	var names := PackedStringArray()
	for key in (a[3] if a.size() > 3 else "combo+hook+flag").split("+"):  # 입력 검사가 한글을 막아 짧은 키로
		names.append(String(KEYS.get(key, key)))
	var dists := (a[4] if a.size() > 4 else "210+260+300").split("+")  # 기술마다 거리 (부채바람 세 자락는 발동 거리 220 안)
	var dist := float(dists[0])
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
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED
	var boss: Enemy = sp.spawn_boss()
	await _wait(4.0)
	var spot := player.global_position
	var cam: Camera2D = Feedback.instance.camera if Feedback.instance else null
	if cam:  # 카메라를 세워 내딛기가 화면 흔들림에 묻히지 않게
		cam.top_level = true
		cam.global_position = spot + Vector2(0, -dist * 0.5)
	var shots: Array[Image] = []
	var lines := PackedStringArray()
	var t0 := Time.get_ticks_msec()
	var report := PackedStringArray()
	for ni in names.size():
		var nm := names[ni]
		dist = float(dists[mini(ni, dists.size() - 1)])
		var atk := _find(boss.data, nm)
		if atk == null:
			print("[boss-commit-gif] no attack ", nm)
			continue
		var single := _no_knock(atk)
		var drag := atk.kind == EnemyAttackData.Kind.PULL and atk.follow_if_hit  # 갈고리 끝 베기: 끌려온 자리에서 이어 베기가 보이게 영웅을 놓는다
		boss.attack.set_patterns([single])
		boss.attack.hold_left = 0.0
		boss.attack._cooldown = 0.0
		boss.attack.state = EnemyAttack.State.READY
		var t := 0.0
		while t < 8.0 and boss.attack.state != EnemyAttack.State.WINDUP:
			boss.global_position = spot + Vector2(0, -dist)
			player.global_position = spot
			await process_frame
			t += 1.0 / 60.0
		var struck := false
		var start := boss.global_position
		var far := 0.0
		var hits := 0
		var last_state := boss.attack.state
		var tail := 0.0
		var t1 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t1 < 6000:
			await RenderingServer.frame_post_draw
			if not (drag and struck):
				player.global_position = spot
			player.health.current = 99999
			if not struck:
				boss.global_position = spot + Vector2(0, -dist)
			if last_state == EnemyAttack.State.WINDUP and boss.attack.state != EnemyAttack.State.WINDUP:
				struck = true
				hits += 1
			last_state = boss.attack.state
			far = maxf(far, start.distance_to(boss.global_position))
			shots.append(_crop(boss))
			lines.append("%d %d" % [Time.get_ticks_msec() - t0, boss.attack.state])
			if struck and boss.attack.state == EnemyAttack.State.READY and not boss.attack.is_chaining():
				boss.attack.hold_left = 9.0
				tail += 1.0 / 60.0
				if tail > 0.5:
					break
		report.append("%s hits %d moved %.0fpx" % [nm, hits, far])
		player.global_position = spot
		for i in 20:  # 기술 사이 잠깐 (빈 칸 없이 쉼 표시)
			await process_frame
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var fl := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines))
	fl.close()
	print("[boss-commit-gif] commit=%s %s frames %d | %s" % [BossCommit.on(), stage, shots.size(), " | ".join(report)])
	quit()


## 우두머리 사본(난이도·결정타 입힌 것)에서 이름으로 사슬 머리를 찾는다.
static func _find(d: EnemyData, nm: String) -> EnemyAttackData:
	var lists: Array = [d.patterns]
	for ph: BossPhaseData in d.phases:
		if ph:
			lists.append(ph.patterns)
	for l: Array in lists:
		for p: EnemyAttackData in l:
			if p and (p.move_name == nm or p.draw_name == nm):
				return p
	return null


## 사슬을 통째로 베끼되 날아감은 끈다 (우두머리 몸만 보게).
static func _no_knock(a: EnemyAttackData) -> EnemyAttackData:
	var c := a.duplicate() as EnemyAttackData
	c.hero_knock = 1
	if c.kind == EnemyAttackData.Kind.PULL and not c.follow_if_hit:
		c.pull_distance = 0.0  # 끌려와도 같은 장면이 되게 영웅은 제자리 (갈고리 끝 베기는 끌려옴까지 보인다)
	if a.follow_up:
		c.follow_up = _no_knock(a.follow_up)
	return c


func _crop(boss: Enemy) -> Image:
	var full := root.get_texture().get_image()
	var c := Vector2i((boss.get_global_transform_with_canvas().origin + Vector2(0, 60)) * Vector2(full.get_size()) / root.get_visible_rect().size) if is_instance_valid(boss) else full.get_size() / 2
	var side := 640
	var img := full.get_region(Rect2i(clampi(c.x - side / 2, 0, full.get_width() - side), clampi(c.y - side / 2 - 40, 0, full.get_height() - side), side, side))
	img.resize(360, 360, Image.INTERPOLATE_BILINEAR)
	return img


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout
