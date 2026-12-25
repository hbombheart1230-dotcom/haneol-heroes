extends GdUnitTestSuite
## 봇이 부르기 단추를 스스로 누르기 (12-26, BotAlly): 언제 부를 만한가, 누가 언제 부르나, 저절로 누르는 틱 끄기.

var _keep: String


func before_test() -> void:
	_keep = BotAlly.MODE
	BotAlly.reset()


func after_test() -> void:
	BotAlly.MODE = _keep
	BotAlly.reset()


func _p(bar: float, wait: float, noise: float = 0.0) -> Dictionary:
	return {"al_bar": bar, "al_wait": wait, "al_noise": noise}


func test_off_by_default() -> void:
	BotAlly.MODE = ""
	assert_bool(BotAlly.on()).is_false()
	assert_bool(BotAlly.pressing(0.0)).is_false()
	var p := {}
	BotAlly.add_axes(p, 3)
	assert_dict(p).is_empty()


func test_worth_follows_what_the_button_does() -> void:
	assert_float(BotAlly.worth(false, 1, true, true, false)).is_greater_equal(1.0)  # 대장 = 함께 싸우기
	assert_float(BotAlly.worth(true, 1, true, true, false)).is_less(0.3)  # 아군 장면은 대장에게 피해 0
	assert_float(BotAlly.worth(true, 10, false, false, false)).is_equal_approx(1.0, 0.001)
	assert_float(BotAlly.worth(false, 3, false, false, true)).is_greater(BotAlly.worth(false, 3, false, false, false))


func test_calls_waits_for_a_moment_then_gives_up_waiting() -> void:
	var p := _p(1.0, 60.0)
	assert_bool(BotAlly.calls(p, 0.3, 0.0, false, 3, 0.0)).is_false()
	assert_bool(BotAlly.calls(p, 1.1, 0.0, false, 9, 0.0)).is_true()
	assert_bool(BotAlly.calls(p, 0.3, 50.0, false, 3, 0.0)).is_true()
	assert_bool(BotAlly.calls(p, 0.6, 0.0, true, 6, 0.0)).is_true()  # 다시 차는 것을 아는 사람은 마지막 물결에 아끼지 않는다
	assert_bool(BotAlly.calls(p, 0.0, 999.0, true, 0, 0.0)).is_false()  # 아무도 없으면 안 부른다


func test_people_differ_and_skill_steadies() -> void:
	BotAlly.MODE = "1"
	var v := {}
	for i in BotPersona.PANEL:
		var p := {}
		BotAlly.add_axes(p, i)
		assert_array(p.keys()).contains_exactly_in_any_order(BotAlly.AXES.keys())
		for k: String in BotAlly.AXES:
			assert_float(float(p[k])).is_between(float(BotAlly.AXES[k][0]), float(BotAlly.AXES[k][1]))
		v[i] = p
	assert_float(float(v[20]["al_noise"])).is_less(float(v[21]["al_noise"]))
	assert_float(float(v[20]["al_know"])).is_greater(0.5)
	assert_float(float(v[21]["al_know"])).is_less(0.5)


## 저절로 누르는 틱은 켰을 때만 꺼진다 (단추가 준비된 뒤에도).
func test_auto_press_is_off_only_when_asked() -> void:
	for want: String in ["", "1", "none"]:
		BotAlly.MODE = want
		var b := AllyCallButton.new()
		BotAlly.on_node(b)
		add_child(b)
		assert_bool(b.is_physics_processing()).is_equal(want == "")
		b.free()
