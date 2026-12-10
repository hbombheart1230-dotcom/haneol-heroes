extends SceneTree
## 보스 틀 와키자카 한 판 gif (12-09, 사용자 "교통정리해"): 순신이 계속 치는 동안 차례로
##   군기 세움 → 막힘 (×0.2)  → 군기 베기 → 평소 (×0.9)  → 체력 70% 필살 기 모으기 → 깸 → 그로기
##   → 체력 50% 광폭 7초 (무적·부르기)  → 체력 35% 필살 → 못 깸 → 필살이 나감.
## 영웅은 무적 (보여 주기용). 체력은 줄 바로 위로 맞춰 다음 타격이 줄을 넘게 한다.
## godot --path . --resolution 330x587 -s res://tools/shots/frame_gif.gd -- <출력 폴더>
## 프레임 <출력>/f_000.png… + times.txt + marks.txt (순간 이름·시각).

## 기본 = 한산 와키자카 (군기). 인자로 다른 우두머리: -- <출력> <무대> <영웅> <우두머리 .tres> <세운 것 .tres> <세운 자리 x> <세운 자리 y> <막는 이름>
## 예 노량: -- out noryang_1598 yi_sun_sin res://data/enemies/noryang_shimazu.tres res://data/enemies/noryang_burning_plank.tres 60 20 불길
var BOSS := "res://data/enemies/waegun_commander.tres"
var FLAG := "res://data/enemies/waegun_flag.tres"
var STAGE := &"hansan_1592"
var HERO := &"yi_sun_sin"
var PLANT_AT := Vector2(-130, 30)
var GUARD_NAME := "군기"
const SECONDS := 42.0


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0] if a.size() > 0 else "user://frame_gif"
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	if a.size() >= 8:
		STAGE = StringName(a[1])
		HERO = StringName(a[2])
		BOSS = a[3]
		FLAG = a[4]
		PLANT_AT = Vector2(float(a[5]), float(a[6]))
		GUARD_NAME = a[7]
	var main: Node = await ShotStage.open(self, STAGE, HERO)
	for i in 240:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	var caster := player.get_node("SkillCaster") as SkillCaster
	player.grant_invulnerability(9999.0)
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	sp.boss_data = load(BOSS) as EnemyData
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	e.attack.hold(9999.0)
	for i in 120:
		player.global_position = e.global_position + Vector2(0, 130)
		await process_frame
	e.phase_invuln = 0.0
	if main.is_choosing():
		main.seal_choice.pick(0)
		paused = false
	var t0 := Time.get_ticks_msec()
	var shots: Array[Image] = []
	var lines: Array[String] = []
	var marks: Array[String] = []
	var flag: Enemy = null
	var plant_ms := 0
	var step := 0
	var arm_ms := -1
	var beats := 0
	var forced := false
	var last_tap := -1000
	var n := 0
	while true:
		if main.is_choosing():
			main.seal_choice.pick(0)
			paused = false
			await process_frame
			continue
		var now := Time.get_ticks_msec() - t0
		if now > SECONDS * 1000.0 or not is_instance_valid(e) or e.health.is_dead():
			break
		if now - last_tap > 260 and step < 6:  # 마지막 필살 체크는 치지 않음 (못 깸을 보여 주려고)
			last_tap = now
			caster.combo_tap()
		var hp := float(e.health.max)
		match step:
			0:
				if now > 4000:  # 등장 카드 뒤
					flag = sp.spawn_at(load(FLAG) as EnemyData, e.global_position + PLANT_AT)  # 화면 안 (영웅 효과와 안 겹치게)
					if flag:
						flag.health.max = 999999  # gif 전용: 영웅 타격에 바로 쓰러지지 않게 (4초 뒤 직접 벰)
						flag.health.current = 999999
						BossFrame.note_plant(e, flag)
					marks.append("%d %s: 막힘 ×0.2" % [now, GUARD_NAME])
					plant_ms = now
					step = 1
			1:
				if now > plant_ms + 4000:
					if is_instance_valid(flag):
						flag.health.damage(flag.health.current)  # 다 깎아 쓰러뜨림
					marks.append("%d %s 걷힘: 평소 ×0.9" % [now, GUARD_NAME])
					step = 2
			2:
				if now > plant_ms + 6000:
					e.health.current = int(hp * 0.705)
					step = 3
			3:
				var c := int(e.get_meta(BossBigBeat.COUNT, 0))
				if c > beats:
					beats = c
					arm_ms = now
					marks.append("%d 필살 70%%: 기 모으기" % now)
				if arm_ms >= 0 and not forced and (now > arm_ms + 1900 or int(e.get_meta(BossBreak.COUNT, 0)) > 0):
					forced = true
					if BossBreakCheck.checking(e):
						BossBreak.chip(e, e.poise.gauge_max * 3.0)
					marks.append("%d 깸: 그로기" % now)
				if forced and now > arm_ms + 6000:
					e.health.current = int(hp * 0.505)
					marks.append("%d 광폭 50%%: 7초 무적·부르기" % now)
					step = 4
			4:
				if now > arm_ms + 15000:
					var f := BossFrame.of(e)
					if f:
						f.check_k[HERO] = 0.5  # gif 전용: 마지막 체크는 못 깨는 모습 (영웅 곁 효과까지 ×27이면 저절로 깨짐)
					e.health.current = int(hp * 0.355)
					step = 5
			5:
				var c2 := int(e.get_meta(BossBigBeat.COUNT, 0))
				if c2 > beats:
					beats = c2
					marks.append("%d 필살 35%%: 기 모으기 (치지 않음)" % now)
					step = 6
			6:
				if not BossBreakCheck.checking(e) and int(e.get_meta(BossBreak.COUNT, 0)) < 2:
					marks.append("%d 못 깸 → 필살" % now)
					step = 7
		if OS.has_environment("HH_GIF_DEBUG") and n % 30 == 0 and step == 1:
			print("GUARDDBG t %d guarded %s dist %.0f" % [now, BossFrame.guarded(e), e.global_position.distance_to(flag.global_position) if is_instance_valid(flag) else -1.0])
		FxLayer.numbers_hidden = false
		player.global_position = player.global_position.lerp(e.global_position + Vector2(0, 130), 0.05)
		await RenderingServer.frame_post_draw
		if n % 4 == 0:
			shots.append(root.get_texture().get_image())
			lines.append(str(now))
		n += 1
		await process_frame
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	for pair in [["times.txt", lines], ["marks.txt", marks]]:
		var f := FileAccess.open("%s/%s" % [out, pair[0]], FileAccess.WRITE)
		f.store_string("\n".join(pair[1]))
		f.close()
	print("FRAMEGIF frames %d beats %d breaks %d marks %s" % [shots.size(), beats, int(e.get_meta(BossBreak.COUNT, 0)), str(marks)])
	quit()
