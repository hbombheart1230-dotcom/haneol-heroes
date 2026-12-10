extends GdUnitTestSuite
## 같이 싸우기 짝 말: 12쌍 × 3줄 데이터, 줄 세우기(마지막 줄은 주인이 떠난 뒤), 이야기 끔이면 안 띄움.

const HEROES: Array[StringName] = [&"yi_sun_sin", &"gwanggaeto", &"sejong", &"shin_saimdang"]


func after_test() -> void:
	GameSettings.story_enabled = true


func test_twelve_pairs_three_lines_each() -> void:
	var set_ := HeroPairLines.get_default()
	assert_object(set_).is_not_null()
	assert_int(set_.entries.size()).is_equal(12)
	for g in HEROES:
		for o in HEROES:
			var ls := set_.lines_for(g, o)
			if g == o:
				assert_int(ls.size()).is_equal(0)
			else:
				assert_int(ls.size()).is_equal(3)
				for l in ls:
					assert_str(l).is_not_empty()


func test_direction_matters() -> void:
	var set_ := HeroPairLines.get_default()
	assert_str(set_.lines_for(&"sejong", &"yi_sun_sin")[0]).is_equal("전하, 파도가 거칩니다. 제 뒤로 서십시오.")
	assert_str(set_.lines_for(&"yi_sun_sin", &"sejong")[0]).is_equal("장군, 그대 이름도 이 글자로 적어 두겠소.")


func test_unknown_pair_is_empty() -> void:
	assert_int(HeroPairLines.get_default().lines_for(&"nobody", &"sejong").size()).is_equal(0)


func test_queue_holds_last_line_until_owner_leaves() -> void:
	var q := PairLineQueue.new()
	q.start(PackedStringArray(["a", "b", "c"]))
	assert_str(q.take(true)).is_equal("a")
	assert_str(q.take(true)).is_equal("b")
	assert_str(q.take(true)).is_equal("")
	assert_int(q.pending()).is_equal(1)
	assert_str(q.take(false)).is_equal("c")
	assert_int(q.pending()).is_equal(0)
	assert_str(q.take(false)).is_equal("")


func test_queue_with_only_first_line_does_not_wait() -> void:
	var q := PairLineQueue.new()
	q.start(PackedStringArray(["a"]))
	assert_str(q.take(true)).is_equal("a")


func test_button_queues_pair_lines_only_when_story_on() -> void:
	var b: HomeSummonButton = auto_free(HomeSummonButton.new())
	b.main = auto_free(_FakeMain.new())
	b.rules.home = load("res://data/heroes/sejong.tres")
	GameSettings.story_enabled = true
	b._start_pair_lines()
	assert_int(b.pair_queue.pending()).is_equal(3)
	GameSettings.story_enabled = false
	b._start_pair_lines()
	assert_int(b.pair_queue.pending()).is_equal(0)


func _button() -> HomeSummonButton:
	var b: HomeSummonButton = auto_free(HomeSummonButton.new())
	b.main = auto_free(_FakeMain.new())
	b.rules.home = load("res://data/heroes/sejong.tres")
	b.data = b.rules.data  # _ready 없이 쓰므로 직접
	GameSettings.story_enabled = true
	b._start_pair_lines()
	return b


func test_button_shows_pair_lines_one_after_another() -> void:
	var b := _button()
	b._next_pair_line()
	assert_str(b.line).is_equal(HeroPairLines.get_default().lines_for(&"yi_sun_sin", &"sejong")[0])
	assert_float(b._line_left).is_greater(0.0)
	var first := b.line
	b._next_pair_line()  # 앞 줄이 아직 떠 있으면 다음 줄은 기다린다
	assert_str(b.line).is_equal(first)


func test_turning_story_off_mid_fight_stops_pair_lines() -> void:
	var b := _button()
	b._next_pair_line()  # 줄이 떠 있는 상태에서 끈다
	assert_str(b.line).is_not_empty()
	GameSettings.story_enabled = false
	b._next_pair_line()
	assert_str(b.line).is_empty()
	assert_int(b.pair_queue.pending()).is_equal(0)


class _FakeMain extends Node:
	var player = _FakePlayer.new()


class _FakePlayer extends RefCounted:
	var hero: HeroData = load("res://data/heroes/yi_sun_sin.tres")
