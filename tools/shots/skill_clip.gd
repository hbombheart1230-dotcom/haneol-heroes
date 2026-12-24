extends SceneTree
## 기술 짧은 녹화 프레임 (12-15 Gemini 영상 분석용): 한산 무대, 영웅 앞 반원에 적 count명(멈춤)을 세우고
## 기술 칸 하나를 성장 단계 level로 0.4초에 한 번, 2.2초에 한 번 써서 seconds초 동안 프레임마다 화면 전체를 png로 남긴다.
## godot --path . --resolution 540x960 --fixed-fps 30 -s res://tools/shots/skill_clip.gd -- <tap|dash|counter|charge> <vfx_level> <out 폴더> [초=4] [적 수=6] [now = 짜인 연출 끔 / A = 해룡참 안 A / 그 밖 = 데이터 그대로 (D)] [영웅=yi_sun_sin|gwanggaeto]
## 결과: <out>/f_000.png … (30fps), ffmpeg로 mp4.
## 무대: 광개토 = 만주, 세종 = 경복궁, 그 밖 = 한산 (HH_CLIP_STAGE=<무대 id>로 바꿈). HH_TOGGLES=id=차례,id=차례 = 시험 스위치 고름
## HH_CLIP_FPS=60 (--fixed-fps 60과 함께) = 초를 60칸으로, HH_CLIP_ONCE=1 = 0.4초에 한 번만 씀.
## (TestToggles.force, 예: boss_speed=1 → 대장 빠르게). HH_CLIP_LIVE=1 = 적이 움직이고 침 (가까운 예고 찍기). HH_CLIP_COST=1 = 끝에 그리기 호출·처리 시간. HH_CLIP_MODE=1 = 어려움 (보통은 모습 3단계가 끝, 4단계 보려면 1). HH_CLIP_DASH=<px> = dash 칸은 쓰기 직전 영웅을 그만큼 앞(위)으로
## 옮기고 내닫기 시작을 옛 자리로 (적 반원을 가로지른 내닫기 길, 벽력돌파처럼 지나온 길 기술). 한 번에 하나씩 돌린다 (여럿을 같이 돌리면 영웅·무대가 섞여 찍힘, 바닥 색으로 확인).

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
	stage_id = &"manchuria_395" if hero == &"gwanggaeto" else (&"gyeongbokgung_1433" if hero == &"sejong" else &"hansan_1592")
	if OS.get_environment("HH_CLIP_STAGE") != "":
		stage_id = StringName(OS.get_environment("HH_CLIP_STAGE"))
	for pair in OS.get_environment("HH_TOGGLES").split(",", false):
		var kv := pair.split("=")
		if kv.size() == 2 and not TestToggles.force(StringName(kv[0]), int(kv[1])):
			push_error("HH_TOGGLES: 모르는 스위치 " + pair)
	FightRng.seed_run(7)  # 판 고르기(구역·땅·동료 등장)도 같은 씨앗으로 — 전후 비교 사진이 같은 장면이 되게 (12-16)
	var main: Node = await ShotStage.open(self, stage_id, hero)
	for i in 240:
		await process_frame
	SkillGrowthData.top_open = true  # 판 시작(GrowthApply)이 닫아 L9가 3단계로 찍혔다 (12-17) — 4단계 열고 찍는다
	if OS.get_environment("HH_CLIP_MODE") != "":  # 난이도 (0 보통 = 모습 3단계까지, 1 어려움·2 지옥 = 4단계, max_stage_by_mode)
		SkillGrowthData.mode = int(OS.get_environment("HH_CLIP_MODE"))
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
	FightRng.seed_run(7)
	VfxRng.seed_for_test(7)
	var st: StageTheme = load("res://data/stages/%s.tres" % stage_id)
	var d: EnemyData = st.waves.waves[0].enemies[0] if st.waves else st.spawn_table[0]
	for i in count:
		var ang := -PI * 0.5 + lerpf(-1.2, 1.2, 0.5 if count <= 1 else float(i) / float(count - 1))
		var e := spawner.spawn_at(d, player.global_position + Vector2.from_angle(ang) * 210.0)
		if e:
			e.speed_mult = 1.0 if OS.get_environment("HH_CLIP_LIVE") != "" else 0.0  # 1 = 적이 움직이고 친다 (예고 띠 찍기)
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
	var fps := float(OS.get_environment("HH_CLIP_FPS")) if OS.get_environment("HH_CLIP_FPS") != "" else 30.0  # --fixed-fps와 같게 (60 = 1/4 영상용)
	var casts: Array = [CASTS[0]] if OS.get_environment("HH_CLIP_ONCE") != "" else CASTS  # 한 번만 (성좌진처럼 긴 기술)
	var frames := int(seconds * fps)
	var next := 0
	var cost := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])  # 그리기 호출 최대·합, 처리 ms 최대·합 (HH_CLIP_COST=1이면 끝에 적음)
	for f in frames:
		var t := f / fps
		if next < casts.size() and t >= float(casts[next]):
			player.facing = Vector2.UP
			caster.aim.active = true
			caster.aim.dir = Vector2.UP
			caster.reset_cooldown(slot)
			var jump := float(OS.get_environment("HH_CLIP_DASH")) if OS.get_environment("HH_CLIP_DASH") != "" else 0.0
			if slot == SkillCaster.Slot.DASH and jump > 0.0:
				player._dash_start_pos = player.global_position
				player._since_dash_start = 0.0
				player.global_position += Vector2.UP * jump
			caster.cast(slot, 1.0)
			next += 1
		await RenderingServer.frame_post_draw
		var dc := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		var ms := (Performance.get_monitor(Performance.TIME_PROCESS) + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0
		cost[0] = maxf(cost[0], dc); cost[1] += dc; cost[2] = maxf(cost[2], ms); cost[3] += ms
		root.get_texture().get_image().save_png("%s/f_%03d.png" % [out, f])
	if OS.get_environment("HH_CLIP_COST") != "":
		print("[cost] draws max=%d mean=%.0f | process+physics ms max=%.2f mean=%.2f" % [cost[0], cost[1] / frames, cost[2], cost[3] / frames])
	quit()

