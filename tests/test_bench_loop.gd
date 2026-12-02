extends GdUnitTestSuite
## 폰 끊김 측정 자동 플레이 설정 읽기 (BenchLoop.parse_cfg).


func test_defaults_cover_all_stages() -> void:
	var c := BenchLoop.parse_cfg("")
	for stage in String(c["stages"]).split(","):
		assert_bool(ResourceLoader.exists("res://data/stages/%s.tres" % stage)).override_failure_message(stage).is_true()
	assert_str(c["difficulty"]).is_equal("normal")


func test_file_then_args_override_and_junk_is_ignored() -> void:
	var c := BenchLoop.parse_cfg("stages=hansan_1592\r\nruns=3\nbogus=1\nlimit=\n", PackedStringArray(["runs=5", "--flag"]))
	assert_str(c["stages"]).is_equal("hansan_1592")
	assert_str(c["runs"]).is_equal("5")
	assert_str(c["limit"]).is_equal(BenchLoop.DEFAULTS["limit"])
	assert_bool(c.has("bogus")).is_false()
