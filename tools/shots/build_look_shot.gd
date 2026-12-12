extends SceneTree
## 대장 앞 빌드 모습 띠 (보고용, docs/research/upgrade_cards_12-13.md): 실제 main 장면에서 영웅에 경지·패를 입히고
## (대장 바로와 같은 길, BossRush.grow) 기술 1~4번을 하나씩 잡몹 무리에 써서 각 기술의 한 순간을 4칸 띠로.
## 같은 영웅의 다른 빌드(무작위·갈래 몰기)를 나란히 놓고 판 끝 모습이 갈리는지 본다.
## godot --path . --resolution 720x1280 -s res://tools/shots/build_look_shot.gd -- <영웅 id> <경지> <패 JSON 파일> <출력 png> [제목]

const SLOTS := [["tap", SkillCaster.Slot.TAP, 0.0, 0.3], ["dash", SkillCaster.Slot.DASH, 0.0, 0.3],
	["charge", SkillCaster.Slot.CHARGE, 1.0, 0.45], ["counter", SkillCaster.Slot.COUNTER, 0.0, 0.3]]
const CROP := Rect2i(0, 160, 720, 960)
const STAGES := {"yi_sun_sin": &"hansan_1592", "gwanggaeto": &"manchuria_395", "sejong": &"gyeongbokgung_1433",
	"shin_saimdang": &"chochungdo"}

var main: Node


func _initialize() -> void:
	_run()


func _settings(hero: String) -> void:
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.stage_picked = true
	GameSettings.tutorial_done = true
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.hero_id = StringName(hero)
	GameSettings.stage_id = STAGES[hero]
	GameSettings.tutorial_enabled = false
	GameSettings.story_enabled = false
	GameSettings.enemy_hp_bars = false
	GameSettings.save_settings()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var hero := args[0]
	var stacks: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[2]))
	_settings(hero)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 200:
		await process_frame
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	var caster := player.get_node("SkillCaster") as SkillCaster
	if spawner.waves:
		spawner.waves.phase = WaveRunner.Phase.BOSS
	player.grant_invulnerability(9999.0)
	SkillGrowthData.mode = 0  # 보통
	BossRush.grow(main.progress, main.build, {"level": int(args[1]), "stacks": stacks})
	for i in 30:
		await process_frame
	if main.seal_choice and main.is_choosing():
		main.seal_choice.visible = false
	var st: StageTheme = load("res://data/stages/%s.tres" % STAGES[hero])
	var d: EnemyData = st.waves.waves[0].enemies[0] if st.waves else st.spawn_table[0]
	var shots: Array[Image] = []
	for row: Array in SLOTS:
		for e in spawner.get_children():
			if e is Enemy:
				e.free()
		for i in 12:  # 둘레 6 + 앞쪽 6
			var at := player.global_position + (Vector2.from_angle(TAU * i / 6.0) * 150.0 if i < 6 else Vector2((i - 8.5) * 80.0, -300.0))
			var e := spawner.spawn_at(d, at)
			if e:
				e.speed_mult = 0.0
				e.health.max = 999999
				e.health.current = 999999
		for i in 20:
			await physics_frame
		player.facing = Vector2.UP
		caster.aim.active = true
		caster.aim.dir = Vector2.UP
		caster.reset_cooldown(row[1])
		if row[1] == SkillCaster.Slot.COUNTER:
			caster.open_counter(1.0)
		var t0 := Time.get_ticks_msec() / 1000.0
		caster.cast(row[1], row[2])
		while Time.get_ticks_msec() / 1000.0 - t0 < float(row[3]):
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var vk := img.get_width() / 720.0
		shots.append(img.get_region(Rect2i(Vector2i(Vector2(CROP.position) * vk), Vector2i(Vector2(CROP.size) * vk))))
		for i in 90:
			await process_frame
	var w := shots[0].get_width() / 2
	var h := shots[0].get_height() / 2
	var out := Image.create((w + 6) * 4, h, false, shots[0].get_format())
	out.fill(Color.WHITE)
	for i in shots.size():
		shots[i].resize(w, h)
		out.blit_rect(shots[i], Rect2i(0, 0, w, h), Vector2i(i * (w + 6), 0))
	out.save_png(args[3])
	quit()
