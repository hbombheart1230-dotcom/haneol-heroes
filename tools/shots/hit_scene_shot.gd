extends SceneTree
## 맞음 충격 전/후 (그림 검사가 '장면 없음'을 걸지 않게): 실제 main에서 영웅 둘레 적 6마리에 1·2·3타 충격을 한 순간 멈춰 찍는다.
## 같은 씨앗·같은 자리라 두 가지에서 같은 장면. 기술은 쓰지 않는다 (충격만 보이게).
## godot --path . --resolution 720x1280 -s res://tools/shots/hit_scene_shot.gd -- <영웅 id> <출력 png> [나이 초=0.06]

const STAGE := {"yi_sun_sin": &"hansan_1592", "gwanggaeto": &"manchuria_395", "sejong": &"gyeongbokgung_1433",
	"shin_saimdang": &"chochungdo"}
const CROP := Rect2i(110, 380, 500, 520)


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var hero := args[0]
	var age := float(args[2]) if args.size() > 2 else 0.06
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.stage_picked = true
	GameSettings.tutorial_done = true
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.seen_stories = PackedStringArray(STAGE.keys())
	GameSettings.hero_id = StringName(hero)
	GameSettings.stage_id = STAGE[hero]
	GameSettings.tutorial_enabled = false
	GameSettings.story_enabled = false
	GameSettings.enemy_hp_bars = false
	GameSettings.save_settings()
	FightRng._rng.seed = 5  # 항아리 자리가 실행마다 같게
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 200:
		await process_frame
		var p := main.get_node_or_null("Player") as Player
		if p:
			p.grant_invulnerability(9999.0)
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	if spawner.waves:
		spawner.waves.phase = WaveRunner.Phase.BOSS
	spawner.active = false
	for c in spawner.get_children():
		if c is Enemy:
			c.queue_free()
	await process_frame
	seed(7)
	VfxRng.seed_for_test(7)
	var st: StageTheme = load("res://data/stages/%s.tres" % GameSettings.stage_id)
	var d: EnemyData = st.waves.waves[0].enemies[0] if st.waves else st.spawn_table[0]
	var foes: Array[Enemy] = []
	for i in 6:
		var e := spawner.spawn_at(d, player.global_position + Vector2.from_angle(TAU * i / 6.0 + 0.3) * 150.0)
		if e:
			e.speed_mult = 0.0
			e.health.max = 99999
			e.health.current = 99999
			foes.append(e)
	for i in 30:
		await physics_frame
	var hd: HeroData = load("res://data/heroes/%s.tres" % hero)
	var col := hd.attack.swing_color
	col.a = 1.0
	var layer := HitImpact.layer()
	if layer == null:
		push_error("hit_scene_shot: 충격 층 없음")
		quit(1)
		return
	for i in foes.size():
		var e := foes[i]
		var at := HitImpact.contact_point(e, player.global_position)
		layer.add(at, (e.global_position - player.global_position).normalized(), [1, 2, 3][i % 3], col, hd.impact_style)
	layer.set_process(false)  # 프레임 시간이 길어 저절로 사라지지 않게 직접 나이를 먹인다
	layer._process(age)
	paused = true  # 적·영웅 움직임 멈춤 (그리기는 계속)
	for k in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var vk := img.get_width() / 720.0
	img.get_region(Rect2i(Vector2i(Vector2(CROP.position) * vk), Vector2i(Vector2(CROP.size) * vk))).save_png(args[1])
	quit()
