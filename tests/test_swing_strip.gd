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



## 사임당 부풂: 사임당식 순신 그림만 1.0 → brush_grow (정리판·다른 그림은 제 값).
func test_brush_grow_only_yi_brush() -> void:
	var f := YiFinisherFrame.get_default()
	var d := SkillVfxData.new()
	assert_float(StrikePeak.grow_of(d, 1.1)).is_equal(1.1)
	StrokeReveal._vfx[d.get_instance_id()] = StrokeReveal.YI_BRUSH
	assert_float(StrikePeak.grow_of(d, 1.1)).is_equal(f.brush_grow)
	StrokeReveal._vfx[d.get_instance_id()] = "yi_sun_sin"
	assert_float(StrikePeak.grow_of(d, 1.1)).is_equal(1.1)
	StrokeReveal._vfx.erase(d.get_instance_id())
	assert_float(float(StrokeReveal.data().paint[StrokeReveal.YI_BRUSH]["draw_on"])).is_equal_approx(0.24, 0.001)


## 12-18 사용자 '그림은 정리판': 사임당식 칼바람 칼줄은 정리판과 같은 그림·자리·폭·개수 (시간 곡선만 다름).
func test_brush_cuts_same_pictures_as_clean() -> void:
	var f := YiFinisherFrame.get_default()
	var keep := f.mode
	var s: BladeStormSkill = ((load("res://data/heroes/yi_sun_sin.tres") as HeroData).kit.charge as BladeStormSkill).duplicate()
	var lists := []
	for m in [YiFinisherFrame.Mode.CLEAN, YiFinisherFrame.Mode.BRUSH]:
		f.mode = m
		var fb: Feedback = auto_free(Feedback.new())
		fb.camera = auto_free(Camera2D.new())
		add_child(fb.camera)
		fb.fx = auto_free(FxLayer.new())
		add_child(fb.fx)
		fb.sfx_enabled = false
		add_child(fb)
		for k in 3:
			BladeStormFx.cut(null, s, Vector2(300, 600), Vector2.UP, k, 8)
		var got := []
		for st: Dictionary in fb.decals._strips:
			got.append([st["tex"], (st["a"] as Vector2).round(), (st["b"] as Vector2).round(), roundf(float(st["w"]))])
		lists.append(got)
		fb.queue_free()
		Feedback.instance = null
	f.mode = keep
	assert_int(lists[0].size()).is_greater(0)
	assert_array(lists[1]).is_equal(lists[0])


## 사임당 띠 (12-20 '사임당식 그리기 전부'): 맞음 띠(swing_hit) 데이터로 draw초에 칠함 곡선으로 펼쳐지고 그 수명만큼 머묾.
func test_brush_strip_painted_then_lingers() -> void:
	var f := YiFinisherFrame.get_default()
	var keep := f.mode
	f.mode = YiFinisherFrame.Mode.BRUSH
	var fb: Feedback = auto_free(Feedback.new())
	fb.camera = auto_free(Camera2D.new())
	add_child(fb.camera)
	fb.fx = auto_free(FxLayer.new())
	add_child(fb.fx)
	fb.sfx_enabled = false
	add_child(fb)
	YiSwingStroke.strip(null, PlaceholderTexture2D.new(), Vector2.ZERO, Vector2(300, 0), 40.0, 0.12, 0.04)
	var st: Dictionary = fb.decals._strips[-1]
	assert_float(float(st["reveal"])).is_equal_approx(f.swing_hit.draw, 0.001)
	assert_float(float(st["life"])).is_equal_approx(f.swing_hit.life(), 0.001)
	assert_float(f.swing_hit.draw).is_greater_equal(0.2)  # 한 칸에 튀어나오지 않고 0.24초에 그어짐
	f.mode = keep
	Feedback.instance = null



## 사임당식 노드 그림 (먹 용·울돌목 물살, 12-18 메인 '그려지고 → 부풀고 → 말라 사라짐'): 부풂·머묾은 사임당식에만, 정리판은 그대로.
func test_brush_node_swells_and_lingers_only_in_brush() -> void:
	var f := YiFinisherFrame.get_default()
	var keep := f.mode
	assert_float(YiSwingStroke.swell(0.0, 0.24, 1.35)).is_equal_approx(1.0, 0.001)
	assert_float(YiSwingStroke.swell(0.24, 0.24, 1.35)).is_equal_approx(1.35, 0.001)
	assert_float(YiSwingStroke.swell(0.12, 0.24, 1.35)).is_between(1.2, 1.3)
	assert_float(YiSwingStroke.swell(0.5, 0.0, 1.35)).is_equal(1.0)
	f.mode = YiFinisherFrame.Mode.CLEAN
	var a: BrushArcFx = auto_free(BrushArcFx.new())
	YiSwingStroke.brush_node(a)
	assert_float(a.swell_to).is_equal(1.0)
	assert_float(a.linger).is_equal(0.0)
	f.mode = YiFinisherFrame.Mode.BRUSH
	var b: InkDragonFx = auto_free(InkDragonFx.new())
	YiSwingStroke.brush_node(b)
	f.mode = keep
	assert_float(b.swell_to).is_equal(f.brush_grow)
	assert_float(b.swell_in).is_equal(f.brush_draw)
	assert_float(b.linger).is_equal_approx(f.brush_after + f.brush_node_extra, 0.0001)
