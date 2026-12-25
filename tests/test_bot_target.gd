extends GdUnitTestSuite
## 봇 22-사람 후보 2 (12-26): 누구에게 가나 (BotTarget). 방식이 없으면 앞 봇이 고른 적 그대로.

const SPOTS: PackedVector2Array = [Vector2(100, 0), Vector2(-300, 0), Vector2(-340, 30), Vector2(-320, -40), Vector2(0, 500)]
const TOUGH := [false, false, false, false, true]

var _style: String


func before_test() -> void:
	_style = BotTarget.STYLE


func after_test() -> void:
	BotTarget.STYLE = _style
	BotTarget.reset()


func test_styles_pick_different_enemies() -> void:
	assert_int(BotTarget.choose("", SPOTS, TOUGH, Vector2.ZERO)).is_equal(0)
	assert_int(BotTarget.choose("crowd", SPOTS, TOUGH, Vector2.ZERO)).is_equal(1)
	assert_int(BotTarget.choose("strong", SPOTS, TOUGH, Vector2.ZERO)).is_equal(4)


func test_strong_without_a_tough_one_is_nearest() -> void:
	assert_int(BotTarget.choose("strong", SPOTS, [false, false, false, false, false], Vector2.ZERO)).is_equal(0)
	assert_int(BotTarget.choose("crowd", PackedVector2Array(), [], Vector2.ZERO)).is_equal(-1)


func test_far_pack_is_not_worth_the_walk() -> void:
	var far: PackedVector2Array = [Vector2(50, 0), Vector2(-600, 0), Vector2(-620, 0)]
	assert_int(BotTarget.choose("crowd", far, [false, false, false], Vector2.ZERO)).is_equal(0)


func test_pack_size() -> void:
	assert_int(BotTarget.pack_of(SPOTS, 1)).is_equal(3)
	assert_int(BotTarget.pack_of(SPOTS, 0)).is_equal(1)


func test_no_style_leaves_the_old_choice() -> void:
	BotTarget.STYLE = ""
	BotTarget.reset()
	var near: Enemy = auto_free(load("res://scenes/enemy.tscn").instantiate())
	assert_object(BotTarget.pick(null, [], null, near, 1.0)).is_same(near)
	assert_int(int(BotTarget.c["picks"])).is_equal(0)
