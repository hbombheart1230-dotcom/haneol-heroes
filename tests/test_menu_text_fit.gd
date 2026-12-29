extends GdUnitTestSuite
## 모든 메뉴 화면의 글 자리 (12-24 메뉴 훑기): 한국어·영어 × 폰·폴드 바깥·폴드 안쪽·태블릿에서 화면마다 진짜 그리기를 한 번 하고,
## 그려진 글이 칸보다 길어 잘리거나, 화면·제 판 밖으로 나가거나, 서로 겹치거나, 톱니에 닿거나, 영어 화면에 한글이 남지 않는지,
## 읽는 글이 본문 28·덧글 24보다 작지 않은지 (12-29, UiStyle.BODY_PX·NOTE_PX) (tools/ui/menu_check.gd).

const State := preload("res://tools/ui/menu_state.gd")
const Scenes := preload("res://tools/ui/menu_scenes.gd")
const Play := preload("res://tools/ui/menu_scenes_play.gd")
const Check := preload("res://tools/ui/menu_check.gd")


func before_test() -> void:
	State.begin()


func after_test() -> void:
	UiProbe.stop()
	Loc.apply(Loc.KO)
	State.end()
	get_tree().paused = false


## 화면들을 모든 크기로 (sizes를 주면 그 크기만) 세워 문제를 모은다 (같은 문제는 한 줄로).
func _problems(ids: Array[String], lang: String, sizes: Array = State.SIZES.keys()) -> Array:
	Loc.apply(lang)
	var bad := {}
	for size_name: String in sizes:
		for id in ids:
			var sv := SubViewport.new()
			sv.size = State.SIZES[size_name]
			sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			add_child(sv)
			Scenes.make(id, sv)
			var log: Array[Dictionary] = await Check.capture(sv)
			if log.is_empty():
				bad["%s: 아무 글도 안 그려짐" % id] = size_name
			var found := Check.run(log, Vector2(sv.size), Check.has_gear(sv))
			found.append_array(Check.small(log))
			for f in found:
				if f["hard"]:
					var key := "%s | %s | %s | %s" % [f["kind"], id, f["text"], f["detail"]]
					bad[key] = str(bad.get(key, "")) + " " + size_name
			sv.free()
			get_tree().paused = false
	var out := []
	for k: String in bad:
		out.append("%s |%s" % [k, bad[k]])
	for l: String in out:
		print("[menu-fit] %s %s" % [lang, l])
	return out


func _stories() -> Array[String]:
	var out: Array[String] = []
	for i in (load("res://data/intro/story_intro.tres") as IntroData).slides.size():
		out.append("story_common:%d" % i)
	for h: String in State.HEROES:
		for i in State.hero(h).story.slides.size():
			out.append("story_%s:%d" % [h, i])
	return out


## 대장 싸움의 띠 글(군기 알림·기꺾·필살의 답·디버프 한마디)도 화면 안: 한·영 × 네 크기 + S20 비율(20:9).
func test_boss_words_stay_on_every_screen() -> void:
	var sizes: Array = State.SIZES.values() + [Vector2i(720, 1600)]
	var words := {}  # 글 → 크기
	for f in DirAccess.get_files_at("res://data/combat/pilsal_answer"):
		var d := load("res://data/combat/pilsal_answer/" + f) as PilsalAnswerData if f.ends_with(".tres") else null
		if d and d.hint != "":
			words[d.hint] = d.hint_px
	for f in DirAccess.get_files_at("res://data/enemies"):
		var e := load("res://data/enemies/" + f) as EnemyData if f.ends_with(".tres") else null
		if e == null or e.boss_feel == null:
			continue
		var list: Array = e.patterns.duplicate()
		var s := e.boss_feel.frenzy_skill
		list.append_array([e.boss_feel.frenzy_pull, s.attack if s else null, s.trade_in if s else null])
		for a: EnemyAttackData in list:
			if a and a.debuff and a.debuff.word != "":
				words[a.debuff.word] = a.debuff.word_px
	assert_int(words.size()).is_greater(20)
	for w: String in words:  # 싸움 중에 읽고 바로 움직일 글: 16dp (32) 이상 (12-29)
		assert_int(words[w]).override_failure_message("%s %d" % [w, words[w]]).is_greater_equal(32)
	for lang: String in [Loc.KO, Loc.EN]:
		Loc.apply(lang)
		for size: Vector2i in sizes:
			var sv := SubViewport.new()
			sv.size = size
			sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			add_child(sv)
			for big: bool in [true, false]:
				var p := BossFlagPrompt.new()
				p.data = BossFlagData.new()
				p.full = big
				p._t = p.life() * 0.0625  # 톡 커진 때 (가장 큰 글씨)
				_put(sv, p)
			_put(sv, _cue("", 0))
			for w: String in words:
				_put(sv, _cue(w, words[w]))
			var log: Array[Dictionary] = await Check.capture(sv)
			assert_int(log.size()).is_greater(words.size() + 2)
			var bad := Check.run(log, Vector2(size), false).filter(func(f: Dictionary) -> bool: return f["hard"])
			for f in bad:
				print("[menu-fit] %s 싸움 글 %s %s | %s | %s" % [lang, size, f["kind"], f["text"], f["detail"]])
			assert_array(bad).is_empty()
			sv.free()


## ShotStage.skip_menus가 바꾸는 설정 (시험 뒤 되돌린다).
const MENU_FLAGS: Array[StringName] = [&"title_seen", &"intro_seen", &"seen_stories", &"stage_picked", &"stage_id", &"tutorial_done", &"tutorial_enabled",
	&"hero_picked", &"opening_seen", &"story_enabled", &"want_stage_list"]


## 싸움 화면의 글(영웅 묶음·물결·기술 줄·경지 오름·전장 시작 풀이)도 본문 28·덧글 24 이상, 적 이름표·아군 이름은 값으로.
func test_fight_words_are_big_enough(timeout := 120000) -> void:
	for px: int in [EnemyNameTag.MID_NAME_PX, EnemyNameTag.AFFIX_PX, HomeSummonData.new().ally_name_px]:
		assert_int(px).is_greater_equal(UiStyle.NOTE_PX)
	assert_int(WaveBannerData.new().note_size).is_greater_equal(UiStyle.BODY_PX)
	var gs: GDScript = load("res://scripts/game/game_settings.gd")
	var kept := {}
	for k in MENU_FLAGS:
		kept[k] = gs.get(k)
	for lang: String in [Loc.KO, Loc.EN]:
		State.fresh()
		ShotStage.skip_menus(&"hansan_1592", &"yi_sun_sin")
		GameSettings.want_stage_list = false
		GameSettings.language = lang
		GameSettings.save_settings()
		var sv := SubViewport.new()
		sv.size = State.SIZES["phone"]
		sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(sv)
		var main: Node = load("res://scenes/main.tscn").instantiate()
		sv.add_child(main)
		for i in 10:
			await get_tree().process_frame
		Loc.apply(lang)
		main.player.grant_invulnerability(999.0)
		main.state.elapsed = 0.6
		main.hud.on_level_up(7)
		var log: Array[Dictionary] = await Check.capture(sv)
		assert_int(log.size()).is_greater(12)
		assert_array(Check.small(log).map(func(f: Dictionary) -> String: return "%s %s" % [f["text"], f["detail"]])).is_empty()
		get_tree().paused = false
		sv.free()
	for k in kept:
		gs.set(k, kept[k])


func _cue(word: String, px: int) -> BigBeatCueView:
	var v := BigBeatCueView.new()
	v.stagger_word = word
	v.stagger_px = px
	v.stagger_y = 0.2
	v._t = 1.0
	v._done = 1.0
	return v


func _put(sv: SubViewport, v: Node) -> void:
	sv.add_child(v)
	v.set_process(false)


## 처음 화면에는 순신 카드의 처음 안내가 실제로 있고 (글자 맞춤이 재는 줄), 이긴 뒤 화면에는 없다.
func test_first_run_scene_carries_the_hint() -> void:
	for id: String in ["hero_first", "hero_open"]:
		var sv := SubViewport.new()
		sv.size = State.SIZES.values()[0]
		add_child(sv)
		var h := Scenes.make(id, sv) as HeroSelect
		var lines := h.tag_lines(State.hero("yi_sun_sin"), 600.0)
		assert_bool(lines.has(Loc.t("처음이면 순신부터"))).override_failure_message("%s %s" % [id, lines]).is_equal(id == "hero_first")
		sv.free()
		get_tree().paused = false


## 덧글 크기로 두는 문장은 두 자리뿐: 영웅 카드 안 꼬리표, 구매 창 시험용 글. 같은 글이라도 카드 밖에서, 다른 글이면 카드 안에서도 걸린다.
func test_only_two_sentences_may_be_note_size() -> void:
	var sel: HeroSelect = auto_free(HeroSelect.new())
	sel.size = Vector2(720, 1680)
	add_child(sel)
	var h := load("res://data/heroes/sejong.tres") as HeroData
	var line := "순신으로 한산도를 깨면 열립니다"
	sel.heroes = [h]
	sel.locks = {"sejong": line}
	var buy: PurchasePanel = auto_free(PurchasePanel.new())
	var card := Rect2(sel.slot_rect(0).get_center(), Vector2(40, 20))
	var row := func(owner: Object, text: String, r: Rect2) -> int:
		var log: Array[Dictionary] = [{"kind": "text", "owner": owner, "text": text, "px": UiStyle.NOTE_PX, "rect": r, "base": r.end.y}]
		return Check.small(log).size()
	assert_int(row.call(sel, line, card)).is_equal(0)
	assert_int(row.call(sel, line, Rect2(200, sel._vp().y - 50.0, 300, 24))).is_equal(1)
	assert_int(row.call(sel, "다른 풀이 글은 걸려야 합니다", card)).is_equal(1)
	assert_int(row.call(buy, PurchasePanel.TEST_NOTE, card)).is_equal(0)
	assert_int(row.call(buy, "다른 풀이 글은 걸려야 합니다", card)).is_equal(1)


func test_menus_korean(timeout := 240000) -> void:
	assert_array(await _problems(Scenes.IDS, Loc.KO)).is_empty()


func test_menus_english(timeout := 240000) -> void:
	assert_array(await _problems(Scenes.IDS, Loc.EN)).is_empty()


func test_stories_both_languages(timeout := 240000) -> void:
	assert_array(await _problems(_stories(), Loc.KO, ["phone"])).is_empty()  # 글 폭은 좁은 화면이 가장 빡빡하다
	assert_array(await _problems(_stories(), Loc.EN, ["phone"])).is_empty()


func test_play_screens_korean(timeout := 400000) -> void:
	assert_array(await _problems(Play.ids(), Loc.KO)).is_empty()
	assert_array(await _problems(_rest(), Loc.KO, ["phone"])).is_empty()


func test_play_screens_english(timeout := 400000) -> void:
	assert_array(await _problems(Play.ids(), Loc.EN)).is_empty()
	assert_array(await _problems(_rest(), Loc.EN, ["phone"])).is_empty()


## 대표가 아닌 나머지 (모든 패 쪽·영웅마다 모든 안내 단계·모든 등장 소개): 폰 크기만.
func _rest() -> Array[String]:
	var seen := Play.ids()
	return Play.all_ids().filter(func(id: String) -> bool: return not seen.has(id))
