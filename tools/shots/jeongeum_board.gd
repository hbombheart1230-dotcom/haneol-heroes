extends SceneTree
## 세종 정음진 전후 한 줄 (메인 12-15 '가+나': 해시계와 헷갈리지 않게 청록·흰 글자, 어두운 원판 없이 얇은 고리).
## 실제 main 장면에서 정음진(tap)을 0단계·3단계(vfx_level 6)로 한 번씩 쓰고, 펼친 직후(0.6초)와 도는 중(2.0초)을 찍는다.
## 칸 (왼→오): 0단계 0.6초 · 0단계 2.0초 · 3단계 0.6초 · 3단계 2.0초. 같은 도구를 전·후 커밋에서 돌려 두 줄을 잇는다.
## 그리기 수: 쓰기 전 1초 평균(base)과 고리가 도는 3.5초 평균·최대를 DRAWS 줄로 낸다.
## godot --path . --resolution 720x1280 -s res://tools/shots/jeongeum_board.gd -- <출력 png>

const CROP_PX := 600  # 고리 가운데로 자르는 네모 (720 기준 px)
const LEVELS := [0, 6]
const SHOT_AT := [0.6, 2.0]
const LIFE := 3.5
const GAP := 5.0  # 고리(4초)가 다 사라질 때까지

var main: Node
var player: Player
var caster: SkillCaster


func _initialize() -> void:
	_run()


func _draws() -> int:
	return int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))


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
	spawner.active = false  # 새 적 없이
	var aa := player.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED  # 붉은 평타 획이 고리를 가리지 않게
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
			e.process_mode = Node.PROCESS_MODE_DISABLED  # 서 있기만 (공격 예고 없이)
	for i in 15:
		await physics_frame
	var shots: Array[Image] = []
	for lv in LEVELS:
		var def := caster.def_of(SkillCaster.Slot.TAP)
		def.vfx_level = lv
		var base := 0.0
		for i in 60:
			await process_frame
			base += _draws()
		base /= 60.0
		player.facing = Vector2.UP
		caster.aim.active = true
		caster.aim.dir = Vector2.UP
		caster.reset_cooldown(SkillCaster.Slot.TAP)
		var t0 := Time.get_ticks_msec() / 1000.0
		caster.cast(SkillCaster.Slot.TAP, 0.0)
		var sum := 0.0
		var n := 0
		var peak := 0
		var next := 0
		while Time.get_ticks_msec() / 1000.0 - t0 < LIFE:
			await process_frame
			var dc := _draws()
			sum += dc
			n += 1
			peak = maxi(peak, dc)
			if next < SHOT_AT.size() and Time.get_ticks_msec() / 1000.0 - t0 >= float(SHOT_AT[next]):
				await RenderingServer.frame_post_draw
				var img := root.get_texture().get_image()
				var vk := img.get_width() / 720.0
				var at := img.get_size() / 2.0
				var rings := get_nodes_in_group(OrbitGlyphs.GROUP)
				if not rings.is_empty():
					at = root.get_canvas_transform() * (rings[0] as Node2D).global_position * (img.get_width() / root.get_visible_rect().size.x)
				var side := int(CROP_PX * vk)
				var o := Vector2i(clampi(int(at.x) - side / 2, 0, img.get_width() - side), clampi(int(at.y) - side / 2, 0, img.get_height() - side))
				shots.append(img.get_region(Rect2i(o, Vector2i(side, side))))
				print("SHOT lv %d t %.1f" % [lv, SHOT_AT[next]])
				next += 1
		print("DRAWS lv %d base %.1f ring_mean %.1f ring_peak %d (+%.1f)" % [lv, base, sum / maxi(n, 1), peak, sum / maxi(n, 1) - base])
		while Time.get_ticks_msec() / 1000.0 - t0 < GAP:
			await process_frame
	var w := shots[0].get_width() / 2
	var h := shots[0].get_height() / 2
	var out := Image.create((w + 6) * shots.size(), h, false, shots[0].get_format())
	out.fill(Color.WHITE)
	for i in shots.size():
		shots[i].resize(w, h)
		out.blit_rect(shots[i], Rect2i(0, 0, w, h), Vector2i(i * (w + 6), 0))
	out.save_png(out_path)
	quit()
