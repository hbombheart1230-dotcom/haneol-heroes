extends SceneTree
## 원거리 반격이 보이나 (메인 12-07 "원거리 반격 안 보여", 조사용 — 합치지 않음): 실제 main, 폰 세로 화면 전체를
## 330 너비로 줄여 프레임마다 찍는다 → <폴더>/f_000.png… + times.txt → frames_to_gif.py.
## 장면: 가까운 적 3 (120px 안팎) + 먼 적 3 (위쪽 420~500px). 공격한 적(공격 예고 중) = near면 가까운 적, far면 먼 적.
## 반격 전 lead초 동안 평상 화면을 찍고 반격 → 끝까지. 반격 뒤 그리기 호출 평균·최대를 "SKILL draws"로,
## 영웅 화면 자리·반격 중심 거리를 "CTR" 줄로 낸다.
## godot --path . --resolution 720x1280 -s res://tools/shots/counter_look_gif.gd -- <영웅 id> <near|far> <게임 초> <출력 폴더> [시간 배율=0.5] [lead=0.3]

const OUT_W := 330

var main: Node
var player: Player
var caster: SkillCaster
var spawner: EnemySpawner


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var hero := args[0]
	var far := args[1] == "far"
	var seconds := float(args[2])
	var out := args[3]
	var scale := float(args[4]) if args.size() > 4 else 0.5
	var lead := float(args[5]) if args.size() > 5 else 0.3
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.stage_picked = true
	GameSettings.tutorial_done = true
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.hero_id = StringName(hero)
	GameSettings.stage_id = {"yi_sun_sin": &"hansan_1592", "gwanggaeto": &"manchuria_395", "sejong": &"gyeongbokgung_1433",
		"shin_saimdang": &"chochungdo"}[hero]
	GameSettings.tutorial_enabled = false
	GameSettings.story_enabled = false
	GameSettings.enemy_hp_bars = false
	GameSettings.save_settings()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 200:
		await process_frame
		var p := main.get_node_or_null("Player") as Player
		if p:
			p.grant_invulnerability(9999.0)
	spawner = main.get_node("EnemySpawner") as EnemySpawner
	player = main.get_node("Player") as Player
	caster = player.get_node("SkillCaster") as SkillCaster
	if spawner.waves:
		spawner.waves.phase = WaveRunner.Phase.BOSS
	player.grant_invulnerability(9999.0)
	spawner.active = false
	for c in spawner.get_children():
		if c is Enemy:
			c.free()
	seed(7)
	VfxRng.seed_for_test(7)
	var foes := _place()
	for i in 30:
		await physics_frame
	player.facing = Vector2.UP
	caster.reset_cooldown(SkillCaster.Slot.COUNTER)
	Engine.time_scale = scale
	var attacker: Enemy = null
	if foes.size() >= 6:
		attacker = foes[3] if far else foes[0]
	var t := 0.0
	var cast_done := false
	var lines: PackedStringArray = []
	var i := 0
	var draws := 0.0
	var peak := 0
	var n_draw := 0
	while t < seconds + lead:
		if not cast_done and t >= lead:
			cast_done = true
			if is_instance_valid(attacker) and attacker.attack:
				attacker.attack.state = EnemyAttack.State.WINDUP
			var ctx := caster._context()
			var aim := SkillAim.point(ctx, true) if SkillAim.enabled(ctx) else player.global_position
			caster.cast(SkillCaster.Slot.COUNTER, 1.0)
			var cam := player.get_viewport().get_canvas_transform()
			print("CTR hero %s screen %s center %s dist %.0f" % [hero, cam * player.global_position, cam * aim,
				player.global_position.distance_to(aim)])
		await RenderingServer.frame_post_draw
		var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		if cast_done:
			draws += dc
			peak = maxi(peak, dc)
			n_draw += 1
		var img := root.get_texture().get_image()
		img.resize(OUT_W, roundi(OUT_W * float(img.get_height()) / img.get_width()), Image.INTERPOLATE_LANCZOS)
		img.save_png("%s/f_%03d.png" % [out, i])
		lines.append("%d" % roundi(t * 1000.0))
		i += 1
		await process_frame
		t += root.get_process_delta_time()
	Engine.time_scale = 1.0
	print("SKILL draws %.1f max %d frames %d" % [draws / maxf(n_draw, 1.0), peak, n_draw])
	var f := FileAccess.open("%s/times.txt" % out, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	quit()


## 가까운 3 (0..2) + 먼 3 (3..5). 멈춰 세움, 체력 넉넉히.
func _place() -> Array[Enemy]:
	var st: StageTheme = load("res://data/stages/%s.tres" % GameSettings.stage_id)
	var d: EnemyData = st.waves.waves[0].enemies[0] if st.waves else st.spawn_table[0]
	var spots := [Vector2(-80, -95), Vector2(115, 20), Vector2(-60, 110),
		Vector2(40, -470), Vector2(-170, -420), Vector2(190, -500)]
	var res: Array[Enemy] = []
	for s in spots:
		var e := spawner.spawn_at(d, player.global_position + (s as Vector2))
		if e:
			e.speed_mult = 0.0
			e.health.max = 99999
			e.health.current = 99999
			res.append(e)
	return res
