extends SceneTree
## 새 패 화면 (한눈에 읽히는 패) (12-25): 순신 보통 셋 · 큰 변형 · 짝이 이어지는 셋. 진짜 main 장면, 진짜 패 화면. 화면의 글을 [글] 줄로 찍는다.
## godot --path . --resolution 720x1600 -s res://tools/shots/card_screen_new.gd -- <출력> <접두사> [<영웅>:<id>+<id>+<id>]
## 셋째 말을 주면 그 영웅의 그 패 셋만 한국어와 영어로 한 번씩.

func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	GameSettings.settings_path = OS.get_user_data_dir() + "/cards29_%d.cfg" % OS.get_process_id()
	var one := a[2].split(":") if a.size() > 2 else PackedStringArray()
	var hero := StringName(one[0]) if not one.is_empty() else &"yi_sun_sin"
	var m: Node = await ShotStage.open(self, (load("res://data/heroes/%s.tres" % hero) as HeroData).home_stage, hero)
	(m.player as Player).grant_invulnerability(99999.0)
	for i in 320:
		await process_frame
	if not one.is_empty():
		for lang: String in [Loc.KO, Loc.EN]:
			Loc.apply(lang)
			await _shot(m, a, lang, Array(one[1].split("+")).map(func(id: String) -> StringName: return StringName(id)), false, {})
		quit()
		return
	await _shot(m, a, "1_first", [&"haeryong_wide", &"haeil_more", &"swift"], false, {})
	await _shot(m, a, "2_middle", [&"haeryong_deep", &"haeil_big", &"vitality"], false, {&"haeryong_wide": 2, &"haeil_more": 3, &"haeil_big": 1})
	await _shot(m, a, "3_finish", [&"counter_more", &"haeil_big", &"pado_long"], false, {&"haeryong_wide": 2, &"haeil_more": 3, &"haeil_big": 2, &"pado_more": 1})
	SkillGrowthData.mode = 1  # 어려움: 넷 + 넷, 두 칸을 함께 올리는 고르기
	await _shot(m, a, "4_hard_two", [&"haeryong_wide", &"haeil_big", &"blade"], false, {&"haeryong_wide": 2, &"haeryong_deep": 4, &"haeil_more": 4, &"haeil_big": 2}, 2)
	quit()


func _shot(m: Node, a: PackedStringArray, name: String, ids: Array, major: bool, held: Dictionary, steps: int = 1) -> void:
	var b: RunBuild = m.build
	var all: Array = b.hero.upgrade_pool.upgrades + b.hero.major_pool.upgrades
	for u: UpgradeDef in all:
		for i in int(held.get(u.id, 0)):
			if int(m.progress.stacks.get(u.id, 0)) <= i:
				b.apply(u)
				m.progress.stacks[u.id] = i + 1
	var pick: Array[UpgradeDef] = []
	for id: StringName in ids:
		for u: UpgradeDef in all:
			if u.id == id and u.weight > 0.0:
				pick.append(u)
	m.seal_choice.open(pick, m.player.global_position, major, m.progress.stacks, steps)
	var c: UpgradeCards = m.seal_choice.cards
	c._age = 1.0
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [a[0], a[1], name])
	print("[글] %s|제목|%s" % [name, "큰 변형! 하나를 고르세요" if major else "강화를 하나 고르세요"])
	for i in pick.size():
		var u := pick[i]
		var t := PackedStringArray()
		for r in UpgradeCardLayout.rows(c, u, c.card_rect(i)):
			t.append(String(r["text"]))
		print("[글] %s|%s|%s" % [name, u.id, " / ".join(t)])
	m.seal_choice.close()
	for i in 4:
		await process_frame
