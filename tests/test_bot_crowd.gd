extends GdUnitTestSuite
## 무리에 4번 쓰기 (BotCrowd): 기본은 꺼짐, 모인 수·중장으로 정한다, 센 수는 물결별.


func test_off_by_default() -> void:
	assert_bool(BotCrowd.ON).is_equal(OS.get_environment("HH_BOT_CROWD") == "1")


func test_worth() -> void:
	assert_bool(BotCrowd.worth(3, 0, 5.0)).is_false()
	assert_bool(BotCrowd.worth(5, 0, 5.0)).is_true()
	assert_bool(BotCrowd.worth(3, 1, 5.0)).is_true()


func test_counts_by_wave() -> void:
	BotCrowd.reset()
	var ch := SimCharge.new()
	ch.casts = 1
	BotCrowd.saw(ch, "w1", false)
	BotCrowd.saw(ch, "w1", false)
	ch.casts = 2
	ch.long_casts = 1
	BotCrowd.saw(ch, "w2", true)
	assert_array(BotCrowd.c["w1"]).is_equal([1, 0, 0])
	assert_array(BotCrowd.c["w2"]).is_equal([1, 1, 1])
	BotCrowd.reset()
