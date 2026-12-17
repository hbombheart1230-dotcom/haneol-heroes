extends SceneTree
## 불려 온 영웅 나타남·물러감 촬영 + 그리기 비용 (모습 시험 12-16, AllyHeroLook): 진짜 전장에 적 몇을 세우고 주인 영웅을 불러
## 나타남(1.1초) → 곧바로 물러가게 해 물러감까지 2프레임마다 찍는다. mode: on = 지금 모습, proto = 시험(ally_look) 켬.
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/shots/ally_summon_shot.gd -- <출력 폴더> <stage> <hero> <주인 영웅> <on|proto>
## 결과 줄: ALLYSUMMON <주인> <mode> idle_avg <n> busy_avg <n> busy_max <n> frames <n>, 프레임 <출력>/summon_<mode>/f_###.png + times.txt

const STAY := 1.1


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var stage := StringName(a[1] if a.size() > 1 else "hansan_1592")
	var hero := StringName(a[2] if a.size() > 2 else "yi_sun_sin")
	var home := StringName(a[3] if a.size() > 3 else "gwanggaeto")
	var mode: String = a[4] if a.size() > 4 else "on"
	if mode == "old":  # 시험 스위치 '아군 효과' 지금 (12-17 영웅 색 붓 고리·빛 전: 금빛 고리 + 연기 덩어리)
		AllyFxData.get_default().on = false
	(load("res://data/vfx/ally/look/summon.tres") as AllyLookData).on = mode == "proto"
	Engine.max_physics_steps_per_frame = 1
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, stage, hero)
	for i in 330:  # 첫 물결 띠가 걷힐 때까지
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.active = false
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	var aa := player.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED
	var st: StageTheme = load("res://data/stages/%s.tres" % stage)
	var ed: EnemyData = st.waves.waves[0].enemies[0] if st.waves else st.spawn_table[0]
	for q in [Vector2(-160, -420), Vector2(40, -460), Vector2(200, -400)]:
		var e := sp.spawn_at(ed, player.global_position + q)
		if e:
			e.speed_mult = 0.0
			e.health.max = 99999
			e.health.current = 99999
	var idle: Array = []
	for i in 30:
		await RenderingServer.frame_post_draw
		idle.append(_calls())
	var btn: HomeSummonButton = main.hud.summon_button if main.hud else null
	if btn and not btn._begun:
		btn.begin()
	btn.rules.home = load("res://data/heroes/%s.tres" % home) as HeroData
	btn.rules.entry = btn.rules.data.entry_for(home)
	btn.offered = true
	btn.rules.charges = maxi(btn.rules.charges, 1)
	btn.summon()
	if btn.ally:
		btn.ally._skills_done = 99  # 모습만 비교: 부르기 기술은 빼고 (번개가 몸을 덮는다)
	var dir := out.path_join("summon_%s" % mode)
	DirAccess.make_dir_recursive_absolute(dir)
	var busy: Array = []
	var times := PackedStringArray()
	var f := 0
	var shot := 0
	var total := int((STAY + btn.data.ally_exit_time + 0.6) * 60.0)
	while f < total:
		await RenderingServer.frame_post_draw
		if f == int(STAY * 60.0) and btn.ally and is_instance_valid(btn.ally):
			btn.ally._left = 0.0  # 곧바로 물러가게 (다음 틱에 _leave)
		busy.append(_calls())
		if f % 2 == 0:
			root.get_texture().get_image().save_png(dir.path_join("f_%03d.png" % shot))
			times.append("%d t %.2f" % [shot, f / 60.0])
			shot += 1
		f += 1
	var fl := FileAccess.open(dir.path_join("times.txt"), FileAccess.WRITE)
	fl.store_string("\n".join(times))
	fl.close()
	var s := 0.0
	var m := 0.0
	for r: float in busy:
		s += r
		m = maxf(m, r)
	var si := 0.0
	for r: float in idle:
		si += r
	print("ALLYSUMMON %s %s idle_avg %.1f busy_avg %.1f busy_max %d frames %d" % [home, mode, si / idle.size(), s / busy.size(), int(m), busy.size()])
	quit()


func _calls() -> float:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
