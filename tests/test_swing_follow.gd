extends GdUnitTestSuite
## 평타 재생 곡선 (12-10 사용자 '광개토 연타 부자연스럽다' 안 가): 닿을 때까지 빠르게, 뒤는 다음 탭까지 흐름 (끝에서 얼지 않음).


func test_seconds_fast_to_contact_slow_after() -> void:
	assert_float(SwingFollow.seconds(0.15, 0.1875, 0.65)).is_equal_approx(0.15 + 0.1875 / 0.65, 0.0001)
	assert_float(SwingFollow.speed_at(0.10, 0.15, 1.25, 0.65)).is_equal(1.25)  # 닿기 전
	assert_float(SwingFollow.speed_at(0.15, 0.15, 1.25, 0.65)).is_equal(0.65)  # 닿은 뒤 (지난 시간으로: 3D는 칸이 늘 0)
	assert_float(SwingFollow.speed_at(0.30, -1.0, 1.25, 0.65)).is_equal(1.25)  # 안 쓰는 영웅
	var f := SwingFollow.fit(0.15, 0.1875, 1.25, 0.44, 0.4)  # 0.15초에 닿고 남은 0.29초에 남은 동작
	assert_float(f).is_equal_approx(0.1875 / 0.29, 0.01)
	assert_float(SwingFollow.fit(0.15, 0.1875, 1.25, 5.0, 0.4)).is_equal(0.4)  # 너무 길면 하한
	assert_float(SwingFollow.fit(0.15, 0.1875, 1.25, 0.1, 0.4)).is_equal(1.25)  # 짧으면 swing_speed


## 휘두르는 그림이 '이 타 다음 탭까지' 간격을 채운다 (얼어 있는 끝 자세 ≤ 0.05초). 간격은 게임과 같게:
## 이 타(k+1번)를 친 뒤 TapChain.gap = 간격 × step_gap_mults[(다음 타 번호) - 1] (독립 검토 12-10: 앞 타 간격과 짝짓던 것).
func test_swing_fills_the_tap_gap_without_freezing() -> void:
	for id in ["gwanggaeto", "shin_saimdang"]:
		var h := load("res://data/heroes/%s.tres" % id) as HeroData
		var b := h.blade_bite
		var sheet := h.sprite_sheet
		var a := h.attack
		for k in range(a.chain_first_step - 1, 3):  # 이 영웅이 쓰는 동작만 (광개토 12-15: 2·3타)
			var anim: String = ["attack", "attack2", "attack3"][k]
			var i := sheet.anim_names.find(anim)
			var fps := sheet.fps[i]
			var hit := float(sheet.strike_frame(anim)) / fps
			var rest := float(sheet.frame_count(anim)) / fps - hit
			var at := hit / b.swing_speed
			var next := ComboSteps.next_step(k + 1, a)
			var gap := a.melee_interval * ComboSteps.at(a.step_gap_mults, next, h.kit.tap_min_gap_mult)
			var secs := SwingFollow.seconds(at, rest, SwingFollow.fit(at, rest, b.swing_speed, gap, b.follow_speed))
			assert_float(gap - secs).override_failure_message("%s %s gap %.3f swing %.3f" % [id, anim, gap, secs]).is_less_equal(0.05)
			assert_float(secs).override_failure_message("%s %s" % [id, anim]).is_less(gap + 0.25)  # 너무 늘이지 않음


## 12-16 사용자 동작 안 가 ('덩실덩실' → 땅에 붙은 무게): 뇌진격은 뛰지 않고 몸 숙여 내닫아 두 손 땅 찍기.
## 예전 12-10 '박차기·공중 칸' 시험을 대신한다. 착지 = 피해 시각(leap_up)은 그대로.
func test_gwanggaeto_quake_stays_grounded() -> void:
	var m := load("res://data/heroes/body_motion/gwanggaeto_leap.tres") as BodyMotionData
	assert_int(m.kind).is_equal(BodyMotionData.Kind.LEAP)  # 착지에 판정 (QuakeSkill.land_delay)
	assert_float(m.leap_px).is_equal(0.0)
	assert_bool(&"jump_leap" in m.anims).is_false()
	assert_float(m.leap_up).is_equal_approx(0.12, 0.001)  # 착지 = 피해 시각 (QuakeSkill.land_delay): 그대로
	assert_int(m.leap_peak_frame).is_greater(m.leap_from_frame)  # 예비동작 (Codex 12-16): 숙인 칸에 머묾
	assert_int(m.leap_from_frame).is_greater_equal(0)


func test_lift_always_returns_to_ground() -> void:  # 부드러운 뜸이 물리가 쉬는 틈에도 몫을 버리지 않는다 (그림이 몸 위에 남던 것)
	var view: PlayerView = auto_free(PlayerView.new())
	view.position = Vector2(5, 7)
	BodyMotion.lift(view, -30.0)
	assert_float(view.position.y).is_equal_approx(-23.0, 0.001)
	BodyMotion.lift(view, -64.0)
	BodyMotion.lift(view, 0.0)
	assert_vector(view.position).is_equal_approx(Vector2(5, 7), Vector2.ONE * 0.001)
