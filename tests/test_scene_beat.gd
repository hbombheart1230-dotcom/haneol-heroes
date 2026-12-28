extends GdUnitTestSuite
## 장면 끝 박자 (SceneBeat·HurtVignette 번짐·물결 끝 글, 사용자 12-08 "간격이 너무 짧아"): 박자는 판 시계로 재어 늘어나기만 하고
## (멈춤·앱 내림 동안 안 흐름, 슬로모션에 안 느려짐 — 18.8 Codex high), 화면 없는 실행(시험·시뮬)에서는 꺼져 있어 패가 예전처럼 바로 열린다.
## 숫자는 데이터에서 읽는다.

var _t := 100.0


func before_test() -> void:
	_t = 100.0
	EnemyAttack.clock = func() -> float: return _t  # 판 시계를 손으로 (시뮬과 같은 결정적 시계)


func after_test() -> void:
	EnemyAttack.clock = Callable()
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
	assert_float(SceneBeat.left()).is_equal_approx(1.2, 0.001)
	assert_bool(SceneBeat.busy()).is_true()
	SceneBeat.reset()
	assert_bool(SceneBeat.busy()).is_false()


## 판 시계가 멈춰 있으면(일시 정지·앱 내림) 실제 시간이 얼마나 흘러도 박자가 안 줄고, 판 시계가 흐른 만큼만 준다.
func test_beat_runs_on_fight_clock_not_wall() -> void:
	SceneBeat.enabled = true
	SceneBeat.reset()
	SceneBeat.hold(0.8)
	await get_tree().create_timer(0.3).timeout  # 실제 시간만 흐름 (판 시계 그대로)
	assert_float(SceneBeat.left()).is_equal_approx(0.8, 0.001)
	_t += 0.5
	assert_float(SceneBeat.left()).is_equal_approx(0.3, 0.001)
	_t += 0.3
	assert_bool(SceneBeat.busy()).is_false()


## 화면 박자 시계: 슬로모션 배율은 되돌리고(보이는 박자 그대로), 앱 내림 뒤 긴 한 프레임은 MAX_STEP까지만.
func test_beat_clock_ignores_slowmo_and_caps_long_frame() -> void:
	assert_float(FightClock.beat_step(0.35 / 60.0, 0.35)).is_equal_approx(1.0 / 60.0, 0.0001)
	assert_float(FightClock.beat_step(30.0, 1.0)).is_equal(FightClock.MAX_STEP)
	assert_float(FightClock.beat_step(0.0, 0.0)).is_equal(0.0)


## 패는 박자가 끝난 프레임에 열리고, 그 전에는 기다림(고르는 중)으로 친다.
func test_offer_waits_for_beat_then_opens() -> void:
	SceneBeat.enabled = true
	SceneBeat.reset()
	var m := _FakeMain.new()
	add_child(m)
	SceneBeat.hold(0.8)
	RunOffers.offer_after_beat(m)
	assert_bool(m.offer_wait).is_true()
	RunOffers.poll_beat(m)
	assert_bool(m.offer_wait).is_true()  # 판 시계가 안 흘렀다
	_t += 0.8
	m.state.playing = false  # 판이 끝났으면 기다림만 푼다 (offer_next 안 부름)
	RunOffers.poll_beat(m)
	assert_bool(m.offer_wait).is_false()
	m.free()


class _FakeState:
	var playing := true

	func is_playing() -> bool:
		return playing


class _FakeMain extends Node:
	var offer_wait := false
	var state := _FakeState.new()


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
	v.spread(1.0, 1.0)  # 차오른 채 판이 끝나 멈추면 결과 판 위에 남았다 (12-28): 바로 걷는다
	v.step(0.5)
	HurtVignette.clear_all(get_tree())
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
