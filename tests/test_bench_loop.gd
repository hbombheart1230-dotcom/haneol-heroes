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


func test_tog_default_empty_and_read_from_file() -> void:
	assert_str(BenchLoop.parse_cfg("")["tog"]).is_equal("")
	assert_str(BenchLoop.parse_cfg("tog=oidang_fx/0;move_fx/1\n")["tog"]).is_equal("oidang_fx/0;move_fx/1")
	assert_str(BenchLoop.parse_cfg("")["split"]).is_equal("0")


## 구간별 줄 (BenchSeg.line): 초·평균·p95·느린 수·분당 — bench_phone.py SEG 정규식이 읽는 모양.
func test_seg_line_format() -> void:
	var seg := load("res://tools/bench/bench_seg.gd")
	var ms := [10.0, 20.0, 60.0, 40.0]
	var s := [4, 130.0, 1, 2, ms]
	assert_str(seg.line(3, "chochungdo", "w6 b1", s)).is_equal(
		"[benchseg] 3 chochungdo w6 b1 frames 4 sec 0.1 avg 32.5 p95 60.0 slow50 1 slow33 2 per_min50 461.5")


## 광폭 기운을 잴 때만 우두머리 칸을 셋으로 나눈다 (평소 줄은 예전 그대로 b0·b1).
func test_boss_part_splits_frenzy_only_when_asked() -> void:
	var seg := preload("res://tools/bench/bench_seg.gd")
	var e: Enemy = auto_free(load("res://scenes/enemy.tscn").instantiate())
	e.data = load("res://data/enemies/tsushima_pirate_chief.tres")
	add_child(e)
	assert_int(seg.boss_part([], true)).is_equal(0)
	assert_int(seg.boss_part([e], true)).is_equal(1)
	e.phase_invuln = 1.0
	assert_int(seg.boss_part([e], false)).is_equal(1)
	assert_int(seg.boss_part([e], true)).is_equal(2)
