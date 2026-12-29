extends GdUnitTestSuite
## 큰 기술 단추를 켜면 아래 답 글과 아군 배가 단추 위로 비킨다, 끄면(기본) 자리 그대로 (12-29).

const HERO := Rect2(320, 560, 80, 100)
const BOSS_UP := Rect2(260, 130, 200, 260)

var _was: bool


func before_test() -> void:
	_was = GameSettings.skill_button_enabled


func after_test() -> void:
	GameSettings.skill_button_enabled = _was


func test_room_matches_the_real_button() -> void:
	var tc: TouchController = auto_free(TouchController.new())
	assert_float(BigButtonRoom.UP).is_equal(tc.skill_button_offset.y + tc.skill_button_radius)


func test_low_word_sits_above_the_button() -> void:
	for vp: Vector2 in [Vector2(720, 1280), Vector2(720, 1680), Vector2(1152, 1280)]:
		var hero := Rect2(HERO.position + (vp - Vector2(720, 1280)) * 0.5, HERO.size)
		var up := Rect2(BOSS_UP.position + Vector2((vp.x - 720) * 0.5, 0), Vector2(200, 400))
		for text: String in ["내달려라 어서", "떨어지는 자리에서\n오이당 쪽으로 내달려라"]:
			var plate := AnswerSide.plate_of(text, 58)
			GameSettings.skill_button_enabled = false
			assert_float(AnswerSide.choose(up, hero, vp, plate, AnswerSide.TOP)).is_equal(AnswerSide.LOW)
			GameSettings.skill_button_enabled = true
			var y := AnswerSide.choose(up, hero, vp, plate, AnswerSide.TOP)
			assert_float(y).override_failure_message("%s %s" % [vp, text]).is_between(0.5, AnswerSide.LOW)
			assert_float(vp.y * y + plate.end.y).is_less_equal(vp.y - BigButtonRoom.UP)
			assert_float(AnswerSide.choose(Rect2(), hero, vp, plate, y)).is_equal(y)  # 이어지는 글은 제자리


## 오른쪽 배들은 묶음째 작아져 단추 위에 선다: 서로 더 겹치지 않고, 뒤가 드러나지 않고, 왼쪽 배는 그대로. 진짜 그리는 틀로 본다.
func test_right_ships_stand_above_the_button() -> void:
	for path: String in ["wing_hansan", "fire_spread"]:
		var b: AllyBowsData = load("res://data/vfx/ally/setpiece/%s.tres" % path).bows
		var host: Node2D = auto_free(Node2D.new())
		add_child(host)
		var bows := AllyBows.new(host, b, null)
		var h := host.get_viewport_rect().size.y
		bows.reset(Rect2(-300, -500, 660, 660.0 * h / 720.0), 1.5)
		var u := b.leave.x
		for i in b.count():
			var size := AllyBows.size_of(b, i, bows.view.size)
			GameSettings.skill_button_enabled = false
			var off := bows.frame(i, u, 0.0)
			GameSettings.skill_button_enabled = true
			var on := bows.frame(i, u, 0.0)
			if b.side[i] < 0:
				assert_that(on).is_equal(off)
				continue
			var low := on * Rect2(-size * Vector2(b.solid, 0.5), size * Vector2(b.solid, 1.0))
			for x: float in [-0.52, 0.0]:  # 화면 안에 보이는 밑동
				var y := ((on * (Vector2(x, 0.5) * size)).y - bows.view.position.y) / bows.view.size.y * h
				assert_float(y).override_failure_message("%s 배 %d 밑동 %.0f" % [path, i, y]).is_less_equal(h - BigButtonRoom.UP + 4.0)
			assert_float(low.end.x).override_failure_message("%s 배 %d 뒤가 드러남" % [path, i]).is_greater_equal(bows.view.end.x)
			for j in i:
				if b.side[j] > 0:
					var k := on.get_scale().y / off.get_scale().y
					var gap_on := absf(on.origin.y - bows.frame(j, u, 0.0).origin.y)
					GameSettings.skill_button_enabled = false
					var gap := absf(off.origin.y - bows.frame(j, u, 0.0).origin.y)
					GameSettings.skill_button_enabled = true
					assert_float(gap_on).is_equal_approx(gap * k, 0.5)


## 높이를 스스로 정한 글(이만주 "제 덫에 걸렸다!")도 단추 위로.
func test_words_with_their_own_height_rise_too() -> void:
	var b: Enemy = auto_free((load("res://scenes/enemy.tscn") as PackedScene).instantiate())
	add_child(b)
	b.set_physics_process(false)
	var plate := AnswerSide.plate_of("제 덫에 걸렸다!", 84)
	var h := b.get_viewport_rect().size.y
	GameSettings.skill_button_enabled = false
	assert_float(AnswerSide.pick(b, 0.72, plate, 1.0)).is_equal(0.72)
	GameSettings.skill_button_enabled = true
	assert_float(AnswerSide.pick(b, 0.72, plate, 1.0) * h + plate.end.y).is_less_equal(maxf(h - BigButtonRoom.UP, h * 0.3 + plate.end.y))
