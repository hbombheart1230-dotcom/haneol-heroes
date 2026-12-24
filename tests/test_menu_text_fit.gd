extends GdUnitTestSuite
## 모든 메뉴 화면의 글 자리 (12-24 메뉴 훑기): 한국어·영어 × 폰·폴드 바깥·폴드 안쪽·태블릿에서 화면마다 진짜 그리기를 한 번 하고,
## 그려진 글이 칸보다 길어 잘리거나, 화면·제 판 밖으로 나가거나, 서로 겹치거나, 톱니에 닿거나, 영어 화면에 한글이 남지 않는지 (tools/ui/menu_check.gd).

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
			for f in Check.run(log, Vector2(sv.size), Check.has_gear(sv)):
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
