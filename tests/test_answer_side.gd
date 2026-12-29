extends GdUnitTestSuite
## 필살 답 글은 위쪽에 선 대장을 덮지 않는다 (AnswerSide, 12-29).

const VP := Vector2(720, 1280)
const HERO := Rect2(320, 560, 80, 120)


func test_the_word_goes_to_the_empty_side() -> void:
	var box := AnswerSide.plate_of("내달려라 어서", 84)
	var up := Rect2(260, 130, 200, 260)
	assert_float(AnswerSide.choose(Rect2(260, 600, 200, 200), HERO, VP, box, AnswerSide.TOP)).is_equal(AnswerSide.TOP)  # 위가 비었으면 늘 자리
	assert_float(AnswerSide.choose(up, HERO, VP, box, AnswerSide.TOP)).is_equal(AnswerSide.LOW)
	assert_float(AnswerSide.choose(Rect2(0, 130, 40, 260), HERO, VP, box, AnswerSide.TOP)).is_equal(AnswerSide.TOP)  # 옆에 비켜 선 대장은 안 걸린다
	assert_float(AnswerSide.choose(up, Rect2(320, 860, 80, 120), VP, box, AnswerSide.TOP)).is_equal(AnswerSide.TOP)  # 아래엔 영웅: 늘 자리


func test_following_words_do_not_hop_around() -> void:
	var box := AnswerSide.plate_of("내달려라 어서", 84)
	assert_float(AnswerSide.choose(Rect2(300, 500, 100, 100), HERO, VP, box, AnswerSide.LOW)).is_equal(AnswerSide.LOW)
	assert_float(AnswerSide.choose(Rect2(260, 800, 200, 260), HERO, VP, box, AnswerSide.LOW)).is_equal(AnswerSide.TOP)


## 실제 글: 대장이 위 띠 자리에 서 있으면 아래에, 다른 높이를 청한 글은 그대로.
func test_a_real_word_moves_and_stays_put() -> void:
	var b: Enemy = auto_free((load("res://scenes/enemy.tscn") as PackedScene).instantiate())
	b.data = load("res://data/enemies/myeongnyang_kurushima.tres")
	add_child(b)
	b.set_physics_process(false)
	var vp := b.get_viewport_rect().size
	b.global_position = Vector2(vp.x * 0.5, vp.y * AnswerSide.TOP + 40.0)
	BigBeatCueView.stagger(b, "내달려라", 2.0, 84, AnswerSide.TOP)
	var v := BigBeatCueView.of(b)
	assert_float(v.stagger_y).is_equal(AnswerSide.LOW)
	b.global_position = Vector2(vp.x * 0.5, vp.y * 3.0)
	v._process(0.1)
	assert_float(v.stagger_y).is_equal(AnswerSide.LOW)  # 떠 있는 글은 안 움직인다
	b.global_position = Vector2(vp.x * 0.5, vp.y * 3.0)
	BigBeatCueView.dismiss(b)
	BigBeatCueView.stagger(b, "이", 0.85, 110, AnswerSide.TOP)  # 잠깐 끊겼다 이어진 글도 제자리에
	assert_float(BigBeatCueView.of(b).stagger_y).is_equal(AnswerSide.LOW)
	BigBeatCueView.stagger(b, "일렀다", 0.6, 28)
	assert_float(BigBeatCueView.of(b).stagger_y).is_equal(0.62)
	BigBeatCueView.dismiss(b)


## '피했다'와 그 아래 한마디도 같은 규칙으로 비켜난다. 한마디가 있으면 그 자리까지 센다.
func test_the_dodged_word_steps_aside_too() -> void:
	var b: Enemy = auto_free((load("res://scenes/enemy.tscn") as PackedScene).instantiate())
	b.data = load("res://data/enemies/noryang_shimazu.tres")
	add_child(b)
	b.set_physics_process(false)
	var vp := b.get_viewport_rect().size
	b.global_position = Vector2(vp.x * 0.5, vp.y * 3.0)
	BigBeatCueView.dodged(b, "반격하면 기세가 꺾인다")
	assert_float(BigBeatCueView.of(b).stagger_y).is_equal(AnswerSide.TOP)
	BigBeatCueView.dismiss(b)
	b.remove_meta(AnswerSide.LAST)
	b.global_position = Vector2(vp.x * 0.5, vp.y * AnswerSide.TOP + 40.0)
	BigBeatCueView.dodged(b, "반격하면 기세가 꺾인다")
	assert_float(BigBeatCueView.of(b).stagger_y).is_equal(AnswerSide.LOW)
	BigBeatCueView.dismiss(b)
	var one := BigBeatCueView.dodge_plate("", VP.x)
	var two := BigBeatCueView.dodge_plate("반격하면 기세가 꺾인다", VP.x)
	assert_bool(two.encloses(one)).is_true()
	assert_float(two.end.y).is_greater(one.end.y + 30.0)
