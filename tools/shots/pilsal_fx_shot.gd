extends SceneTree
## 효과 자연스러움 연구 (12-13) 촬영 + 그리기 비용: 겹 쌓기·필살 확대·빛 번짐 켬/끔을 같은 장면에서.
## boss = 한산 와키자카 필살(큰 박자)을 곧바로 걸어 마지막 칼이 치는 순간 앞 0.5초 ~ 뒤 2.5초 (확대·빛만 — 와키 그림은 그대로),
## tap·dash·charge·counter = 한산 순신 기술 하나 (SkillCaster.cast, 4번은 다 모아 1.0 = 영웅 필살 확대), whirl = 해룡참 · 소용돌이 형.
##   기술 장면은 앞에 왜군 8명을 얼려 세우고, 놓은 순간 앞 0.3초 ~ 뒤 1.5초.
## godot --path . --resolution 330x587 -s res://tools/shots/pilsal_fx_shot.gd -- <출력 폴더> <장면> <순신 효과 layers|now> <확대 on|off> <빛 off|hdr|ldr> [frames(0=안 찍음)]
## 결과 줄: PILSALFX <장면> layers <on|off> cam <on|off> bloom <..> idle_avg <n> idle_max <n> busy_avg <n> busy_max <n> busy_frames <n>
##   prims_busy_avg <n> zoom_played <n> zoom_skipped <n> zoom_max <n> strike_frame <n>
## frames > 0이면 <출력 폴더>/<장면>_<겹>_<확대>_<빛>/f_###.png + times.txt 를 2프레임마다. 로컬은 --fixed-fps 60을 붙인다.

const BOSS := "res://data/enemies/waegun_commander.tres"
const GATE := "res://data/vfx/skill/yi_layers/gate.tres"
const SOLDIER := "res://data/enemies/waegun_soldier.tres"
const SLOTS := {"tap": SkillCaster.Slot.TAP, "dash": SkillCaster.Slot.DASH, "charge": SkillCaster.Slot.CHARGE,
	"counter": SkillCaster.Slot.COUNTER, "whirl": SkillCaster.Slot.TAP}


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var scene: String = a[1] if a.size() > 1 else "boss"
	var layers: String = a[2] if a.size() > 2 else "layers"
	var cam: String = a[3] if a.size() > 3 else "on"
	var bloom: String = a[4] if a.size() > 4 else "off"
	var shots := int(a[5]) if a.size() > 5 else 0
	Engine.max_physics_steps_per_frame = 1  # 느린 러너에서도 한 프레임 = 물리 한 걸음
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	(load(GATE) as VfxStackGate).on = layers != "now"
	PilsalCam.data().enabled = cam == "on"
	var main: Node = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	if bloom != "off":
		var bd := (load(Bloom.PATH) as BloomData).duplicate() as BloomData
		bd.enabled = true
		bd.hdr_2d = bloom == "hdr"
		if bloom == "ldr":
			bd.environment = bd.environment.duplicate()
			bd.environment.glow_hdr_threshold = 0.85
		Bloom.attach(main, bd)
	for i in 120:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(99999.0)
	var boss: Enemy = null
	var beat: BossBigBeat = null
	if scene == "boss":
		var d := ResourceLoader.load(BOSS, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData
		d.attack_fx = load("res://data/vfx/enemy/waki_fx.tres")  # 깊이 새로 읽은 데이터도 같은 벌 (겹 스위치가 닿게)
		if OS.get_environment("HH_STAGED") != "":  # 단계적 5겹 시제품 (StagedFxProto, 12-14): W·S1·S2
			StagedFxProto.apply(OS.get_environment("HH_STAGED"))
		sp.boss_data = d
		sp.waves.phase = WaveRunner.Phase.BOSS
		sp.active = true
		boss = sp.spawn_boss()
		beat = BossBigBeat.of(boss)
	elif SLOTS.has(scene):
		var sd := load(SOLDIER) as EnemyData
		for q in [Vector2(0, 0), Vector2(-90, 30), Vector2(90, 20), Vector2(-40, -80), Vector2(60, -70), Vector2(-150, -40),
				Vector2(150, -30), Vector2(10, 60)]:
			var en := sp.spawn_at(sd, player.global_position + Vector2(0, -190) + q)
			if en:
				en.set_physics_process(false)
		if scene == "whirl":
			player.hero.kit.tap.set("whirl_time", 2.0)
	for i in 200:  # 물결 띠·우두머리 등장이 걷힐 때까지
		await physics_frame
		if boss and is_instance_valid(boss):
			player.global_position = boss.global_position + Vector2(0, 300)
	var idle: Array = []
	for i in 60:
		await RenderingServer.frame_post_draw
		idle.append(_calls())
		if boss and is_instance_valid(boss):
			player.global_position = boss.global_position + Vector2(0, 300)
	var c := Feedback.instance.camera
	var dir := out.path_join("%s_%s_%s_%s" % [scene, layers, cam, bloom])
	if shots > 0:
		DirAccess.make_dir_recursive_absolute(dir)
	if beat and beat.clock:
		beat.clock.pending = true
	var frames: Array = []
	var pre: Array = []  # [프레임, Image]
	var strike := -1
	var prev := -1
	var zmax := 1.0
	var f := 0
	var limit := 2400
	while f < limit:
		await RenderingServer.frame_post_draw
		if boss and is_instance_valid(boss):
			player.global_position = boss.global_position + Vector2(0, 300)
			var at := boss.attack
			var st := int(at.state)
			if strike < 0 and prev == EnemyAttack.State.WINDUP and st != EnemyAttack.State.WINDUP and at.data \
					and at.data.follow_up == null and beat and beat.in_chain(at.data):
				strike = f
				limit = f + 150
			prev = st
		elif SLOTS.has(scene) and f == 18:
			player.facing = Vector2.UP
			(player.get_node("SkillCaster") as SkillCaster).cast(SLOTS[scene], 1.0)
			strike = f
			limit = f + 90
		zmax = maxf(zmax, c.zoom.x / maxf((c.get_meta(&"base_zoom", c.zoom) as Vector2).x, 0.01))
		frames.append(_calls())
		if strike >= 0 and f >= strike:  # 친 뒤 겹 수 (FxLayerCount, 12-14)
			var lc := FxLayerCount.count()
			print("[wlayers] %d %d %d %d" % [int((f - strike) * 1000 / 60.0), lc.x, lc.y, lc.z])
		if shots > 0 and f % 2 == 0:  # 치는 순간 앞 0.5초(15장)는 메모리에 굴려 두었다가, 친 뒤로는 바로 남긴다
			pre.append([f, root.get_texture().get_image()])
			if strike < 0 and pre.size() > 15:
				pre.pop_front()
		f += 1
	if strike < 0:
		print("PILSALFX %s no_strike frames %d" % [scene, f])
		quit(1)
		return
	var busy: Array = frames.slice(strike, mini(strike + 120, frames.size()))
	if shots > 0:
		var times := PackedStringArray()
		var n := 0
		for r in pre:
			if n >= shots:
				break
			(r[1] as Image).save_png(dir.path_join("f_%03d.png" % n))
			times.append("%d t %.2f" % [n * 33, (int(r[0]) - strike) / 60.0])
			n += 1
		var fl := FileAccess.open(dir.path_join("times.txt"), FileAccess.WRITE)
		fl.store_string("\n".join(times))
		fl.close()
	var ia := _stats(idle)
	var ba := _stats(busy)
	print("PILSALFX %s layers %s cam %s bloom %s idle_avg %.1f idle_max %d busy_avg %.1f busy_max %d busy_frames %d prims_busy_avg %.0f zoom_played %d zoom_skipped %d zoom_max %.3f strike_frame %d hero_calls %d"
		% [scene, layers, cam, bloom, ia.x, int(ia.y), ba.x, int(ba.y), busy.size(), ba.z, int(c.get_meta(PilsalCam.PLAYED, 0)),
			int(c.get_meta(PilsalCam.SKIPPED, 0)), zmax, strike, PilsalCam.hero_calls])
	quit()


func _calls() -> Vector2:
	return Vector2(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))


## (평균 호출, 최대 호출, 평균 도형)
func _stats(rows: Array) -> Vector3:
	if rows.is_empty():
		return Vector3.ZERO
	var s := 0.0
	var m := 0.0
	var p := 0.0
	for r: Vector2 in rows:
		s += r.x
		m = maxf(m, r.x)
		p += r.y
	return Vector3(s / rows.size(), m, p / rows.size())
