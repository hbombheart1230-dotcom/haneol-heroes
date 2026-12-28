extends SceneTree
## 강화 단계별 기술 모습 나란히: 실제 main 장면에서 기술의 vfx_level을 바꿔 가며 같은 자리·같은 시각에 찍는다.
## 칸 = 단계들 (예: 0,3,6 = 기본/중간/최대), 영웅 둘레에 잡몹 8마리 (움직이지 않음).
## godot --path . --resolution 720x1280 -s res://tools/shots/growth_shot.gd -- <영웅 id> <칸 tap|dash|charge|counter> <단계들 0,3,6 또는 0+3+6> <시각 초> <출력 png>
## 단계마다 그리는 양(최대 draw call·도형·물체·노드)을 COUNT 줄로 찍고 <출력>_counts.txt에도 쓴다. HH_LOOK_OFF=1 = 3·4단계 모양 끔(전후 비교).
## 9 = 4단계 (top_open을 연다), 기다리는 동안도 무적 (느린 클라우드 러너).

const CROP := Rect2i(0, 240, 720, 800)

var main: Node
var player: Player
var caster: SkillCaster
var spawner: EnemySpawner


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var hero := args[0]
	var slot := {"tap": SkillCaster.Slot.TAP, "dash": SkillCaster.Slot.DASH, "charge": SkillCaster.Slot.CHARGE,
		"counter": SkillCaster.Slot.COUNTER}[args[1]] as SkillCaster.Slot
	var levels := args[2].replace("+", ",").split(",")  # 클라우드 촬영 입력은 쉼표를 막아 + 도 받는다
	var at := float(args[3])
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
	SkillGrowthData.top_open = true  # 9 = 4단계 (판에서는 많이 깬 영웅만 열림)
	if args[2].contains("w"):  # wN 칸이 있으면
		SkillGrowthData.mode = -1  # 가장 어려운 쪽: 넓게 4장까지 (wN)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 200:
		await process_frame
		var p := main.get_node_or_null("Player") as Player
		if p:
			p.grant_invulnerability(9999.0)  # 느린 클라우드 러너: 기다리는 동안 죽지 않게
	spawner = main.get_node("EnemySpawner") as EnemySpawner
	player = main.get_node("Player") as Player
	caster = player.get_node("SkillCaster") as SkillCaster
	if spawner.waves:
		spawner.waves.phase = WaveRunner.Phase.BOSS
	player.grant_invulnerability(9999.0)
	SkillGrowthData.top_open = true  # 판 시작(GrowthApply)이 다시 닫았을 수 있어 한 번 더
	var def := caster.def_of(slot)
	var shots: Array[Image] = []
	var counts: PackedStringArray = []
	if OS.get_environment("HH_RAMP_OFF") == "1":  # 전후 비교: 영웅 색 띠(VfxRamp) 끔 (예전 모습)
		for dir in ["res://data/vfx/skill/", "res://data/vfx/stage_look/"]:
			for f in DirAccess.get_files_at(dir):
				var d := load(dir + f.trim_suffix(".remap")) as SkillVfxData if f.trim_suffix(".remap").ends_with(".tres") else null
				if d:
					d.ramp = null
	var look_off := OS.get_environment("HH_LOOK_OFF") == "1"  # 전후 비교: 3·4단계 모양 끔 (예전 모습)
	if look_off:
		for h in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
			(load("res://data/feel/stage_look/%s.tres" % h) as SkillStageLook).pick = SkillStageLook.Pick.OFF
	for lv in levels:
		_ring(8)
		for i in 20:
			await physics_frame
		def.vfx_level = SkillRows.level_for(int(lv.substr(1)), 0) if lv.begins_with("w") else int(lv)  # wN = 넓게 N장 (패 없는 많이), 숫자 = 모습 값 그대로
		var aim_dir := Vector2.RIGHT if args.size() > 5 and args[5] == "side" else Vector2.UP  # 6번째 인자 side: 옆으로 쏜다 (칼바람 옆 폭 확인)
		player.facing = aim_dir
		caster.aim.active = true
		caster.aim.dir = aim_dir
		caster.reset_cooldown(slot)
		var t0 := Time.get_ticks_msec() / 1000.0
		caster.cast(slot, 1.0)
		var peak := {"draw": 0, "prim": 0, "obj": 0, "nodes": 0}
		while Time.get_ticks_msec() / 1000.0 - t0 < at:
			await process_frame
			_peak(peak)
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var vk := img.get_width() / 720.0
		shots.append(img.get_region(Rect2i(Vector2i(Vector2(CROP.position) * vk), Vector2i(Vector2(CROP.size) * vk))))
		for k in 150:  # 다음 칸 전에 효과가 다 사라지게
			await process_frame
			if k < 90:
				_peak(peak)
		var line := "COUNT %s %s lv=%s draw_max=%d prim_max=%d obj_max=%d nodes_max=%d look=%s ramp=%s" % [hero, args[1], lv,
			peak["draw"], peak["prim"], peak["obj"], peak["nodes"], "off" if look_off else "on",
			"off" if OS.get_environment("HH_RAMP_OFF") == "1" else "on"]
		print(line)
		counts.append(line)
	var w := shots[0].get_width()
	var h := shots[0].get_height()
	var out := Image.create((w + 8) * shots.size(), h, false, shots[0].get_format())
	out.fill(Color.WHITE)
	for i in shots.size():
		out.blit_rect(shots[i], Rect2i(0, 0, w, h), Vector2i(i * (w + 8), 0))
	out.save_png(args[4])
	var cf := FileAccess.open(args[4].get_basename() + "_counts.txt", FileAccess.WRITE)
	if cf:
		cf.store_string("
".join(counts) + "
")
	quit()


## 기술이 터진 뒤 가장 많이 그린 프레임 (그리는 양 규칙 2026-12-02: draw call·도형·물체·노드).
func _peak(p: Dictionary) -> void:
	p["draw"] = maxi(p["draw"], int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	p["prim"] = maxi(p["prim"], int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	p["obj"] = maxi(p["obj"], int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)))
	p["nodes"] = maxi(p["nodes"], int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))


## 영웅 둘레 n마리 (살아 있는 적이 n보다 적으면 채운다, 체력 넉넉히).
func _ring(n: int) -> void:
	var alive := 0
	for c in spawner.get_children():
		if c is Enemy and not (c as Enemy).health.is_dead():
			alive += 1
	var st: StageTheme = load("res://data/stages/%s.tres" % GameSettings.stage_id)
	var d: EnemyData = st.waves.waves[0].enemies[0] if st.waves else st.spawn_table[0]
	for i in maxi(n - alive, 0):
		var e := spawner.spawn_at(d, player.global_position + Vector2.from_angle(TAU * i / n) * 170.0)
		if e:
			e.speed_mult = 0.0
			e.health.max = 99999
			e.health.current = 99999
