extends SceneTree
## 변형 고르기 · 짝패 · 고른 뒤 붓글씨 (32): 순신, 가짜 자료를 진짜 main 장면의 패 화면에 띄운다. 화면의 글은 [글] 줄로.
## godot --path . --rendering-driver opengl3 --resolution 1080x2400 --fixed-fps 60 -s res://tools/shots/form_pair_shot.gd -- <출력 폴더> [영웅]

const FORMS := {
	&"tap": [["해룡참 · 검기 폭풍", "검기가 넓게 쏟아진다"], ["해룡참 · 거듭 베기", "벤 자리를 또 벤다"]],
	&"dash": [["파도격 · 물살", "졸병이 쓸려 나간다"], ["파도격 · 되짚어 베기", "지난 길을 또 벤다"]],
	&"charge": [["칼바람 · 세 갈래", "양옆까지 함께 벤다"], ["칼바람 · 외줄기", "한 줄로 멀리 벤다"]],
	&"counter": [["울돌목 · 사방 검기", "둘레를 모두 벤다"], ["울돌목 · 이어 베기", "이어서 거듭 벤다"]]}
const PAIRS := [["물결 탄 칼바람", "파도 끝에서 또 벤다", &"dash", &"charge"], ["울돌목의 용", "반격하면 용이 솟는다", &"counter", &"tap"]]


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
	for slot: StringName in FORMS:
		await _open(m, out, "form_%s" % slot, [_form(slot, 1), _form(slot, 0)], true)  # 거꾸로 넣어도 쓸어버리기가 왼쪽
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
	await _open(m, out, "last", [_form(&"tap", 0), _form(&"tap", 1)], true)
	m.seal_choice.pick(0)
	for f in 80:
		await RenderingServer.frame_post_draw
		if f in [6, 14, 34, 66, 78]:
			root.get_texture().get_image().save_png("%s/name_%02d.png" % [out, f])
	quit()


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
