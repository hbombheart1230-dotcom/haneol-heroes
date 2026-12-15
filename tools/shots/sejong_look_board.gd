extends SceneTree
## 세종 기술 모습 나란히 (사용자 12-15 "해시계인지 뭔지 비슷한 게 있는데"): 실제 main 장면에서 네 기술을 하나씩 (앞 것이
## 다 사라진 뒤) 쓰고 각자 잘 보이는 순간 한 장씩. 위 줄 0단계, 아래 줄 3단계 (vfx_level 6).
## 칸 순서 (왼→오): 1번 정음진(tap) · 2번 유성(dash) · 4번 성좌진(charge 1) · 3번 해시계 멈춤(counter).
## godot --path . --resolution 720x1280 -s res://tools/shots/sejong_look_board.gd -- <출력 png>

const CROP := Rect2i(0, 200, 720, 880)
const SLOTS := [[SkillCaster.Slot.TAP, 0.0, 0.7], [SkillCaster.Slot.DASH, 0.0, 0.45],
	[SkillCaster.Slot.CHARGE, 1.0, 0.9], [SkillCaster.Slot.COUNTER, 0.0, 0.5]]  # [칸, 충전, 찍는 시각]
const LEVELS := [0, 6]
const GAP := 4.5  # 앞 기술 그림이 다 사라질 때까지

var main: Node
var player: Player
var caster: SkillCaster


func _initialize() -> void:
	_run()


func _run() -> void:
	var out_path: String = OS.get_cmdline_user_args()[0]
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.stage_picked = true
	GameSettings.tutorial_done = true
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.hero_id = &"sejong"
	GameSettings.stage_id = &"gyeongbokgung_1433"
	GameSettings.tutorial_enabled = false
	GameSettings.story_enabled = false
	GameSettings.enemy_hp_bars = false
	GameSettings.save_settings()
	SkillGrowthData.top_open = true
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 200:
		await process_frame
		var pl := main.get_node_or_null("Player") as Player
		if pl and i == 1:
			pl.grant_invulnerability(9999.0)
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	player = main.get_node("Player") as Player
	caster = player.get_node("SkillCaster") as SkillCaster
	if spawner.waves:
		spawner.waves.phase = WaveRunner.Phase.BOSS
	player.grant_invulnerability(9999.0)
	var st: StageTheme = load("res://data/stages/gyeongbokgung_1433.tres")
	var d: EnemyData = st.waves.waves[0].enemies[0] if st.waves else st.spawn_table[0]
	for i in 10:
		var at := player.global_position + (Vector2.from_angle(TAU * i / 6.0) * 140.0 if i < 6 else Vector2((i - 7.5) * 70.0, -260.0))
		var e := spawner.spawn_at(d, at)
		if e:
			e.speed_mult = 0.0
			e.health.max = 9999999
			e.health.current = 9999999
	for i in 15:
		await physics_frame
	var shots: Array[Image] = []
	for lv in LEVELS:
		for s in SLOTS:
			var def := caster.def_of(s[0])
			def.vfx_level = lv
			player.facing = Vector2.UP
			caster.aim.active = true
			caster.aim.dir = Vector2.UP
			caster.reset_cooldown(s[0])
			var t0 := Time.get_ticks_msec() / 1000.0
			caster.cast(s[0], s[1])
			while Time.get_ticks_msec() / 1000.0 - t0 < float(s[2]):
				await process_frame
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			var vk := img.get_width() / 720.0
			shots.append(img.get_region(Rect2i(Vector2i(Vector2(CROP.position) * vk), Vector2i(Vector2(CROP.size) * vk))))
			print("SHOT lv %d slot %s" % [lv, SkillCaster.Slot.keys()[s[0]]])
			while Time.get_ticks_msec() / 1000.0 - t0 < GAP:
				await process_frame
	var w := shots[0].get_width() / 2
	var h := shots[0].get_height() / 2
	var out := Image.create((w + 6) * 4, (h + 6) * 2, false, shots[0].get_format())
	out.fill(Color.WHITE)
	for i in shots.size():
		shots[i].resize(w, h)
		out.blit_rect(shots[i], Rect2i(0, 0, w, h), Vector2i((i % 4) * (w + 6), (i / 4) * (h + 6)))
	out.save_png(out_path)
	quit()
