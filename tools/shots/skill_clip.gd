extends SceneTree
## 기술 짧은 녹화 프레임 (12-15 Gemini 영상 분석용): 한산 무대, 영웅 앞 반원에 적 count명(멈춤)을 세우고
## 기술 칸 하나를 성장 단계 level로 0.4초에 한 번, 2.2초에 한 번 써서 seconds초 동안 프레임마다 화면 전체를 png로 남긴다.
## godot --path . --resolution 540x960 --fixed-fps 30 -s res://tools/shots/skill_clip.gd -- <tap|dash|counter|charge> <vfx_level> <out 폴더> [초=4] [적 수=6] [now = 짜인 연출 끔 / A = 해룡참 안 A / 그 밖 = 데이터 그대로 (D)] [영웅=yi_sun_sin|gwanggaeto|sejong|shin_saimdang]
## 결과: <out>/f_000.png … (30fps), ffmpeg로 mp4.

var stage_id: StringName = &"hansan_1592"
const SLOTS := {"tap": SkillCaster.Slot.TAP, "dash": SkillCaster.Slot.DASH, "charge": SkillCaster.Slot.CHARGE,
	"counter": SkillCaster.Slot.COUNTER}
const CASTS := [0.4, 2.2]


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var slot: SkillCaster.Slot = SLOTS[a[0]]
	var level := int(a[1])
	var out: String = a[2]
	var seconds := float(a[3]) if a.size() > 3 else 4.0
	var count := int(a[4]) if a.size() > 4 else 6
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	SkillGrowthData.top_open = true
	var hero := StringName(a[6]) if a.size() > 6 else &"yi_sun_sin"
	stage_id = {&"gwanggaeto": &"manchuria_395", &"sejong": &"gyeongbokgung_1433",
		&"shin_saimdang": &"chochungdo"}.get(hero, &"hansan_1592")
	var main: Node = await ShotStage.open(self, stage_id, hero)
	for i in 240:
		await process_frame
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	var caster := player.get_node("SkillCaster") as SkillCaster
	player.grant_invulnerability(9999.0)
	if spawner.waves:
		spawner.waves.phase = WaveRunner.Phase.BOSS
	spawner.active = false
	var aa := player.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED
	for c in spawner.get_children():
		if c is Enemy:
			c.queue_free()
	await process_frame
	seed(7)
	VfxRng.seed_for_test(7)
	var st: StageTheme = load("res://data/stages/%s.tres" % stage_id)
	var d: EnemyData = st.waves.waves[0].enemies[0] if st.waves else st.spawn_table[0]
	for i in count:
		var ang := -PI * 0.5 + lerpf(-1.2, 1.2, 0.5 if count <= 1 else float(i) / float(count - 1))
		var e := spawner.spawn_at(d, player.global_position + Vector2.from_angle(ang) * 210.0)
		if e:
			e.speed_mult = 0.0
			e.health.max = 99999
			e.health.current = 99999
	for i in 30:
		await process_frame
	caster.def_of(slot).vfx_level = level
	if a.size() > 5 and a[5] == "now" and "fx_beats" in caster.def_of(slot):  # 짜인 연출 끈 지금 그대로 (해룡참·울돌목)
		caster.def_of(slot).set("fx_beats", null)
	if a.size() > 5 and a[5] == "A" and caster.def_of(slot) is HaeryongSkill:  # 안 A: 용 크기 거의 고정, 커지는 얹기 끔 (beats_fx_board와 같음)
		var h := caster.def_of(slot) as HaeryongSkill
		h.dragon.size_by_stage = PackedFloat32Array([1.55, 1.6, 1.6, 1.65, 1.7])
		h.dragon.crests_from_stage = -1
		h.dragon.burst_from_stage = -1
		h.dragon.extra_by_stage = PackedInt32Array([0, 0, 0, 0, 0])
		var look := h.vfx_impact.stage_look
		if look and not look.a.is_empty():
			look.a[0].from_stage = 9
	var frames := int(seconds * 30.0)
	var next := 0
	for f in frames:
		var t := f / 30.0
		if next < CASTS.size() and t >= float(CASTS[next]):
			player.facing = Vector2.UP
			caster.aim.active = true
			caster.aim.dir = Vector2.UP
			caster.reset_cooldown(slot)
			caster.cast(slot, 1.0)
			next += 1
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/f_%03d.png" % [out, f])
	quit()
