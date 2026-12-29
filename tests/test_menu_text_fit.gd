extends GdUnitTestSuite
## 모든 메뉴 화면의 글 자리 (12-24 메뉴 훑기): 한국어·영어 × 폰·폴드 바깥·폴드 안쪽·태블릿에서 화면마다 진짜 그리기를 한 번 하고,
## 그려진 글이 칸보다 길어 잘리거나, 화면·제 판 밖으로 나가거나, 서로 겹치거나, 톱니에 닿거나, 영어 화면에 한글이 남지 않는지 (tools/ui/menu_check.gd).

const State := preload("res://tools/ui/menu_state.gd")
const Scenes := preload("res://tools/ui/menu_scenes.gd")
const Play := preload("res://tools/ui/menu_scenes_play.gd")
const Check := preload("res://tools/ui/menu_check.gd")

## 글자 크기 기준까지 지키는 화면 (12-29: 다 고치면 모든 화면으로).
const READABLE: Array[String] = ["stage_", "expedition"]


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
			if READABLE.any(func(p: String) -> bool: return id.begins_with(p)):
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
