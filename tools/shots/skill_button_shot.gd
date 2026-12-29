extends SceneTree
## 오른쪽 아래 기술 표시 줄 모습: 영웅 넷 × (평소 · 반격 시간 열림 · 대기 중 · 반격 잠김). 한산 싸움 화면 통째로, 적은 멈춰 세운다.
## godot --path . -s res://tools/shots/skill_button_shot.gd -- <출력 폴더> <게임 폭>x<게임 높이>[+<폭>x<높이>…] [ko|en]
## 파일: <영웅>_<폭>_<상태>.png (상태: idle, open, cooldown, shut). 폴드 펼침 756x840 = 게임 좌표 1152x1280 (aspect expand).

const HEROES := [&"yi_sun_sin", &"gwanggaeto", &"sejong", &"shin_saimdang"]

var dir: String
var sv: SubViewport


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	dir = a[0]
	for wh in a[1].split("+"):
		var size := Vector2i(int(wh.get_slice("x", 0)), int(wh.get_slice("x", 1)))
		for hero: StringName in HEROES:
			await _hero(hero, size, a[2] if a.size() > 2 else Loc.KO)
	quit()


func _hero(hero: StringName, size: Vector2i, lang: String) -> void:
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	ShotStage.skip_menus(&"hansan_1592", hero)
	GameSettings.save_settings()  # 판이 설정 파일을 다시 읽는다: 안 쓰면 앞 영웅이 남는다
	sv = SubViewport.new()
	sv.size = size
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	sv.add_child(main)
	await _frames(20)
	Loc.apply(lang)
	var player := main.get_node("Player") as Player
	var sc := player.get_node("SkillCaster") as SkillCaster
	player.grant_invulnerability(9999.0)
	await _frames(200)  # 전장 이름 띠가 걷히게
	var d: EnemyData = (load("res://data/stages/hansan_1592.tres") as StageTheme).waves.waves[0].enemies[0]
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	spawner.active = false
	for i in 6:
		var e := spawner.spawn_at(d, player.global_position + Vector2.from_angle(TAU * i / 6.0 + 0.3) * 260.0)
		if e:
			e.speed_mult = 0.0
	var aa := player.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED
	var name := "%s_%d" % [hero, size.x]
	await _frames(120)
	for s: SkillCaster.Slot in [SkillCaster.Slot.TAP, SkillCaster.Slot.DASH, SkillCaster.Slot.CHARGE]:
		sc._cd[s] = 0.0
	await _shot(name + "_idle", 12)
	sc._counter_left = sc.kit.counter_window
	await _shot(name + "_open", 14)  # 열린 순간 퍼지는 고리가 지난 뒤
	sc._counter_left = 0.0
	sc._cd[SkillCaster.Slot.TAP] = sc.kit.tap.cooldown * 0.6
	sc._cd[SkillCaster.Slot.DASH] = maxf(sc.kit.dash.cooldown, 3.0) * 0.6
	sc._cd[SkillCaster.Slot.CHARGE] = maxf(sc.kit.charge.cooldown, 3.0) * 0.4
	await _shot(name + "_cooldown", 6)
	for s: SkillCaster.Slot in [SkillCaster.Slot.TAP, SkillCaster.Slot.DASH, SkillCaster.Slot.CHARGE]:
		sc._cd[s] = 0.0
	sc.counter_shut_until = EnemyAttack.now_sec() + 30.0
	await _shot(name + "_shut", 12)
	sc.counter_shut_until = -INF
	sv.queue_free()
	await _frames(3)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(what: String, wait: int) -> void:
	await _frames(wait)
	await RenderingServer.frame_post_draw
	sv.get_texture().get_image().save_png("%s/%s.png" % [dir, what])
