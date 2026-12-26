extends SceneTree
## 변형 고르기 · 짝패 · 고른 뒤 붓글씨 (32): 순신 전부, 다른 영웅 하나씩, 영어, 가짜 자료를 진짜 main 장면의 패 화면에 띄운다. 화면의 글은 [글] 줄로.
## godot --path . --rendering-driver opengl3 --resolution 1080x2400 --fixed-fps 60 -s res://tools/shots/form_pair_shot.gd -- <출력 폴더>

const FORMS := {
	&"tap": [["해룡참 · 쏟아지는 칼", "몇 번마다 칼이 쏟아진다"], ["해룡참 · 맴도는 칼", "벤 자리를 계속 벤다"]],
	&"dash": [["파도격 · 미는 물살", "졸병이 밀려 부딪힌다"], ["파도격 · 되짚어 베기", "분신이 지난 길을 벤다"]],
	&"charge": [["칼바람 · 번지는 바람", "앞과 양옆을 함께 벤다"], ["칼바람 · 외줄기", "바람을 모아 멀리 벤다"]],
	&"counter": [["울돌목 · 뻗는 검", "반격이 앞으로 뻗는다"], ["울돌목 · 이어 베기", "반격 뒤에 거듭 벤다"]]}
const PAIRS := [["물결 탄 칼바람", "파도 끝에서 또 벤다", &"dash", &"charge"], ["울돌목의 용", "반격하면 용이 솟는다", &"counter", &"tap"]]
const OTHERS := {
	"gwanggaeto": [["땅 가르기", "땅이 길게 갈라진다", &"tap"], ["솟는 바위", "센 적 밑에서 땅이 솟는다", &"tap"]],
	"sejong": [["흩날리는 글자", "글자가 사방으로 난다", &"tap"], ["찍히는 글자", "획이 모여 글자로 찍힌다", &"tap"]],
	"shin_saimdang": [["번지는 나비", "나비가 옆 적에게 번진다", &"tap"], ["한 놈 물기", "모두 한 적만 문다", &"tap"]]}


func _initialize() -> void:
	_run()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/form_pair_%d.cfg" % OS.get_process_id()
	var m: Node = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	(m.player as Player).grant_invulnerability(99999.0)
	for i in 240:
		await process_frame
	var third := func() -> UpgradeDef:  # 변형 손의 셋째 = 그 영웅의 평소 패
		return m.seal_choice.cards.build.hero.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.icon != null and u.row == &"wide")[-1]
	for slot: StringName in FORMS:
		await _open(m, out, "form_%s" % slot, [third.call(), _form(slot, 1), _form(slot, 0)], true)  # 거꾸로 넣어도 쓸어버리기가 왼쪽
		m.seal_choice.close()
	var normal: Array = m.build.hero.upgrade_pool.upgrades
	for i in PAIRS.size():
		var hand: Array[UpgradeDef] = []
		for u: UpgradeDef in normal:
			if u.id in [&"haeryong_wide", &"swift"]:
				hand.append(u)
		hand.insert(1 + i, _pair(PAIRS[i]))
		await _open(m, out, "pair_%d" % i, hand, false)
		m.seal_choice.close()
	await _open(m, out, "plain", normal.filter(func(u: UpgradeDef) -> bool: return u.id in [&"haeryong_wide", &"swift", &"haeil_more"]), false)
	m.seal_choice.close()
	var gale := _pair(PAIRS[0])
	await _open(m, out, "pair_last", [gale, normal[0], normal[1]], false)
	m.seal_choice.pick(m.seal_choice.cards.choices.find(gale))
	for f in 60:
		await RenderingServer.frame_post_draw
		if f in [6, 24]:
			root.get_texture().get_image().save_png("%s/pname_%02d.png" % [out, f])
	await _name_over_a_crowd(m, out)
	for id: String in OTHERS:
		_hero(m, id)
		await _open(m, out, "hero_" + id, [_fake(OTHERS[id][0], 0), _fake(OTHERS[id][1], 1), third.call()], true)
		await _brush(m, out, "bname_" + id, 1)
		m.seal_choice.close()
	_hero(m, "yi_sun_sin")
	Loc.english = true
	Loc.apply(Loc.EN)
	await _open(m, out, "en_form", [_fake(["Reaching Blades", "Counters shoot ahead", &"dash"], 0), _fake(["Backtrack Cut", "A shade recuts your path", &"dash"], 1), third.call()], true)
	await _brush(m, out, "bname_en", 0)
	m.seal_choice.close()
	var hand: Array = normal.filter(func(u: UpgradeDef) -> bool: return u.id in [&"haeryong_wide", &"swift"])
	hand.insert(1, _pair(["Riding Gale", "A gale rides the wave", &"dash", &"charge"]))
	await _open(m, out, "en_pair", hand, false)
	m.seal_choice.close()
	quit()


## 그 패를 골라 다 써진 이름을 찍는다.
func _brush(m: Node, out: String, name: String, i: int) -> void:
	m.seal_choice.pick(i)
	for f in 24:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])


## 다른 영웅의 패 화면 (판은 그대로 두고 패 화면이 읽는 영웅만 바꾼다).
func _hero(m: Node, id: String) -> void:
	var b := RunBuild.new()
	b.hero = load("res://data/heroes/%s.tres" % id) as HeroData
	m.seal_choice.cards.build = b


## 졸병이 가득한 판에서: 어두운 채 이름이 써지고, 어둠이 걷힌 뒤에야 겨눈다.
func _name_over_a_crowd(m: Node, out: String) -> void:
	var p := m.player as Player
	p.process_mode = Node.PROCESS_MODE_DISABLED
	var list: Array[Enemy] = []
	for i in 14:
		var far := i >= 6
		var ang := TAU * (i - 6) / 8.0 + 0.2 if far else TAU * i / 6.0
		var e := (m.get_node("EnemySpawner") as EnemySpawner).spawn_at(load("res://data/enemies/%s.tres" % ("waegun_elite" if i == 12 else "waegun_soldier")) as EnemyData,
			p.global_position + Vector2.from_angle(ang) * (270.0 if far else 135.0))
		e.process_mode = Node.PROCESS_MODE_DISABLED
		list.append(e)
	for i in 60:
		await process_frame
	await _open(m, out, "last", [_form(&"dash", 0), _form(&"dash", 1)], true)
	m.seal_choice.pick(1)
	var aimed := false
	for f in 50:
		if not paused and not aimed:  # 싸움이 다시 움직인 첫 프레임
			aimed = true
			print("[글] 이름 뒤 다시 움직임: %d번째 프레임" % f)
			for i in list.size():
				var a := list[i].attack
				a.state = EnemyAttack.State.READY
				a.begin_windup(list[i].global_position, p)
				a.tick(0.03 * (list.size() - i), list[i].global_position, p)
		for e in list:
			e.queue_redraw()
			for c in e.get_children():
				if c is TelegraphRim:
					c.queue_redraw()
		await RenderingServer.frame_post_draw
		if f in [6, 14, 24, 31, 40]:
			root.get_texture().get_image().save_png("%s/name_%02d.png" % [out, f])
	print("[글] 멈춤 %s, 겨누는 적 %d / %d, 첫 띠 멈춤 %s" % [paused, list.filter(func(e: Enemy) -> bool: return e.attack.state == EnemyAttack.State.WINDUP).size(), list.size(), TellUnderUi.banner_holding()])
	for e in list:
		e.queue_free()


func _open(m: Node, out: String, name: String, list: Array, major: bool) -> void:
	var pick: Array[UpgradeDef] = []
	pick.assign(list)
	m.seal_choice.open(pick, m.player.global_position, major, m.progress.stacks)
	var c: UpgradeCards = m.seal_choice.cards
	c._age = 1.0
	var draws := 0.0
	for i in 6:
		await RenderingServer.frame_post_draw
		draws = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("[글] %s|%s|draws %d" % [name, c.head_text(), draws])
	for i in c.choices.size():
		var t := PackedStringArray()
		for r in UpgradeCardLayout.rows(c, c.choices[i], c.card_rect(i)):
			t.append(String(r["text"]))
		print("[글] %s|%s|%s" % [name, c.choices[i].id, " / ".join(t)])


func _fake(p: Array, i: int) -> UpgradeDef:
	var u := _form(p[2], i)
	u.title = p[0]
	u.line = p[1]
	return u


func _form(slot: StringName, i: int) -> UpgradeDef:
	var u := UpgradeDef.new()
	u.id = StringName("fake_%s_%d" % [slot, i])
	u.title = FORMS[slot][i][0]
	u.line = FORMS[slot][i][1]
	u.side = FormPairUiData.SWEEP if i == 0 else FormPairUiData.FOCUS
	u.form_of = slot
	u.max_stacks = 1
	return u


func _pair(p: Array) -> UpgradeDef:
	var u := UpgradeDef.new()
	u.id = &"fake_pair"
	u.title = p[0]
	u.line = p[1]
	u.pair = [p[2], p[3]] as Array[StringName]
	u.max_stacks = 1
	return u
