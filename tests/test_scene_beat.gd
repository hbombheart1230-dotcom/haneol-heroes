extends GdUnitTestSuite
## 장면 끝 박자 (SceneBeat·HurtVignette 번짐·물결 끝 글, 사용자 12-08 "간격이 너무 짧아"): 박자는 실제 시간으로 늘어나기만 하고,
## 화면 없는 실행(시험·시뮬)에서는 꺼져 있어 패가 예전처럼 바로 열린다. 숫자는 데이터에서 읽는다.


func after_test() -> void:
	SceneBeat.enabled = DisplayServer.get_name() != "headless"
	SceneBeat.reset()


func test_headless_skips() -> void:
	SceneBeat.reset()
	if DisplayServer.get_name() == "headless":
		SceneBeat.hold(1.0)
		assert_bool(SceneBeat.busy()).is_false()


func test_hold_takes_longest_and_resets() -> void:
	SceneBeat.enabled = true
	SceneBeat.reset()
	SceneBeat.hold(0.3)
	SceneBeat.hold(1.2)
	SceneBeat.hold(0.5)  # 짧은 것이 긴 것을 줄이지 않는다
	assert_float(SceneBeat.left()).is_between(1.0, 1.2)
	assert_bool(SceneBeat.busy()).is_true()
	SceneBeat.reset()
	assert_bool(SceneBeat.busy()).is_false()


func test_spread_rises_holds_and_fades() -> void:
	var v: HurtVignette = auto_free(HurtVignette.new())
	add_child(v)
	v.spread(1.0, 1.0)
	assert_float(v.strength()).is_equal(0.0)  # 처음엔 없음
	v.step(0.5)
	var full := v.strength()
	assert_float(full).is_greater(0.0)
	v.flash(0.5)  # 가벼운 맞음이 번짐을 덮지 않는다
	assert_float(v.strength()).is_equal(full)
	v.step(0.45)
	assert_float(v.strength()).is_less(full)  # 끝에 빠진다
	v.step(0.1)
	assert_float(v.strength()).is_equal(0.0)


func test_wave_clear_title_and_values() -> void:
	var b := WaveBanner.new()
	b.request_clear(0)
	var d := WaveBannerData.default()
	assert_str(b.title()).is_equal(d.clear_format % d.title_for(0))
	assert_bool(b.is_showing()).is_true()
	var f := Feedback.feel_data()
	assert_float(f.wave_end_beat).is_between(0.3, 1.5)
	assert_float(f.elite_beat).is_between(0.8, 2.0)
	assert_float(DeathBeatData.get_default().slow_time).is_between(1.5, 2.0)
	assert_float((auto_free(UpgradeCards.new()) as UpgradeCards).input_delay).is_greater_equal(0.5)  # 뜬 뒤 0.5초는 누름 무시


## 물결 끝 글 띠 아래로 연타 글씨가 겹치지 않는다 (12-08 촬영: '38타'가 '첫째 물결 끝' 띠 위에 보였음).
func test_combo_hides_under_wave_clear() -> void:
	var layer: CanvasLayer = auto_free(CanvasLayer.new())  # main.tscn과 같은 모양: HUD(CanvasLayer) 아래 HudView(Hud)·ComboCounter 형제
	var hud: Hud = Hud.new()
	hud.name = "HudView"
	var combo: ComboCounter = ComboCounter.new()
	layer.add_child(hud)
	layer.add_child(combo)
	add_child(layer)
	combo.add_hits(5)
	assert_bool(combo.text_rect().has_area()).is_true()
	hud.on_wave_clear(0)
	assert_bool(combo.text_rect().has_area()).is_false()
