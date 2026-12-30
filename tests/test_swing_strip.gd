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


## 12-21 사용자 '막타는 마무리 한 획': 일필휘지 한 획은 막타 판정 순간이 정점, 크기 부풀림·정점 밝힘 없음.
func test_final_peaks_on_final_hit() -> void:
	var f := YiFinisherFrame.get_default()
	assert_object(f.swing_final).is_not_null()
	assert_float(f.swing_final.peak_t()).is_equal_approx(f.swing_final.draw, 0.001)
	assert_float(f.swing_final.width_k).is_equal(1.0)
	assert_float(f.swing_final.ink_peak).is_equal(0.0)


## 12-21 사임당 세부: 먹 밑칠(그림자 판) 없음, 크기 그대로, 세 기술 그림 색은 20.18 판 (12-23 사용자 "되돌려": 명도 3단 판은 흰 물마루가 사라져 탁했음).
func test_saimdang_detail_keeps_size() -> void:
	var f := YiFinisherFrame.get_default()
	assert_float(f.paint_ink_size).is_equal(1.0)
	assert_float(f.paint_ink.a).is_equal(0.0)  # 먹 그림자 판 없음 (12-21 촬영: 비낀 어두운 판)
	assert_bool(f.dragon_rank).is_false()
	assert_float(f.brush_grow).is_equal(1.0)
	assert_str(f.clean_dragon.body_tex.resource_path).ends_with("haeryong_body_ink.png")
	assert_str((load("res://data/vfx/skill/yi_sun_sin_pado.tres") as SkillVfxData).strip.resource_path).ends_with("/wave_band.png")
	assert_str((load("res://data/vfx/skill/yi_sun_sin_counter.tres") as SkillVfxData).decal.resource_path).ends_with("/wave.png")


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
## 12-21 사용자 '14로': 끝 해일 = 20.14 한 장 파도 (물 띠 없음), 띠 값 자체는 그대로 시험.
func test_wave_band_head_swells() -> void:
	assert_bool(YiSwingStroke.wave_on()).is_false()
	var sw := load("res://data/heroes/look/yi_swing_wave.tres") as SwingStripData
	assert_float(sw.profile(1.0)).is_greater(sw.profile(0.3))
	assert_float(sw.profile(0.3)).is_less(1.0)
	assert_float(sw.peak_t()).is_equal_approx(sw.draw, 0.001)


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
	var keep := f.swing_cut  # 12-20: 순신 효과 스위치 접음 — 사임당식 띠 값을 빼면 예전 정리판 길
	var s: BladeStormSkill = ((load("res://data/heroes/yi_sun_sin.tres") as HeroData).kit.charge as BladeStormSkill).duplicate()
	s.look = s.look.duplicate()
	s.look.crescent = null  # 12-25 초승달 앞의 그림 띠 길 (test_yi_crescent가 초승달을 본다)
	var lists := []
	for m in [null, keep]:
		f.swing_cut = m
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
	f.swing_cut = keep
	assert_int(lists[0].size()).is_greater(0)
	assert_array(lists[1]).is_equal(lists[0])


## 사임당 띠 (12-20 '사임당식 그리기 전부'): 맞음 띠(swing_hit) 데이터로 draw초에 칠함 곡선으로 펼쳐지고 그 수명만큼 머묾.
func test_brush_strip_painted_then_lingers() -> void:
	var f := YiFinisherFrame.get_default()
	var keep := f.swing_cut  # 12-20: 순신 효과 스위치 접음 — 사임당식 띠 값을 빼면 예전 정리판 길
	f.swing_cut = keep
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
	assert_float(float(st["life"])).is_equal_approx(f.swing_hit.draw + 0.12, 0.001)  # 12-21 clean_life: 맞은 뒤 정리판 수명(0.12)만
	assert_float(f.swing_hit.draw).is_greater_equal(0.2)  # 한 칸에 튀어나오지 않고 0.24초에 그어짐
	f.swing_cut = keep
	Feedback.instance = null



## 사임당식 노드 그림 (먹 용·울돌목 물살, 12-18 메인 '그려지고 → 부풀고 → 말라 사라짐'): 부풂·머묾은 사임당식에만, 정리판은 그대로.
func test_brush_node_swells_and_lingers_only_in_brush() -> void:
	var f := YiFinisherFrame.get_default()
	var keep := f.swing_cut  # 12-20: 순신 효과 스위치 접음 — 사임당식 띠 값을 빼면 예전 정리판 길
	assert_float(YiSwingStroke.swell(0.0, 0.24, 1.35)).is_equal_approx(1.0, 0.001)
	assert_float(YiSwingStroke.swell(0.24, 0.24, 1.35)).is_equal_approx(1.35, 0.001)
	assert_float(YiSwingStroke.swell(0.12, 0.24, 1.35)).is_between(1.2, 1.3)
	assert_float(YiSwingStroke.swell(0.5, 0.0, 1.35)).is_equal(1.0)
	f.swing_cut = null
	var a: BrushArcFx = auto_free(BrushArcFx.new())
	YiSwingStroke.brush_node(a)
	assert_float(a.swell_to).is_equal(1.0)
	assert_float(a.linger).is_equal(0.0)
	f.swing_cut = keep
	var b: InkDragonFx = auto_free(InkDragonFx.new())
	YiSwingStroke.brush_node(b)
	f.swing_cut = keep
	assert_float(b.swell_to).is_equal(f.brush_grow)
	assert_float(b.swell_in).is_equal(f.brush_draw)
	assert_float(b.linger).is_equal_approx(f.brush_after + f.brush_node_extra, 0.0001)


## 대장·중장 띠 (12-26 '회오리' 윗변이 곧게 잘림): 토막을 이어 그리고, 마르는 동안 이웃 경계끼리 남음이 확 뛰지 않는다. 영웅 띠는 예전 토막 그대로.
func test_boss_strip_is_joined_and_dries_without_steps() -> void:
	var sw := load("res://data/vfx/element/boss_brush_swing.tres") as SwingStripData
	assert_bool(sw.joined).is_true()
	assert_float(sw.life()).is_equal_approx(0.68, 0.001)
	for step in 12:
		var t := sw.draw + sw.hold + sw.dry * step / 11.0
		for seed in [0, 7, 991]:
			for i in sw.slices:
				var a := sw.slice_alpha(t, float(i) / sw.slices, seed + i)
				var b := sw.slice_alpha(t, float(i + 1) / sw.slices, seed + i + 1)
				assert_float(absf(a - b)).is_less_equal(0.85)
	for i in sw.slices + 1:
		assert_float(sw.slice_alpha(sw.life(), float(i) / sw.slices, i)).is_equal_approx(0.0, 0.001)
	assert_float(sw.profile(0.0)).is_less(0.1)
	for f in DirAccess.get_files_at("res://data/heroes/look"):
		if f.begins_with("yi_swing_"):
			assert_bool((load("res://data/heroes/look/" + f.trim_suffix(".remap")) as SwingStripData).joined).is_false()


## 이어 그린 띠가 남는 넓이는 예전 토막과 비슷하다 (일찍 옅어지지 않음).
func test_joined_strip_lasts_as_long() -> void:
	var sw := load("res://data/vfx/element/boss_brush_swing.tres") as SwingStripData
	var old := sw.duplicate() as SwingStripData
	old.joined = false
	old.chew = 0.45
	old.chew_edge = 0.12
	for dry: float in [0.05, 0.3, 0.5, 0.7]:
		var t := sw.draw + sw.hold + sw.dry * dry
		var a := 0.0
		var b := 0.0
		for i in 600:
			a += sw.slice_alpha(t, float(i % 15) / 14.0, i)
			b += old.slice_alpha(t, float(i % 14 + 1) / 14.0, i)
		assert_float(a / 600.0).is_equal_approx(b / 600.0, 0.1)


## 묶음 그림(AtlasTexture)은 제 칸만 (통째 시트가 띠에 눌려 나오지 않게).
func test_ribbon_uses_only_its_cell() -> void:
	var at := AtlasTexture.new()
	at.atlas = ImageTexture.create_from_image(Image.create_empty(64, 64, false, Image.FORMAT_RGBA8))
	at.region = Rect2(16, 32, 32, 8)
	assert_object(BossBrush.art_uv(at)).is_equal(Rect2(0.25, 0.5, 0.5, 0.125))
	assert_object(BossBrush.art_uv(at.atlas)).is_equal(Rect2(0, 0, 1, 1))


## 띠를 그려도 부채가 간직한 세모가 비지 않는다 (배열은 함께 쓰이는 참조).
func test_ribbon_leaves_the_fan_cache() -> void:
	var node := auto_free(Node2D.new()) as Node2D
	add_child(node)
	var tex := ImageTexture.create_from_image(Image.create_empty(8, 8, false, Image.FORMAT_RGBA8))
	var d := SkillVfxData.new()
	d.paint_out = true
	d.paint_sweep = 1.0
	BossBrush.fan(node.get_canvas_item(), tex, d, Vector2.ZERO, 100.0, 0.0, 1.0, Color.WHITE)
	var g := BossBrush._grain(32, BossBrush.OUT_RINGS, TAU, 1.0, d.paint_from)
	var n := g.idx.size()
	assert_int(n).is_greater(0)
	var sw := load("res://data/vfx/element/boss_brush_swing.tres") as SwingStripData
	BossBrush.ribbon(node.get_canvas_item(), tex, 120.0, 1.0, 40.0, sw, 0.1, 3, Color.WHITE)
	assert_int(g.idx.size()).is_equal(n)


## 미는 물살 (38): 띠의 토막을 잘게 이어 그린다. 토막 가운데는 예전 값 그대로, 이웃 조각끼리는 뚝 뛰지 않는다. 패가 켤 때만.
func test_fine_strip_keeps_the_middles_and_has_no_steps() -> void:
	var sw := YiSwingStroke.fit_life(YiFinisherFrame.get_default().swing_hit, 0.4, 8)
	assert_int(sw.fine).is_equal(8)
	assert_int(YiSwingStroke.fit_life(YiFinisherFrame.get_default().swing_hit, 0.4).fine).is_equal(0)
	var n := sw.slices
	for step in 10:
		var t := sw.draw + sw.hold + sw.dry * step / 9.0
		var kept := PackedFloat32Array()
		for i in n:
			kept.append(sw.slice_alpha(t, float(i + 1) / n, 7 + i))
		for i in n:
			assert_float(StripFine.left(kept, (i + 0.5) / n)).is_equal_approx(kept[i], 0.001)
		for i in n * 8 - 1:
			var a := StripFine.left(kept, (i + 0.5) / (n * 8))
			assert_float(absf(a - StripFine.left(kept, (i + 1.5) / (n * 8)))).is_less(0.2)


## 패가 실제 기술까지 닿는다: 미는 물살을 고르면 파도격의 띠를 잘게 그리고, 안 고르면 예전 그대로다.
func test_only_the_tide_card_turns_the_fine_strip_on() -> void:
	var yi := load("res://data/heroes/yi_sun_sin.tres") as HeroData
	assert_int(int(yi.kit.dash.get("band_fine"))).is_equal(0)
	var pool: Resource = load("res://data/upgrades/yi_sun_sin_major.tres")
	var tide: UpgradeDef = pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.id == &"major_tide")[0]
	var mine: Array = tide.chosen_mods.filter(func(m: StatMod) -> bool: return m.property == &"band_fine")
	assert_int(mine.size()).is_equal(1)
	assert_int(int(mine[0].apply_to(yi.kit.dash.get("band_fine")))).is_greater(0)
