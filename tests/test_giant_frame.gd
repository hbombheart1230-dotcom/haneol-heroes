extends GdUnitTestSuite
## 거인 화면 맞추기 (12-17 사용자 '응 그렇게 해 구루시마도 같이 보고'): 순수 계산 (목표·따라가기·배율·당김)과 자료·스위치.


func _d() -> GiantFrameData:
	return load(GiantFrameData.PATH) as GiantFrameData


func test_defaults_and_giant_list() -> void:
	var d := _d()
	assert_bool(d.enabled).is_true()
	assert_float(d.zoom_out).is_between(0.15, 0.2)
	assert_float(d.ease_time).is_equal_approx(0.6, 0.001)
	for id: StringName in [&"tsushima_pirate_chief", &"cc_frog", &"myeongnyang_kurushima", &"chochungdo2_mantis", &"mukpodo_squirrel"]:
		assert_bool(d.ids.has(id)).override_failure_message(String(id)).is_true()
		assert_bool(ResourceLoader.exists("res://data/enemies/%s.tres" % id)).is_true()
	assert_bool(d.ids.has(&"yodong_murongxi")).is_false()  # 모용희는 변신(GiantForm) 뒤부터


func test_want_only_near_live_giant() -> void:
	var d := _d()
	assert_float(GiantFrame.want(true, true, 400.0, d)).is_equal(1.0)
	assert_float(GiantFrame.want(true, true, d.near_px + 1.0, d)).is_equal(0.0)
	assert_float(GiantFrame.want(true, false, 400.0, d)).is_equal(0.0)
	assert_float(GiantFrame.want(false, true, 400.0, d)).is_equal(0.0)


func test_eases_in_and_back_within_ease_time() -> void:
	var d := _d()
	var k := 0.0
	for i in 36:  # 0.6초 (60fps)
		k = GiantFrame.step(k, 1.0, 1.0 / 60.0, d)
	assert_float(k).is_between(0.93, 0.97)
	for i in 36:
		k = GiantFrame.step(k, 0.0, 1.0 / 60.0, d)
	assert_float(k).is_less(0.07)


func test_zoom_and_pull() -> void:
	var d := _d()
	var rest := Vector2(0.9, 0.9)
	assert_vector(GiantFrame.zoom_for(rest, 0.0, d)).is_equal(rest)
	assert_float(GiantFrame.zoom_for(rest, 1.0, d).x).is_equal_approx(0.9 / (1.0 + d.zoom_out), 0.0001)
	var near := GiantFrame.pull_for(Vector2.ZERO, Vector2(0, -400), 1.0, d)
	assert_float(near.y).is_equal_approx(-400.0 * d.bias, 0.01)  # 거인 쪽 (위)
	var far := GiantFrame.pull_for(Vector2.ZERO, Vector2(0, -5000), 1.0, d)
	assert_float(far.length()).is_equal_approx(d.bias_max, 0.01)
	assert_vector(GiantFrame.pull_for(Vector2.ZERO, Vector2(0, -400), 0.0, d)).is_equal(Vector2.ZERO)


func test_not_in_sims() -> void:
	GameTime.clock = func() -> int: return 0
	var e: Enemy = auto_free(load("res://scenes/enemy.tscn").instantiate())
	e.data = load("res://data/enemies/tsushima_pirate_chief.tres") as EnemyData
	assert_object(GiantFrame.attach(e)).is_null()
	GameTime.clock = Callable()


func test_switch_listed() -> void:
	var found := false
	for it in TestToggles.items():
		if StringName(String(it.get("id", ""))) == &"giant_frame":
			found = it.get("res", "") == GiantFrameData.PATH and it.get("prop", "") == "enabled"
	assert_bool(found).is_true()
