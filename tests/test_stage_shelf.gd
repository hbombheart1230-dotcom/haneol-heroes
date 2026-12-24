extends GdUnitTestSuite
## 메모리 다이어트 (12-24): 판 장면은 전장 이름표(StageCard)만 물고, 진짜 전장은 쓸 때 하나만 읽는다 (StageShelf).

const MAIN := "res://scenes/main.tscn"


func _cards() -> Array:
	var m: Node = auto_free((load(MAIN) as PackedScene).instantiate())
	return m.stages


## 카드와 진짜 전장의 글·그림·노래·대장 이름이 같다 (전장 글을 고치고 카드를 안 고치면 여기서 잡힌다).
func test_cards_match_the_real_stages() -> void:
	var cards := _cards()
	assert_int(cards.size()).is_equal(12)
	for c: StageTheme in cards:
		assert_bool(c is StageCard).is_true()
		var st := load((c as StageCard).full_path) as StageTheme
		for k in ["id", "year_label", "title", "subtitle", "hero_hint", "card_art"]:
			assert_that(c.get(k)).override_failure_message("%s: %s가 다름" % [c.resource_path, k]).is_equal(st.get(k))
		assert_str(c.boss.display_name).is_equal(st.boss.display_name)
		assert_object(StageShelf.song_of(c)).is_same(st.song)


## 판 장면에서 글로 따라가는 자료에 진짜 전장이 없다 (누가 다시 물면 모든 판이 열두 전장 그림을 진다).
func test_the_run_scene_does_not_pull_in_whole_stages() -> void:
	var seen := {}
	var todo := [MAIN]
	var re := RegEx.create_from_string("\\[ext_resource[^\\]]*path=\"(res://[^\"]+)\"")
	while not todo.is_empty():
		var p: String = todo.pop_back()
		if seen.has(p) or not p.get_extension() in ["tres", "tscn"]:
			continue
		seen[p] = true
		for m in re.search_all(FileAccess.get_file_as_string(p)):
			todo.append(m.get_string(1))
	var whole := seen.keys().filter(func(p: String) -> bool: return p.get_base_dir() == "res://data/stages")
	assert_array(whole).is_empty()


func test_shelf_keeps_only_the_stage_in_use() -> void:
	var cards := _cards()
	var a := StageShelf.full(cards[0])
	assert_str(a.resource_path).is_equal((cards[0] as StageCard).full_path)
	assert_object(StageShelf.full(cards[0])).is_same(a)
	assert_object(StageShelf.full(a)).is_same(a)  # 이미 진짜면 그대로
	var old: WeakRef = weakref(a)
	a = null
	var b := StageShelf.full(cards[1])
	assert_object(b).is_not_null()
	assert_object(old.get_ref()).is_null()  # 앞 전장은 놓였다
