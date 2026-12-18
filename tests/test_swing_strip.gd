extends GdUnitTestSuite
## 칼질 띠 사임당 방식 (12-18 시제품): 그어지는 동안 자라고, 판정 순간 가장 굵고 진하며, 끝이 가늘고, 꼬리부터 마른다.


func test_volume_peaks_at_judgment() -> void:
	var sw := load("res://data/heroes/look/yi_swing_cut.tres") as SwingStripData
	var pk := sw.peak_t()
	assert_float(sw.volume(pk)).is_equal_approx(1.0, 0.001)
	assert_float(sw.volume(0.0)).is_less(sw.volume(pk))
	assert_float(sw.volume(sw.life())).is_less(sw.volume(pk))
	assert_float(sw.ink(pk)).is_greater(sw.ink(sw.draw + sw.hold))


func test_drawn_over_swing_time() -> void:
	var sw := load("res://data/heroes/look/yi_swing_cut.tres") as SwingStripData
	assert_float(sw.shown(0.0)).is_equal(0.0)
	assert_float(sw.shown(sw.draw * 0.5)).is_between(0.3, 0.95)
	assert_float(sw.shown(sw.draw)).is_equal_approx(1.0, 0.001)
	assert_float(sw.draw).is_greater_equal(0.1)  # 0.05초에 번쩍 나타나지 않게 (사용자 12-18)


func test_tail_thins_and_dries_late() -> void:
	var sw := load("res://data/heroes/look/yi_swing_cut.tres") as SwingStripData
	assert_float(sw.profile(1.0)).is_less(sw.profile(0.5))
	assert_float(sw.alive(sw.draw + sw.hold)).is_equal_approx(1.0, 0.001)
	assert_float(sw.alive(sw.life())).is_equal_approx(0.0, 0.001)


func test_final_peaks_on_final_hit() -> void:
	var f := YiFinisherFrame.get_default()
	assert_object(f.swing_final).is_not_null()
	assert_float(f.swing_final.draw).is_greater_equal(0.2)


## 나눔 규칙 (12-18): 칠해짐은 맞기 직전까지(판정 = 다 그은 순간), 맞은 뒤엔 꼬리부터 조각조각 끊겨 마름.
func test_full_at_hit_then_chewed_from_tail() -> void:
	var sw := load("res://data/heroes/look/yi_swing_cut.tres") as SwingStripData
	assert_float(sw.peak_t()).is_equal_approx(sw.draw, 0.001)
	var mid := sw.draw + sw.hold + sw.dry * 0.5
	var tail_left := 0.0
	var head_left := 0.0
	for i in 20:
		tail_left += sw.slice_alpha(mid, 0.05, i)
		head_left += sw.slice_alpha(mid, 0.95, i)
	assert_float(tail_left).is_less(head_left)
	assert_float(sw.slice_alpha(sw.draw + sw.hold, 0.0, 3)).is_equal(1.0)
	assert_float(sw.draw + sw.hold + sw.dry - sw.draw).is_less_equal(0.36)  # 맞은 뒤 남음 0.35초


## 끝 해일 띠 (12-18 사용자 '막타 큰 덩어리 파도'): 꼬리 0.75 → 머리 1.3, 판정 시간 끝에 다 칠해짐.
func test_wave_band_head_swells() -> void:
	var f := YiFinisherFrame.get_default()
	assert_object(f.swing_wave_tex).is_not_null()
	var sw := f.swing_wave
	assert_float(sw.profile(1.0)).is_greater(sw.profile(0.3))
	assert_float(sw.profile(0.3)).is_less(1.0)
	assert_float(sw.peak_t()).is_equal_approx(sw.draw, 0.001)


## 정리판 끝 해일 머리 (12-18 메인 '곧게 잘림'): 그어지는 머리 끝이 둥글게 가늘어지고, 머리에서 먼 곳은 그대로.
func test_clean_wave_head_rounds() -> void:
	var sw := YiFinisherFrame.get_default().clean_wave
	assert_float(sw.head_cap(0.5)).is_equal(1.0)
	assert_float(sw.head_cap(0.99)).is_less(0.6)
	assert_float(sw.head_cap(0.99)).is_greater_equal(sw.head_min)
	assert_float(SwingStripData.new().head_cap(1.0)).is_equal(1.0)



## 맞는 순간 최대 (12-18 메인 가): 사임당식에서만 순신 터짐 그림이 머묾 몫을 받고, 다른 색 띠·정리판은 -1.
func test_strike_peak_only_yi_brush() -> void:
	var f := YiFinisherFrame.get_default()
	var d := SkillVfxData.new()
	d.ramp = f.peak_ramp
	var keep := f.mode
	f.mode = YiFinisherFrame.Mode.BRUSH
	assert_float(StrikePeak.hold_of(d)).is_equal(f.peak_hold)
	f.mode = YiFinisherFrame.Mode.CLEAN
	assert_float(StrikePeak.hold_of(d)).is_equal(-1.0)
	f.mode = keep
	assert_float(StrikePeak.hold_of(SkillVfxData.new())).is_equal(-1.0)


## 울돌목 뒤 박자 (12-18 메인): 사임당식에서 같은 그림이 다시 터질 때마다 박자마다 0.8배, 같은 박자(여러 적)는 그대로, 창 밖은 처음부터.
func test_uldolmok_beats_shrink() -> void:
	var f := YiFinisherFrame.get_default()
	var keep := f.mode
	f.mode = YiFinisherFrame.Mode.BRUSH
	var d: SkillVfxData = f.beat_shrink_vfx[0]
	assert_float(StrikePeak.beat_k(d, 100000)).is_equal(1.0)
	assert_float(StrikePeak.beat_k(d, 100010)).is_equal(1.0)
	assert_float(StrikePeak.beat_k(d, 100100)).is_equal_approx(f.beat_shrink, 0.001)
	assert_float(StrikePeak.beat_k(d, 100200)).is_equal_approx(f.beat_shrink * f.beat_shrink, 0.001)
	assert_float(StrikePeak.beat_k(d, 105000)).is_equal(1.0)
	f.mode = YiFinisherFrame.Mode.CLEAN
	assert_float(StrikePeak.beat_k(d, 105100)).is_equal(1.0)
	f.mode = keep


## 울돌목 큰 흰 별 거품 터짐(여러 장 그림)도 박자마다 0.8배 (12-18 메인).
func test_foam_flip_beats_shrink() -> void:
	var f := YiFinisherFrame.get_default()
	var keep := f.mode
	f.mode = YiFinisherFrame.Mode.BRUSH
	var fb: FlipbookData = f.beat_shrink_flips[0]
	assert_float(StrikePeak.beat_k(fb, 200000)).is_equal(1.0)
	assert_float(StrikePeak.beat_k(fb, 200100)).is_equal_approx(f.beat_shrink, 0.001)
	assert_float(StrikePeak.beat_k(FlipbookData.new(), 200200)).is_equal(1.0)
	f.mode = keep

