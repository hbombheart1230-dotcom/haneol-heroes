extends GdUnitTestSuite
## 맞은 순간만 쓰는 신호 (HurtCue·HurtCueData·HapticPlayer.hurt, 12-25 "언제 맞았는지를 잘 모르겠어"):
## 어두워짐 시간표·층·간격, 두 박자 진동과 내 진동 쉼, 시뮬에서는 아무것도 안 함.

var _was_on := true


func before_test() -> void:
	_was_on = GameSettings.haptics_enabled
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.haptics_enabled = true
	Haptics.last = []
	GameTime.film_ms = 100000


func after_test() -> void:
	GameSettings.haptics_enabled = _was_on
	GameTime.film_ms = -1
	GameTime.clock = Callable()
	HeroOcclusion.hero_covered = false
	Feedback.instance = null
	GameTime.reset()


func _feedback() -> Feedback:
	var f: Feedback = auto_free(Feedback.new())
	f.sfx_enabled = false
	add_child(f)
	return f


func _player() -> Player:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = preload("res://data/heroes/yi_sun_sin.tres")
	add_child(p)
	return p


func _cue(p: Player) -> HurtCue:
	return auto_free(HurtCue.attach(self, p)) as HurtCue


func test_veil_is_instant_short_and_two_sizes() -> void:
	var d := HurtCueData.get_default()
	assert_float(d.veil_at(0.0, false)).is_equal(1.0)  # 맞은 틀에 바로
	assert_float(d.veil_at(d.hold + d.fade + 0.001, false)).is_equal(0.0)
	assert_float(d.veil_at(d.hold + 0.01, true)).is_greater(d.veil_at(d.hold + 0.01 + d.fade * 0.5, false))  # 큰 맞음이 더 오래
	assert_float(d.hold_big + d.fade).is_less_equal(0.4)  # 싸움을 가리지 않게 짧다
	assert_float(d.veil.get_luminance()).is_less(0.1)


## 막은 내 기술 그림 위, 날아오는 탄·예고 아래. 영웅은 막 위.
func test_layers_keep_warnings_bright() -> void:
	var d := HurtCueData.get_default()
	assert_int(d.veil_z).is_greater(HurtFeelData.get_default().over_fx_z)
	assert_int(d.veil_z).is_less(ShotTrailData.default().shot_z)
	assert_int(d.hero_z).is_greater(d.veil_z)
	assert_int(d.hero_z).is_less(21)  # 예고 채움(21)·테(22) 아래


func test_hit_shows_then_clears_and_lifts_hero() -> void:
	var c := _cue(_player())
	assert_bool(c.visible).is_false()
	c.player.apply_hit(5)
	assert_bool(c.visible).is_true()
	assert_float(c.veil_now()).is_equal(1.0)
	assert_int(HurtCue.lift_z).is_equal(c.data.hero_z)
	GameTime.film_ms += 1000
	c._step()
	assert_bool(c.visible).is_false()
	assert_int(HurtCue.lift_z).is_equal(0)


## 이어 맞기 (1초에 두세 번): 완전히 어두워지는 것은 처음 한 번, 그 뒤로는 옅은 어두움이 끊기지 않고 이어진다.
func test_chained_hits_stay_dim_without_flicker() -> void:
	for step_ms: int in [300, 420, 600]:
		GameTime.film_ms += 5000
		var c := _cue(_player())
		var full := 0
		var was := 0.0
		for t in range(0, 4000, 10):
			if t % step_ms == 0:
				c.show_hit(t % (step_ms * 3) == 0)
			else:
				c._step()
			var k := c.veil_now()
			if k >= 0.99 and was < 0.99:
				full += 1
			elif t > 0:
				assert_float(absf(k - was)).is_less(0.12)  # 한 틀에 튀지 않는다
			if t > step_ms + 200:
				assert_float(k).is_equal_approx(c.data.chain_level, 0.001)
			was = k
			GameTime.film_ms += 10
		assert_int(full).is_equal(1)
		GameTime.film_ms += int((c.data.gap + c.data.fade) * 1000.0) + 10
		c._step()
		assert_float(c.veil_now()).is_equal(0.0)
		c.show_hit(false)
		assert_float(c.veil_now()).is_equal(1.0)  # 쉬었다 맞으면 다시 제대로


## 가장 짧은 맞는 간격(맞은 뒤 무적)보다 진동 무늬·소리가 짧아 이어 맞아도 겹쳐 울리지 않는다.
func test_haptic_and_sound_end_before_the_next_hit_can_land() -> void:
	var d := HurtCueData.get_default()
	for id: String in ["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"]:
		var h: HeroData = load("res://data/heroes/%s.tres" % id)
		var gap := HurtResponse.invuln_for(1, 100, h.hurt_invuln_time, Feedback.feel_data().reaction_data())
		assert_float(d.haptic_big.length()).is_less(gap)
		assert_float(d.gap).is_greater(h.hurt_invuln_time)  # 이어 맞기로 알아본다
		for n: String in ["sfx/hurt_1", "sfx/hurt_2", "sfx_rich/hurt_1", "sfx_rich/hurt_2"]:
			assert_float((load("res://assets/audio/%s.wav" % n) as AudioStream).get_length()).is_less(gap)


## 걷힌 뒤 이어 맞아도 그림이 살아 있다 (0에서 스며 오르는 첫 틀에 꺼지지 않게).
func test_chained_hit_after_the_veil_cleared_still_shows() -> void:
	var c := _cue(_player())
	c.show_hit(false)
	GameTime.film_ms += 500
	c._step()
	assert_bool(c.visible).is_false()
	c.show_hit(false)
	assert_bool(c.visible).is_true()
	assert_bool(c.is_processing()).is_true()
	GameTime.film_ms += 150
	c._step()
	assert_float(c.self_modulate.a).is_equal_approx(c.data.chain_level, 0.001)


func test_sim_guard_and_light_hits_show_nothing() -> void:
	var c := _cue(_player())
	GameTime.clock = func() -> int: return 5000
	c.player.apply_hit(5)
	assert_bool(c.visible).is_false()
	GameTime.clock = Callable()
	PlayerHurt.light(c.player, 1, &"fire")
	assert_bool(c.visible).is_false()


## 필살 맞음은 제 연출이 맡는다.
func test_cancel_clears_and_dim_returns() -> void:
	var c := _cue(_player())
	c.show_hit(true)
	HurtCue.cancel()
	assert_bool(c.visible).is_false()
	assert_int(HurtCue.lift_z).is_equal(0)


## 큰 적에 가린 채 맞으면 막이 옅고 영웅은 올라오지 않는다.
func test_covered_hero_gets_a_thinner_veil() -> void:
	var c := _cue(_player())
	HeroOcclusion.hero_covered = true
	c.show_hit(false)
	assert_float(c.self_modulate.a).is_equal_approx(c.data.covered_mult, 0.001)


## 맞음 진동은 더 센 내 진동 바로 뒤에도 나가고, 그 뒤 잠깐 내 진동은 쉰다. 알림 진동은 나간다.
func test_hurt_haptic_always_goes_out_then_mine_rests() -> void:
	var fb := _feedback()
	assert_bool(fb.haptic(45, 1.0)).is_true()  # 반격
	Feedback.player_hurt(0.05)
	var small := HurtCueData.get_default().haptic.steps()
	assert_array(Haptics.last).is_equal([small[0][1], small[0][2]])
	fb._last_haptic = -INF
	assert_bool(fb.haptic(60, 1.0)).is_false()
	assert_bool(HapticPlayer.request(fb, 50, 0.8, true)).is_true()
	fb._haptic_rest = -INF
	fb._last_haptic = -INF
	assert_bool(fb.haptic(15, 0.5)).is_true()


func test_two_beats_stand_apart_from_my_single_pulses() -> void:
	var d := HurtCueData.get_default()
	var feel := Feedback.feel_data()
	for p: HapticPattern in [d.haptic, d.haptic_big]:
		var s := p.steps()
		assert_int(s.size()).is_equal(2)
		assert_int(p.gap_ms[0]).is_greater_equal(p.ms[0] + 40)  # 두 번으로 느껴지게 쉼
		assert_float(p.length()).is_less_equal(0.25)
	assert_float(d.haptic.length()).is_less(d.rest)
	assert_float(d.haptic_big.length()).is_less(d.rest_big)
	assert_float(d.haptic.ms[0] * d.haptic.amp[0] * 2.0).is_greater(feel.haptic_finisher_ms * feel.haptic_finisher_amp)
	assert_float(d.haptic_big.ms[0] * d.haptic_big.amp[0]).is_greater(d.haptic.ms[0] * d.haptic.amp[0] * 2.0)


func test_setting_off_silences_hurt() -> void:
	GameSettings.haptics_enabled = false
	var fb := _feedback()
	assert_bool(HapticPlayer.hurt(fb, true)).is_false()
	assert_array(Haptics.last).is_empty()
	assert_float(fb._haptic_rest).is_equal(-INF)


func test_waveform_has_rests_between_beats() -> void:
	var w := AndroidVibrator.waveform([[0.0, 40, 1.0], [0.095, 40, 0.5]])
	assert_array(w[0]).is_equal([40, 55, 40])
	assert_array(w[1]).is_equal([255, 0, 127])


func test_normal_hit_no_longer_uses_the_gold_edge() -> void:
	var p := _player()
	var v: HurtVignette = auto_free(HurtVignette.new())
	v.player = p
	add_child(v)
	p.hurt.emit(5)
	assert_float(v.strength()).is_equal(0.0)
	p.light_hurt.emit(1)
	assert_float(v.strength()).is_greater(0.0)


## 필살 범위·답 표식은 막보다 아래 층이라, 떠 있는 동안은 막이 아주 옅다.
func test_pilsal_warnings_keep_the_veil_thin() -> void:
	var c := _cue(_player())
	var warn: Node2D = auto_free(Node2D.new())
	add_child(warn)
	warn.add_to_group(HurtCue.LIT)
	c.show_hit(true)
	assert_float(c.self_modulate.a).is_equal_approx(c.data.lit_mult, 0.001)
	warn.visible = false
	c._step()
	assert_float(c.self_modulate.a).is_equal_approx(c.data.lit_mult, 0.001)  # 도중에 확 어두워지지 않는다
	GameTime.film_ms += 2000
	c.show_hit(true)
	assert_float(c.self_modulate.a).is_equal(1.0)


## 맞음 진동 뒤 쉼을 알 수 있다 (위험 진동은 그 뒤로 밀린다).
func test_resting_covers_the_whole_pattern() -> void:
	var fb := _feedback()
	assert_bool(HapticPlayer.resting(fb)).is_false()
	assert_bool(HapticPlayer.resting(null)).is_false()
	HapticPlayer.hurt(fb, true)
	assert_bool(HapticPlayer.resting(fb)).is_true()
