extends SceneTree
## 대장 돌진 대신 새 수 gif (12-14, boss-no-charge): boss_commit_gif(와키 결정타 가지)를 본떠 실제 main에서 무대 우두머리에게 기술 사슬 하나씩
## (이어치기까지, 난이도 사본 그대로) 쥐여 주고 예고 시작부터 사슬 끝 회복까지 우두머리와 영웅 사이를 잘라 찍는다 (고리·덫이 영웅 둘레라).
## 기술 여럿을 한 폴더에 이어서 (f_000.png… + times.txt, capture.yml gif_dir). 키 뒤 3 = 3단계 데이터 (예: snow3).
## 영웅은 제자리 (무적·안 날아감, 갈고리 끝 베기만 끌려온 자리에 둠), 첫 타 전까지 둘 자리를 붙잡고 그 뒤 우두머리는 풀어 내딛기·돌진이 보이게. 전: HH_COMMIT=0.
## HH_BOSS_ELEMENT = 대장 원소 0 연속 그림 · 1 코드 소품 · 2 지금.
## godot --path . --resolution 720x1280 -s res://tools/shots/boss_move_gif.gd -- <out 폴더> [무대 id] [영웅 id] [기술 키들 trap+trap3] [기술마다 거리 px, +로 이음]

const KEYS := {"trap": "사냥 덫", "cross": "십자 베기", "snow": "눈보라 고리", "gong": "징 울림 물결", "bow": "말 위 활 세 발",
	"ring": "사냥 고리", "charge": "먼 돌진", "ride": "말 돌진", "shoulder": "어깨 밀어 돌진", "iron": "철기 돌진", "gongrun": "징 울려 돌진", "hook": "갈고리 창",
	"leap": "사냥 도약", "pounce": "뛰어 덮치기", "axe": "도끼 내려찍기"}

var main: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	if OS.get_environment("HH_BOSS_ELEMENT") != "":  # 대장 원소 0 연속 그림 · 1 코드 소품 · 2 지금 (12-17)
		BossElementSwitch.data().mode = int(OS.get_environment("HH_BOSS_ELEMENT")) as BossElementSwitch.Mode
	var stage := StringName(a[1] if a.size() > 1 else "hansan_1592")
	var names := PackedStringArray()
	var late := PackedInt32Array()  # 1 = 3단계 데이터에서 찾기
	for key in (a[3] if a.size() > 3 else "trap").split("+"):  # 입력 검사가 한글을 막아 짧은 키로
		var k3 := key.ends_with("3")
		var k := key.trim_suffix("3") if k3 else key
		names.append(String(KEYS.get(k, k)))
		late.append(1 if k3 else 0)
	var dists := (a[4] if a.size() > 4 else "210+260+300").split("+")  # 기술마다 거리 (3연 베기는 발동 거리 220 안)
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
		var atk := _find(boss.data, nm, late[ni] == 1)
		if atk == null:
			print("[boss-move-gif] no attack ", nm)
			continue
		var single := _no_knock(atk)
		var drag := false  # (결정타 가지의 갈고리 끝 베기 follow_if_hit는 이 바탕에 없음)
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
		var dc_sum := 0
		var dc_n := 0
		var dc_max := 0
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
			var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			dc_sum += dc
			dc_n += 1
			dc_max = maxi(dc_max, dc)
			shots.append(_crop(boss, player))
			lines.append("%d %d" % [Time.get_ticks_msec() - t0, boss.attack.state])
			if struck and boss.attack.state == EnemyAttack.State.READY and not boss.attack.is_chaining():
				boss.attack.hold_left = 9.0
				tail += 1.0 / 60.0
				if tail > 0.5:
					break
		report.append("%s hits %d moved %.0fpx draw %.1f/%d" % [nm, hits, far, float(dc_sum) / maxf(dc_n, 1), dc_max])  # 그리기 호출 평균/최대 (예고~회복)
		player.global_position = spot
		for i in 20:  # 기술 사이 잠깐 (빈 칸 없이 쉼 표시)
			await process_frame
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var fl := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines))
	fl.close()
	print("[boss-move-gif] %s frames %d | %s" % [stage, shots.size(), " | ".join(report)])
	quit()


## 우두머리 사본(난이도·결정타 입힌 것)에서 이름으로 사슬 머리를 찾는다.
static func _find(d: EnemyData, nm: String, late := false) -> EnemyAttackData:
	var lists: Array = [d.patterns]
	for ph: BossPhaseData in d.phases:
		if ph:
			lists.append(ph.patterns)
	if late:
		lists.reverse()
	for l: Array in lists:
		for p: EnemyAttackData in l:
			if p and (p.move_name == nm or p.draw_name == nm):
				return p
	return null


## 사슬을 통째로 베끼되 날아감은 끈다 (우두머리 몸만 보게).
static func _no_knock(a: EnemyAttackData) -> EnemyAttackData:
	var c := a.duplicate() as EnemyAttackData
	c.hero_knock = 1
	if c.kind == EnemyAttackData.Kind.PULL:
		c.pull_distance = 0.0  # 끌려와도 같은 장면이 되게 영웅은 제자리 (갈고리 끝 베기는 끌려옴까지 보인다)
	if a.follow_up:
		c.follow_up = _no_knock(a.follow_up)
	return c


## 우두머리와 영웅 가운데를 화면 폭 정사각으로 (고리·덫이 영웅 둘레에 깔린다).
func _crop(boss: Enemy, player: Player) -> Image:
	var full := root.get_texture().get_image()
	var vis := root.get_visible_rect().size
	var mid := (boss.get_global_transform_with_canvas().origin + player.get_global_transform_with_canvas().origin) * 0.5 if is_instance_valid(boss) else vis * 0.5
	var c := Vector2i(mid * Vector2(full.get_size()) / vis)
	var side := mini(full.get_width(), full.get_height())
	var img := full.get_region(Rect2i(clampi(c.x - side / 2, 0, full.get_width() - side), clampi(c.y - side / 2, 0, full.get_height() - side), side, side))
	img.resize(400, 400, Image.INTERPOLATE_BILINEAR)
	return img


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout
