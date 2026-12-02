extends SceneTree
## 우두머리 간판 기술 장면의 그리기 비용 (규칙 12-02: 새 그림은 같은 장면 전후 그리기 호출·도형 수): 우두머리에게 간판 기술 하나를
## 시켜 예고 시작부터 4초(묶기 벽·늪·밀치기까지) 프레임마다 재어 평균·최대를 낸다. int에도 있는 API만 쓴다 (전·후를 같은 도구로).
## 장면: hook = 한산 갈고리(당기기), push = 만주 말 돌진+밀치기, wall = 경복궁 돌진(막아 두기 벽), mud = 초충도 혀(입 앞 늪), leap = 초충도 땅굴 솟기.
## 난이도 level(0·1·2): BossLevels가 있는 가지면 그 판으로 (없으면 무시).
## godot --path . --resolution 720x1280 -s res://tools/perf/boss_sig_cost.gd -- <장면> [level]
## 결과 줄: SIGCOST <장면> level <n> pick <있음|없음> frames <n> draws_avg <n> draws_max <n> prims_avg <n> prims_max <n>

const SCENES := {
	"hook": [&"hansan_1592", &"yi_sun_sin"],
	"push": [&"manchuria_395", &"gwanggaeto"],
	"wall": [&"gyeongbokgung_1433", &"sejong"],
	"mud": [&"chochungdo", &"shin_saimdang"],
	"leap": [&"chochungdo", &"shin_saimdang"],
}


func _initialize() -> void:
	_run()


func _pick(scene: String, pats: Array) -> EnemyAttackData:
	var fallback: EnemyAttackData = null
	for p: EnemyAttackData in pats:
		if p == null:
			continue
		match scene:
			"hook":
				if p.kind == EnemyAttackData.Kind.PULL:
					return p
			"push":
				if p.kind == EnemyAttackData.Kind.CHARGE and p.follow_up and p.follow_up.push_distance > 0.0:
					return p
				if p.kind == EnemyAttackData.Kind.CHARGE and fallback == null:
					fallback = p
			"wall":
				if p.kind == EnemyAttackData.Kind.CHARGE and p.get("path_walls"):
					return p
				if p.kind == EnemyAttackData.Kind.CHARGE and fallback == null:
					fallback = p
			"mud":
				if p.kind == EnemyAttackData.Kind.PULL and p.get("patch_at_mouth"):
					return p
				if p.kind == EnemyAttackData.Kind.PULL and fallback == null:
					fallback = p
			"leap":
				if p.get("leap"):
					return p
	return fallback


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var scene: String = a[0] if a.size() > 0 else "hook"
	var level := int(a[1]) if a.size() > 1 else 0
	var st: Array = SCENES[scene]
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, st[0], st[1])
	for i in 120:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.health.max = 100000
	player.health.current = 100000
	sp.difficulty_mode = level
	if ResourceLoader.exists("res://scripts/combat/boss_levels.gd"):
		sp.boss_data = load("res://scripts/combat/boss_levels.gd").apply(sp.boss_data, level)
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	var home := Vector2(0, -260)
	var hero := home + Vector2(60, 380)
	for i in 200:
		await process_frame
		if is_instance_valid(e):
			e.global_position = home
			if e.attack:
				e.attack.hold_left = 9.0
		player.global_position = hero
		player.health.current = 100000
	var all: Array = e.attack.patterns.duplicate()
	for ph in e.data.phases:
		if ph:
			all.append_array(ph.patterns)
	var pick := _pick(scene, all)
	if pick == null:
		print("SIGCOST %s level %d pick 없음" % [scene, level])
		quit()
		return
	e.attack.hold_left = 0.0
	e.attack.data = pick
	e.attack.state = EnemyAttack.State.READY
	e.attack.begin_windup(e.global_position, player)
	EnemyActions.on_windup(e)
	var rows: Array = []
	var t0 := Time.get_ticks_msec()
	var released := false
	while Time.get_ticks_msec() - t0 < 4000:
		await RenderingServer.frame_post_draw
		if is_instance_valid(e) and e.attack.state == EnemyAttack.State.READY and not e.attack.is_chaining():
			e.attack.hold_left = 9.0  # 한 번(이어치기 포함)만
			released = true
		if not released and is_instance_valid(e) and e.attack.state == EnemyAttack.State.WINDUP:
			player.global_position = hero
		player.health.current = 100000
		rows.append([RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	var d := 0.0
	var p := 0.0
	var dm := 0
	var pm := 0
	for r in rows:
		d += r[0]
		p += r[1]
		dm = maxi(dm, r[0])
		pm = maxi(pm, r[1])
	var n := maxi(rows.size(), 1)
	print("SIGCOST %s level %d pick 있음 frames %d draws_avg %.1f draws_max %d prims_avg %.0f prims_max %d" % [scene, level, rows.size(), d / n, dm, p / n, pm])
	quit()
