extends SceneTree
## 소리 묶음 지금/새로 비교 영상 (소리 포함, 12-17 사용자 "소리도 좀 풍부하게"): 한산 순신, 둘레 졸병(낮은 체력)에 평타·1번·반격
## → 맞음·휘두름·쓰러짐, 우두머리 필살 예고(징·바람 오름), 무력화 열림·끝(갑옷 일어섬), 큰 처치 북(서브 쿵). 약 9초.
## HH_SOUND_RICH=0|1 = 소리 묶음 지금|새로. HH_SR_NO_MUSIC=1 = 음악 끔 (효과음 크기만 비교). --write-movie는 고정 프레임이라 프레임 수로 굴린다.
## godot --path . --resolution 720x1280 --write-movie <out.avi> --fixed-fps 60 -s res://tools/shots/sound_rich_movie.gd


func _initialize() -> void:
	_run()


func _frames(n: int, each: Callable = Callable()) -> void:
	for i in n:
		await process_frame
		if each.is_valid():
			each.call()


func _run() -> void:
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	(load("res://data/audio/sfx_bank.tres") as SoundBank).rich_on = OS.get_environment("HH_SOUND_RICH") != "0"
	seed(5)
	VfxRng.seed_for_test(5)
	var main: Node = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	await _frames(200)  # 무대 이름 띠가 걷힌 뒤
	GameSettings.music_volume = 0.0 if OS.get_environment("HH_SR_NO_MUSIC") == "1" else 1.0  # 두 판 같은 크기 (설정 읽기에 따라 0.8로 떠서 한쪽만 −1.9 dB였음); 효과음만 재기
	GameSettings.sfx_volume = 1.0
	GameSettings.apply_audio()
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	var caster := player.get_node("SkillCaster") as SkillCaster
	player.grant_invulnerability(9999.0)
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = false
	for c in sp.breather.get_connections():  # 강화 고르기 화면이 뜨지 않게 (영상만)
		sp.breather.disconnect(c["callable"])
	var st: StageTheme = load("res://data/stages/hansan_1592.tres")
	var ed: EnemyData = st.waves.waves[0].enemies[0] if st.waves else st.spawn_table[0]
	for i in 10:  # 앞쪽 부채에 졸병 (평타·기술 몇 번에 쓰러짐)
		var e := sp.spawn_at(ed, player.global_position + Vector2.from_angle(lerpf(-2.6, -0.5, i / 9.0)) * lerpf(90.0, 170.0, i % 2))
		if e:
			e.speed_mult = 0.2
			e.health.max = 260
			e.health.current = 260
	player.facing = Vector2.UP
	caster.aim.active = true
	caster.aim.dir = Vector2.UP
	await _frames(40)
	for slot in [SkillCaster.Slot.TAP, SkillCaster.Slot.COUNTER]:
		caster.reset_cooldown(slot)
		caster.cast(slot, 1.0)
		await _frames(70)
	await _frames(60)
	var boss := sp.spawn_boss()
	if boss == null:
		quit(2)
		return
	boss.global_position = player.global_position + Vector2(0, -260)
	if boss.attack:
		boss.attack.hold_left = 99.0
	await _frames(40)
	BigBeatCueView.show_for(boss, 1.6, "필살")  # 징 + 바람 오름
	await _frames(110)
	BigBeatCueView.dismiss(boss)
	BossBreak.open(boss)  # 무력화 열림 (그로기·휘청 소리)
	await _frames(20)
	boss.set_meta(BossBreak.UNTIL, EnemyAttack.now_sec() + 0.6)
	await _frames(70)  # 끝: 갑옷 털고 일어섬
	Feedback.instance.play(&"gugak_kill", 0.0)  # 큰 처치 북 (+ 새로: 서브 쿵 겹)
	Feedback.instance.play(&"confirm_kill", 0.0)
	await _frames(90)
	quit()
