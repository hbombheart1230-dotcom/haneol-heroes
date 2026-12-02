extends SceneTree
## 영웅 성장 맞서기 넷 전후 gif (GrowthCounters, 적은 어려움 단계로 둠): 한산 순신, 모드마다 적과 영웅 행동을 고정해 찍는다. frames_to_gif 형식 (f_000.png + times.txt).
## godot --path . --resolution 720x1280 -s res://tools/shots/growth_counter_gif.gd -- <late|charge|dashend|guard|sync|kite|surround|m_ride|m_slam> <출력 폴더> [초=12]
## late = 정예 내려치기 (영웅 가만히), charge = 철포병 둘 + 영웅이 계속 기 모음, dashend = 정예 + 영웅이 2초마다 긴 내닫기,
## guard = 병사 셋 + 영웅 막기 고리 셋. 표시: h = 영웅이 맞음, g = 막기 고리가 깨짐, w = 적 예고 시작, d = 긴 내닫기 시작.
## 끝에 "GROWTH_GIF mode=… hurt=… guard_broken=… draw_calls_avg=…" (그림 비용 전후 비교용).

const CROP := Vector2i(720, 960)
const SCALE := 0.5
const ELITE := "res://data/enemies/waegun_elite.tres"
const HEAVY := "res://data/enemies/waegun_heavy.tres"
const GUNNER := "res://data/enemies/waegun_gunner.tres"
const SOLDIER := "res://data/enemies/waegun_soldier.tres"

var _hurt := 0
var _hurt_total := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var mode: String = args[0]
	var out: String = args[1]
	var seconds := float(args[2]) if args.size() > 2 else 12.0
	DirAccess.make_dir_recursive_absolute(out)
	var manchuria := mode.begins_with("m_")  # 만주 손잡이 장면: 만주 벌판, 광개토
	var main: Node = await ShotStage.open(self, &"manchuria_395" if manchuria else &"hansan_1592", &"gwanggaeto" if manchuria else &"yi_sun_sin")
	await _wait(6.0)
	var player := main.get_node("Player") as Player
	var spot := ShotStage.brazier_spot(main)
	ShotStage.move_hero(main, spot)
	player.hurt.connect(func(_amount: int) -> void:
		_hurt += 1
		_hurt_total += 1)
	if main.progress and main.progress.config:  # 강화 고르기 창이 끼지 않게
		var cfg := main.progress.config.duplicate() as RunConfig
		cfg.levels = null
		cfg.xp_base = 1000000000
		main.progress.config = cfg
	var caster := player.get_node("SkillCaster") as SkillCaster
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var foes: Array[Enemy] = []
	match mode:
		"late":
			foes.append(spawner.spawn_at(load(ELITE), spot + Vector2(0, -240)))
		"dashend":  # 시험 장면: 서 있는 중갑 (걸어오지 않음), 영웅은 같은 자리에서 3초마다 왼쪽으로 긴 내닫기
			var reach := PlayerDash.reach_with(player, caster.dash_auto.walk.data.dash_mult, 1.0)  # 긴 내닫기 끝 (왼쪽)
			foes.append(spawner.spawn_at(load(HEAVY), spot + Vector2(-reach, -260)))  # 끝 자리(왼쪽, 넓은 갑판)에서 260 위: 제 사거리 밖, 끝 자리 내려치기 거리 안
		"charge":
			for i in 2:
				foes.append(spawner.spawn_at(load(GUNNER), spot + Vector2(-200 + 400 * i, -300)))
		"sync":  # 맞춰 덤비기: 병사 넷이 둘레에서
			for i in 4:
				foes.append(spawner.spawn_at(load(SOLDIER), spot + Vector2.UP.rotated(deg_to_rad(-80.0 + 53.0 * i)) * 230.0))
		"kite":  # 물러나며 쏘기: 철포병 둘이 가까이
			for i in 2:
				foes.append(spawner.spawn_at(load(GUNNER), spot + Vector2(-160 + 320 * i, -180)))
		"surround":  # 에워싸기: 병사 넷이 모두 오른쪽 멀리에서
			for i in 4:
				foes.append(spawner.spawn_at(load(SOLDIER), spot + Vector2(520, -120 + 80 * i)))
		"m_ride":  # 만주 정예 (돌진·이어치기·화살 비)
			foes.append(spawner.spawn_at(load("res://data/enemies/elite_warrior.tres"), spot + Vector2(40, -300)))
		"m_slam":  # 만주 중갑 둘 (내려치기 화살 비)
			for i in 2:
				foes.append(spawner.spawn_at(load("res://data/enemies/heavy.tres"), spot + Vector2(-140 + 280 * i, -200)))
		"guard":
			for i in 3:
				foes.append(spawner.spawn_at(load(SOLDIER), spot + Vector2.UP.rotated(deg_to_rad(-50.0 + 50.0 * i)) * 280.0))
	for e in foes:
		e.target = player
		e.wave_number = 1
		e.difficulty_level = 2  # 어려움부터 켜지는 성질 (영웅 성장 맞서기)
		if mode == "dashend":
			e.move_speed = 0.0
		e.health.max = 999999
		e.health.current = 999999
	var guard := player.get_node_or_null("Guard") as PlayerGuard
	if mode == "guard":
		player.hero = player.hero.duplicate()  # 이 판 사본만: 막기 고리 셋 (순신 기본 0)
		player.hero.guard_charges = 3
		guard = PlayerGuard.attach(player)
		guard.refill()
	var guard_broken := 0
	var guard_last := guard.left if guard else 0
	if mode == "charge":
		caster.on_press(0, Time.get_ticks_usec() / 1_000_000.0)  # 손 떼지 않고 계속 모음
	elif mode != "dashend":
		caster.process_mode = Node.PROCESS_MODE_DISABLED
	var auto := player.get_node_or_null("AutoAttack")
	if auto and (mode == "dashend" or manchuria):
		auto.process_mode = Node.PROCESS_MODE_DISABLED  # 내닫아 치기·평타가 섞이지 않게
	var shots: Array[Image] = []
	var lines: PackedStringArray = []
	var draws := 0.0
	var t0 := Time.get_ticks_msec()
	var dash_next := t0 + 1500
	var was_busy := false
	var dashed := false
	while Time.get_ticks_msec() - t0 < int(seconds * 1000.0):
		player.health.current = player.health.max
		if mode == "dashend" and Time.get_ticks_msec() >= dash_next:
			dash_next += 3000
			player.global_position = spot  # 늘 같은 자리에서 내닫는다
			caster.dash_auto.walk.stacks = maxi(caster.dash_auto.walk.stacks, 1)
			caster.dash_auto.walk.k = 1.0
			player.request_dash(Vector2.LEFT)
			dashed = true
		elif mode != "dashend":
			player.global_position = spot
		await RenderingServer.frame_post_draw
		shots.append(_grab())
		draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		var busy := false
		for e in foes:
			busy = busy or (is_instance_valid(e) and e.attack != null and e.attack.state == EnemyAttack.State.WINDUP)
		var g := ""
		if guard and guard.left < guard_last:
			g = "g"
			guard_broken += guard_last - guard.left
		if guard:
			guard_last = guard.left
		lines.append("%d %s%s%s%s" % [Time.get_ticks_msec() - t0, "h" if _hurt > 0 else "", g, "w" if busy and not was_busy else "", "d" if dashed else ""])
		dashed = false
		was_busy = busy
		_hurt = 0
		await process_frame
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var f := FileAccess.open("%s/times.txt" % out, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	print("GROWTH_GIF mode=%s frames=%d hurt=%d guard_broken=%d draw_calls_avg=%.1f" % [mode, shots.size(), _hurt_total, guard_broken, draws / maxf(shots.size(), 1)])
	quit()


func _grab() -> Image:
	var img := root.get_texture().get_image()
	var c := (img.get_size() / 2 - CROP / 2).clamp(Vector2i.ZERO, img.get_size() - CROP)
	var r := img.get_region(Rect2i(c, CROP))
	r.resize(int(CROP.x * SCALE), int(CROP.y * SCALE), Image.INTERPOLATE_BILINEAR)
	r.convert(Image.FORMAT_RGBA8)
	return r


func _wait(sec: float) -> void:
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
