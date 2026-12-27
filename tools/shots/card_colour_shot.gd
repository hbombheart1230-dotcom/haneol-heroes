extends SceneTree
## 패 색 가르기 (12-27 사용자 "짝패랑 변환 카드 티가 안나는데 색이"): 진짜 main 장면의 패 화면에 진짜 패로 평소 셋 / 변형 둘 + 평소 / 짝패 + 평소 둘 /
## 다 모으는 여섯째 장이 섞인 손을 영웅마다 띄우고, 손마다 한 틀의 그리기 호출 수를 적는다.
## godot --path . --rendering-driver opengl3 --resolution 1080x2400 --fixed-fps 60 -s res://tools/shots/card_colour_shot.gd -- <출력 폴더>

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]


func _initialize() -> void:
	_run()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/card_colour_%d.cfg" % OS.get_process_id()
	var m: Node = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	(m.player as Player).grant_invulnerability(99999.0)
	for i in 120:
		await process_frame
	for id: String in HEROES:
		var b := RunBuild.new()
		b.hero = (load("res://data/heroes/%s.tres" % id) as HeroData).duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL) as HeroData
		m.seal_choice.cards.build = b
		var normal: Array = b.hero.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.weight > 0.0 and not FormPairArt.special(u))
		var skills: Array = normal.filter(func(u: UpgradeDef) -> bool: return u.row != &"")
		var other: UpgradeDef = normal.filter(func(u: UpgradeDef) -> bool: return u.row == &"")[-1]  # 기술 밖의 패 (동그란 표시가 있는 그림)
		var all: Array = b.hero.major_pool.upgrades + b.hero.upgrade_pool.upgrades
		var form: UpgradeDef = all.filter(FormPairArt.is_form)[0]
		var forms: Array = all.filter(func(u: UpgradeDef) -> bool: return FormPairArt.is_form(u) and u.form_of == form.form_of)
		var pair: UpgradeDef = all.filter(FormPairArt.is_pair)[0]
		await _open(m, out, id + "_plain", [skills[0], skills[1], other], false)
		await _open(m, out, id + "_form", [forms[0], forms[1], skills[2]], true)
		await _open(m, out, id + "_pair", [skills[0], pair, other], false)
		if id == HEROES[0]:  # 쌓인 패를 합친 손 (한 번에 여러 칸): 제목이 한 줄에 들어가나, 영어도
			for gain: int in [2, 3, 5]:
				await _open(m, out, "%s_gain%d" % [id, gain], [skills[0], skills[1], other], false, gain)
			Loc.apply(Loc.EN)
			await _open(m, out, id + "_gain2_en", [skills[0], skills[1], other], false, 2)
			await _open(m, out, id + "_gain3_en", [skills[0], skills[1], other], false, 3)
			Loc.apply("ko")
		var last: UpgradeDef = skills[0]
		var sk := SkillRows.skill_of(b, last)
		for row: StringName in [&"wide", &"many"]:
			sk.set_meta(row, SkillRows.full() - (1 if row == last.row else 0))
		await _open(m, out, id + "_sixth", [last, pair, skills[1]], false)
	print("CARDCOLOUR done")
	quit()


func _open(m: Node, out: String, name: String, list: Array, major: bool, gain: int = 1) -> void:
	var hand: Array[UpgradeDef] = []
	hand.assign(list)
	m.seal_choice.open(hand, m.player.global_position, major, m.progress.stacks, gain)
	m.seal_choice.cards._age = 1.0
	for i in 6:
		await RenderingServer.frame_post_draw
	var draws := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	m.seal_choice.close()
	print("[패 색] %s 그리기 %d" % [name, draws])
