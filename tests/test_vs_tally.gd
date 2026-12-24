extends GdUnitTestSuite
## VsTally 측정 수정 (12-20): 피해를 실손실·넘친 몫·회복으로 나누고, 결과 줄 끝에 조건 꼬리, 카드 기록, 미측정 표시.


func test_overkill_is_split_from_real_loss() -> void:
	var t := VsTally.new()
	assert_int(t.record_damage(40, 17)).is_equal(23)  # 체력 17에 40 → 실손실 17, 넘침 23
	t.record_damage(10, 10)
	assert_int(t.taken).is_equal(27)
	assert_int(t.over).is_equal(23)
	t._on_healed(null, 0, 5, 0, 1.0, 5)
	var r := {}
	t.write(r)
	assert_int(int(r["taken"])).is_equal(27)
	assert_int(int(r["over"])).is_equal(23)
	assert_int(int(r["healed"])).is_equal(5)


func test_boss_wave_counts_the_same_real_loss() -> void:
	var t := VsTally.new()
	t.wave = "boss"
	t.record_damage(40, 17)
	assert_int(t.b_hits).is_equal(1)
	assert_int(t.b_taken).is_equal(17)


func test_line_carries_conditions_and_new_fields() -> void:
	var r := {"result": "WIN", "over": 3, "healed": 4, "hops": -1, "offscreen": -1,
		"_meta": {"mode": "game", "diff": "hard", "view": "720x1280", "speed": "x4", "limit": "600", "cards": "first", "human": "1"}}
	var l := VsTally.line("game", "hansan_1592/yi_sun_sin", 0.25, 11, r)
	assert_str(l).contains("hops -1, ")
	assert_str(l).contains("offscreen -1, ")
	assert_str(l).contains("over 3, healed 4")
	assert_str(l).contains("| meta build=")
	for part in ["mode=game", "diff=hard", "miss=0.25", "human=1", "view=720x1280", "speed=x4", "limit=600", "cards=first"]:
		assert_str(l).contains(part)


## build는 시험한 커밋 (12-24): 떼어 낸 HEAD, 가지, 작업 폴더 따로.
func test_build_reads_the_checked_out_commit() -> void:
	var d := "user://git_head_test"
	for sub: String in ["/a", "/b/refs/heads/x", "/c", "/b/worktrees/w"]:
		DirAccess.make_dir_recursive_absolute(d + sub)
	var put := func(p: String, s: String) -> void: FileAccess.open(d + p, FileAccess.WRITE).store_string(s + "\n")
	put.call("/a/HEAD", "aaaa1111")
	assert_str(VsTally.read_head(d + "/a")).is_equal("aaaa1111")
	put.call("/b/HEAD", "ref: refs/heads/x/y")
	put.call("/b/refs/heads/x/y", "bbbb2222")
	assert_str(VsTally.read_head(d + "/b")).is_equal("bbbb2222")
	put.call("/b/worktrees/w/HEAD", "ref: refs/heads/x/z")
	put.call("/b/worktrees/w/commondir", "../..")
	put.call("/b/packed-refs", "# pack\ncccc3333 refs/heads/x/z")
	put.call("/c/.git", "gitdir: " + ProjectSettings.globalize_path(d + "/b/worktrees/w"))
	assert_str(VsTally.read_head(d + "/c/.git")).is_equal("cccc3333")
	assert_str(VsTally.read_head(d + "/none")).is_equal("")


func test_cards_keep_offer_and_pick() -> void:
	var a := UpgradeDef.new()
	a.id = &"a"
	var b := UpgradeDef.new()
	b.id = &"b"
	var r := {}
	VsTally.note_cards(r, [a, b], 0)
	assert_str(VsTally.cards_line("game", "s", 0.2, 1, r)).ends_with("strategy first | a<a/b>")


func test_offscreen_unmeasured_without_camera() -> void:
	var t := VsTally.new()
	var r := {}
	t._unmeasured = 2
	t.write(r)
	assert_int(int(r["offscreen"])).is_equal(-1)
